//
//  PurchaseManager.swift
//  smpl-widgets
//
//  Created by OpenCode on 26/04/26.
//

import Foundation
import Observation
import StoreKit
import WidgetKit

enum PurchaseStatusTone: Equatable {
	case info
	case error
}

struct PurchaseStatusMessage: Equatable {
	let text: String
	let tone: PurchaseStatusTone
}

@MainActor
@Observable
final class PurchaseManager {
	private(set) var isPremiumUnlocked = PremiumConfiguration.isUnlocked
	private(set) var priceText = PremiumConfiguration.sharedPriceText
	private(set) var isLoadingProducts = false
	private(set) var isSyncingEntitlements = false
	private(set) var isPurchasing = false
	private(set) var isRestoring = false
	private(set) var statusMessage: PurchaseStatusMessage?

	@ObservationIgnored private var unlockProduct: Product?
	@ObservationIgnored private var productLoadTask: Task<Void, Never>?
	@ObservationIgnored private var productLoadError: (any Error)?
	@ObservationIgnored private var hasStarted = false
	@ObservationIgnored private var transactionUpdatesTask: Task<Void, Never>?
	@ObservationIgnored private var entitlementSyncWorker: Task<Void, Never>?
	@ObservationIgnored private var needsEntitlementScan = false
	@ObservationIgnored private var verifiedUnlockGeneration = 0

	init() {
		transactionUpdatesTask = observeTransactionUpdates()
		#if DEBUG
			applyDebugScenario()
		#endif
	}

	deinit {
		transactionUpdatesTask?.cancel()
	}

	var purchaseButtonTitle: String {
		PremiumConfiguration.purchaseButtonTitle(priceText: priceText)
	}

	var isBusy: Bool {
		isPurchasing || isRestoring
	}

	func start() async {
		guard !hasStarted else {
			return
		}

		hasStarted = true
		await refresh()
	}

	func refresh() async {
		#if DEBUG
			if DebugDataScenario.current != nil || DebugDataScenario.premiumOverride != nil {
				return
			}
		#endif
		await loadProductIfNeeded()
		await syncEntitlements()
	}

	func purchaseUnlock() async {
		guard !isPurchasing && !isRestoring else {
			return
		}

		statusMessage = nil
		isPurchasing = true
		defer {
			isPurchasing = false
		}

		await loadProductIfNeeded()

		guard let unlockProduct else {
			statusMessage = PurchaseStatusMessage(
				text: productLoadError.map {
					Self.message(for: $0, fallback: PremiumConfiguration.unavailableMessage)
				} ?? PremiumConfiguration.unavailableMessage,
				tone: .error
			)
			return
		}

		do {
			let purchaseResult = try await unlockProduct.purchase()

			switch purchaseResult {
			case .success(let verificationResult):
				let transaction = try Self.verifiedTransaction(from: verificationResult)
				applyVerifiedTransaction(transaction)
				await transaction.finish()
				await syncEntitlements()
				statusMessage =
					isPremiumUnlocked
					? nil
					: PurchaseStatusMessage(
						text: PremiumConfiguration.verificationFailedMessage,
						tone: .error
					)
			case .pending:
				statusMessage = PurchaseStatusMessage(
					text: PremiumConfiguration.purchasePendingMessage,
					tone: .info
				)
			case .userCancelled:
				break
			@unknown default:
				statusMessage = PurchaseStatusMessage(
					text: PremiumConfiguration.purchaseFailedMessage,
					tone: .error
				)
			}
		} catch {
			statusMessage = PurchaseStatusMessage(
				text: Self.message(
					for: error, fallback: PremiumConfiguration.purchaseFailedMessage),
				tone: .error
			)
		}
	}

	func restorePurchases() async {
		guard !isPurchasing && !isRestoring else {
			return
		}

		statusMessage = nil
		isRestoring = true
		defer {
			isRestoring = false
		}

		do {
			try await AppStore.sync()
			await syncEntitlements()

			if !isPremiumUnlocked {
				statusMessage = PurchaseStatusMessage(
					text: PremiumConfiguration.restoreMissingMessage,
					tone: .info
				)
			}
		} catch StoreKitError.userCancelled {
			return
		} catch {
			statusMessage = PurchaseStatusMessage(
				text: Self.message(for: error, fallback: PremiumConfiguration.restoreFailedMessage),
				tone: .error
			)
		}
	}

	/// Loads the unlock product, joining a request already in flight so a purchase tapped during
	/// launch waits for the product instead of failing as unavailable.
	private func loadProductIfNeeded() async {
		guard unlockProduct == nil else {
			return
		}

		if let productLoadTask {
			await productLoadTask.value
			return
		}

		let task = Task {
			isLoadingProducts = true
			await loadProduct()
			isLoadingProducts = false
			productLoadTask = nil
		}
		productLoadTask = task
		await task.value
	}

	private func loadProduct() async {
		productLoadError = nil

		do {
			let products = try await Product.products(for: [PremiumConfiguration.productID])
			unlockProduct = products.first(where: { $0.id == PremiumConfiguration.productID })

			if let displayPrice = unlockProduct?.displayPrice {
				persistPriceText(displayPrice)
			}
		} catch {
			productLoadError = error
		}
	}

	/// Runs a fresh entitlement scan that starts after this call, coalescing concurrent callers
	/// into a single worker so scans never overlap.
	private func syncEntitlements() async {
		needsEntitlementScan = true

		if let worker = entitlementSyncWorker {
			await worker.value
			return
		}

		let worker = Task {
			isSyncingEntitlements = true
			while needsEntitlementScan {
				needsEntitlementScan = false
				await scanEntitlements()
			}
			isSyncingEntitlements = false
			entitlementSyncWorker = nil
		}
		entitlementSyncWorker = worker
		await worker.value
	}

	private func scanEntitlements() async {
		let generationAtStart = verifiedUnlockGeneration
		var hasUnlock = false

		for await entitlement in Transaction.currentEntitlements {
			guard let transaction = try? Self.verifiedTransaction(from: entitlement) else {
				continue
			}

			if Self.grantsUnlock(transaction) {
				hasUnlock = true
			}
		}

		if !hasUnlock && generationAtStart != verifiedUnlockGeneration {
			return
		}

		persistUnlockState(hasUnlock)
	}

	private func applyVerifiedTransaction(_ transaction: Transaction) {
		guard Self.grantsUnlock(transaction) else {
			return
		}

		verifiedUnlockGeneration += 1
		persistUnlockState(true)
	}

	private static func grantsUnlock(_ transaction: Transaction) -> Bool {
		transaction.productID == PremiumConfiguration.productID && transaction.revocationDate == nil
	}

	private func persistUnlockState(_ isUnlocked: Bool) {
		#if UNLOCK_ALL
			let isUnlocked = true
		#endif
		#if DEBUG
			let isUnlocked = DebugDataScenario.premiumOverride ?? isUnlocked
		#endif
		let previousValue = isPremiumUnlocked
		isPremiumUnlocked = isUnlocked
		SharedSettings.shared.isPremiumUnlocked = isUnlocked

		if isUnlocked {
			statusMessage = nil
		}

		if previousValue != isUnlocked {
			WidgetCenter.shared.reloadAllTimelines()
		}
	}

	private func persistPriceText(_ displayPrice: String) {
		let previousValue = priceText
		priceText = displayPrice
		SharedSettings.shared.premiumDisplayPrice = displayPrice

		if previousValue != displayPrice {
			WidgetCenter.shared.reloadAllTimelines()
		}
	}

	private func observeTransactionUpdates() -> Task<Void, Never> {
		Task(priority: .background) { [weak self] in
			for await update in Transaction.updates {
				guard let transaction = try? Self.verifiedTransaction(from: update) else {
					continue
				}

				self?.applyVerifiedTransaction(transaction)
				await transaction.finish()
				await self?.syncEntitlements()
			}
		}
	}

	nonisolated private static func verifiedTransaction(
		from verificationResult: VerificationResult<Transaction>
	) throws -> Transaction {
		switch verificationResult {
		case .verified(let transaction):
			return transaction
		case .unverified(_, let error):
			throw error
		}
	}

	private static func message(for error: Error, fallback: String) -> String {
		if error is VerificationResult<Transaction>.VerificationError {
			return PremiumConfiguration.verificationFailedMessage
		}

		if let storeKitError = error as? StoreKitError {
			switch storeKitError {
			case .networkError:
				return PremiumConfiguration.networkErrorMessage
			case .notAvailableInStorefront:
				return PremiumConfiguration.unavailableMessage
			default:
				return fallback
			}
		}

		if let purchaseError = error as? Product.PurchaseError {
			switch purchaseError {
			case .productUnavailable, .purchaseNotAllowed:
				return PremiumConfiguration.unavailableMessage
			default:
				return fallback
			}
		}

		return fallback
	}
}

#if DEBUG
	extension PurchaseManager {
		fileprivate func applyDebugScenario() {
			if let premium = DebugDataScenario.premiumOverride {
				isPremiumUnlocked = premium
			}

			guard let scenario = DebugDataScenario.current else {
				return
			}

			ImageWidgetStorage.debugFixture = (scenario.imageSlots, scenario.imageData(forSlotID:))
			priceText = scenario.priceText
			isLoadingProducts = scenario.isLoadingProducts
			statusMessage = scenario.purchaseStatusMessage
		}

		static var previewLocked: PurchaseManager {
			let manager = PurchaseManager()
			manager.transactionUpdatesTask?.cancel()
			manager.priceText = "$4.99"
			manager.isPremiumUnlocked = false
			return manager
		}

		static var previewUnlocked: PurchaseManager {
			let manager = PurchaseManager()
			manager.transactionUpdatesTask?.cancel()
			manager.priceText = "$4.99"
			manager.isPremiumUnlocked = true
			return manager
		}
	}
#endif
