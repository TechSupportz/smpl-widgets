//
//  PremiumConfiguration.swift
//  smpl-widgets
//
//  Created by OpenCode on 26/04/26.
//

import Foundation

enum PremiumConfiguration {
	static let productID = "unlockWidgets"

	static let paywallTitle = String(localized: "Unlock all widgets")
	static let paywallSubtitle =
		String(localized: "Calendar and Countdown are free. One purchase unlocks the rest.")

	static let widgetOverlayTitle = String(localized: "Unlock all widgets")
	static let restorePurchasesTitle = String(localized: "Restore Purchase")

	static let purchasePendingMessage = String(
		localized: "Purchase submitted — widgets will unlock once it clears.")
	static let restoreMissingMessage = String(
		localized: "No purchase found for this Apple Account.")
	static let unavailableMessage = String(
		localized: "Purchase is not available right now. Try again later.")
	static let purchaseFailedMessage = String(
		localized: "Couldn't confirm your purchase. Try Restore Purchase.")
	static let networkErrorMessage = String(
		localized: "Check your internet connection and try again.")
	static let restoreFailedMessage = String(
		localized: "Couldn't restore your purchase. Try again.")
	static let verificationFailedMessage =
		String(localized: "Purchase verification failed. Contact support if this persists.")

	static let paywallSectionID = "premiumAccess"
	static let paywallURL = URL(string: "smplwidgets://premium")!

	static let premiumFeatures: [PremiumFeature] = [
		PremiumFeature(name: "Month Calendar", systemImage: "calendar"),
		PremiumFeature(name: "Events", systemImage: "calendar.day.timeline.left"),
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

		let joinedPrice = priceText.replacingOccurrences(of: " ", with: "\u{00A0}")
		return String(localized: "Unlock all widgets for \(joinedPrice)")
	}
}

struct PremiumFeature: Hashable {
	let name: String
	let systemImage: String
}

extension String {
	fileprivate var nilIfEmpty: String? {
		let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
		return trimmed.isEmpty ? nil : trimmed
	}
}
