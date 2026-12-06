//
//  PremiumConfiguration.swift
//  smpl-widgets
//
//  Created by OpenCode on 26/04/26.
//

import Foundation

enum PremiumConfiguration {
	static let productID = "unlockWidgets"

	static let paywallTitle = "Unlock all widgets"
	static let paywallSubtitle =
		"Calendar, Countdown and the Control Centre date are free. One purchase unlocks the rest, forever."

	static let widgetOverlayTitle = "Unlock all widgets"
	static let restorePurchasesTitle = "Restore Purchase"

	static let purchasePendingMessage = "Purchase submitted — widgets will unlock once it clears."
	static let restoreMissingMessage = "No purchase found for this Apple Account."
	static let unavailableMessage = "Purchase is not available right now. Try again later."
	static let purchaseFailedMessage = "Couldn't confirm your purchase. Try Restore Purchase."
	static let networkErrorMessage = "Check your internet connection and try again."
	static let restoreFailedMessage = "Couldn't restore your purchase. Try again."
	static let verificationFailedMessage = "Purchase verification failed. Contact support if this persists."

	static let paywallSectionID = "premiumAccess"
	static let paywallURL = URL(string: "smplwidgets://premium")!

	static let premiumFeatures: [PremiumFeature] = [
		PremiumFeature(name: "Month Calendar", systemImage: "calendar"),
		PremiumFeature(name: "Events", systemImage: "list.bullet.rectangle"),
		PremiumFeature(name: "Weather", systemImage: "cloud.sun"),
		PremiumFeature(name: "Quote", systemImage: "quote.opening"),
		PremiumFeature(name: "Image", systemImage: "photo"),
	]

	static let premiumWidgetKinds: Set<String> = [
		"MonthCalendarWidget",
		"EventWidget",
		"WeatherWidget",
		"QuoteWidget",
		"ImageWidget",
	]

	static var isUnlocked: Bool {
		#if UNLOCK_ALL
			true
		#else
			SharedSettings.shared.isPremiumUnlocked
		#endif
	}

	static var sharedPriceText: String? {
		SharedSettings.shared.premiumDisplayPrice?.nilIfEmpty
	}

	static func purchaseButtonTitle(priceText: String?) -> String {
		guard let priceText = priceText?.nilIfEmpty else {
			return paywallTitle
		}

		return "Unlock all widgets for \(priceText)"
	}
}

struct PremiumFeature: Hashable {
	let name: String
	let systemImage: String
}

private extension String {
	var nilIfEmpty: String? {
		let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
		return trimmed.isEmpty ? nil : trimmed
	}
}
