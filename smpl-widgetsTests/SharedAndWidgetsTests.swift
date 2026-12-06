//
//  SharedAndWidgetsTests.swift
//  smpl-widgetsTests
//

import Foundation
import Testing

struct SharedAndWidgetsTests {
	// MARK: - Free Widget Access Policy

	@Test func freeWidgetsAreExcludedFromPremiumGate() {
		#expect(!PremiumConfiguration.premiumWidgetKinds.contains("CountdownWidget"))
		#expect(!PremiumConfiguration.premiumWidgetKinds.contains("MinimalCalendarWidget"))
		#expect(!PremiumConfiguration.premiumFeatures.map(\.name).contains("Countdown"))
	}

	@Test func purchaseButtonTitleHandlesMissingAndBlankPrices() {
		#expect(
			PremiumConfiguration.purchaseButtonTitle(priceText: nil)
				== PremiumConfiguration.paywallTitle
		)
		#expect(
			PremiumConfiguration.purchaseButtonTitle(priceText: "   ")
				== PremiumConfiguration.paywallTitle
		)
		#expect(
			PremiumConfiguration.purchaseButtonTitle(priceText: " $4.99 ")
				== "Unlock all widgets for $4.99"
		)
	}
}
