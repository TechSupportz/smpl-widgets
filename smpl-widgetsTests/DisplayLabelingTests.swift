//
//  DisplayLabelingTests.swift
//  smpl-widgetsTests
//

import Foundation
import Testing

struct DisplayLabelingTests {
	// MARK: - Photo Names

	@Test func clampedNameKeepsShortNamesUntouched() {
		#expect(ImageSlotMetadata.clampedDisplayName("Fox") == "Fox")
	}

	@Test func clampedNameCapsAtLimit() {
		let name = String(repeating: "a", count: 200)
		#expect(ImageSlotMetadata.clampedDisplayName(name).count == 80)
	}

	@Test func clampedNameDoesNotSplitEmojiSequences() {
		let name = String(repeating: "👩🏽‍💻", count: 100)
		let clamped = ImageSlotMetadata.clampedDisplayName(name)
		#expect(clamped.count == 80)
		#expect(clamped == String(repeating: "👩🏽‍💻", count: 80))
	}

	@Test func normalizedNameTrimsAndClamps() {
		let name = "  " + String(repeating: "b", count: 120) + "  "
		#expect(ImageSlotMetadata.normalizedDisplayName(name)?.count == 80)
	}

	@Test func normalizedNameRejectsBlank() {
		#expect(ImageSlotMetadata.normalizedDisplayName(" \n ") == nil)
	}

	// MARK: - Calendar Labels

	@Test func blankTitleFallsBackToUntitled() {
		#expect(CalendarListLabeling.displayTitle("") == CalendarListLabeling.untitledTitle)
		#expect(CalendarListLabeling.displayTitle("  ") == CalendarListLabeling.untitledTitle)
		#expect(CalendarListLabeling.displayTitle("Work") == "Work")
	}

	@Test func uniqueTitlesHaveNoCollisions() {
		#expect(CalendarListLabeling.collidingTitles(in: ["Home", "Work"]).isEmpty)
	}

	@Test func duplicateTitlesCollideIgnoringCase() {
		let colliding = CalendarListLabeling.collidingTitles(in: ["Work", "work ", "Home"])
		#expect(colliding.count == 1)
		#expect(colliding.contains("work"))
	}

	@Test func blankTitlesCollideAsUntitled() {
		let colliding = CalendarListLabeling.collidingTitles(in: ["", "  "])
		#expect(colliding.count == 1)
	}

	@Test func sourceShownOnlyWhenTitlesCollide() {
		let colliding = CalendarListLabeling.collidingTitles(in: ["Work", "Work", "Home"])
		#expect(
			CalendarListLabeling.sourceCaption(
				title: "Work", sourceTitle: "iCloud", collidingTitles: colliding) == "iCloud")
		#expect(
			CalendarListLabeling.sourceCaption(
				title: "Home", sourceTitle: "iCloud", collidingTitles: colliding) == nil)
	}

	@Test func emptySourceNeverShown() {
		let colliding = CalendarListLabeling.collidingTitles(in: ["Work", "Work"])
		#expect(
			CalendarListLabeling.sourceCaption(
				title: "Work", sourceTitle: " ", collidingTitles: colliding) == nil)
	}

	// MARK: - Price Text

	@Test func purchaseTitleKeepsPriceTogether() {
		let title = PremiumConfiguration.purchaseButtonTitle(priceText: "IDR 1.299.000,00")
		#expect(title.contains("IDR\u{00A0}1.299.000,00"))
	}

	@Test func purchaseTitleWithoutPriceIsPaywallTitle() {
		#expect(
			PremiumConfiguration.purchaseButtonTitle(priceText: nil)
				== PremiumConfiguration.paywallTitle)
	}
}
