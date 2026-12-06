//
//  CountdownWidgetTests.swift
//  smpl-widgetsTests
//

import Foundation
import Testing
import WidgetKit

struct CountdownWidgetTests {
	private static func utcCalendar() -> Calendar {
		var calendar = Calendar(identifier: .gregorian)
		calendar.timeZone = TimeZone(secondsFromGMT: 0)!
		return calendar
	}

	private static func date(
		_ year: Int,
		_ month: Int,
		_ day: Int,
		hour: Int = 12,
		minute: Int = 0,
		calendar: Calendar = utcCalendar()
	) -> Date {
		let components = DateComponents(
			calendar: calendar,
			timeZone: calendar.timeZone,
			year: year,
			month: month,
			day: day,
			hour: hour,
			minute: minute
		)
		return calendar.date(from: components)!
	}

	// MARK: - Unconfigured State

	@Test func nilEndDateIsUnconfigured() {
		let calendar = Self.utcCalendar()
		let today = Self.date(2026, 7, 6, calendar: calendar)

		let state = CountdownCalculator.state(
			title: "Trip",
			startDate: today,
			endDate: nil,
			currentDate: today,
			calendar: calendar
		)

		#expect(state == .unconfigured)
	}

	@Test func invalidOrMissingEndDateInIntentProducesUnconfiguredEntry() {
		let calendar = Self.utcCalendar()
		let today = Self.date(2026, 7, 6, calendar: calendar)
		let provider = CountdownTimelineProvider()

		let unsetIntent = CountdownConfigurationIntent()
		#expect(
			provider.entry(for: unsetIntent, at: today, calendar: calendar).state == .unconfigured
		)

		let invalidEndIntent = CountdownConfigurationIntent()
		invalidEndIntent.endDate = "31022026"
		#expect(
			provider.entry(for: invalidEndIntent, at: today, calendar: calendar).state
				== .unconfigured
		)
	}

	// MARK: - Completed State

	@Test func completedOnEndDateAndAfterClampsToZeroAndFullProgress() {
		let calendar = Self.utcCalendar()
		let start = Self.date(2026, 7, 1, calendar: calendar)
		let end = Self.date(2026, 7, 11, calendar: calendar)

		let onEndDate = CountdownCalculator.state(
			title: "Launch",
			startDate: start,
			endDate: end,
			currentDate: Self.date(2026, 7, 11, hour: 23, minute: 59, calendar: calendar),
			calendar: calendar
		)
		#expect(onEndDate == .configured(title: "Launch", remainingDays: 0, progress: 1.0))

		let daysAfterEnd = CountdownCalculator.state(
			title: "Launch",
			startDate: start,
			endDate: end,
			currentDate: Self.date(2026, 7, 25, calendar: calendar),
			calendar: calendar
		)
		#expect(daysAfterEnd == .configured(title: "Launch", remainingDays: 0, progress: 1.0))
	}

	// MARK: - Date Range Validation

	@Test func sameDayRangeIsImmediatelyCompleted() {
		let calendar = Self.utcCalendar()
		let day = Self.date(2026, 7, 6, calendar: calendar)

		let state = CountdownCalculator.state(
			title: "Today",
			startDate: Self.date(2026, 7, 6, hour: 22, calendar: calendar),
			endDate: Self.date(2026, 7, 6, hour: 6, calendar: calendar),
			currentDate: day,
			calendar: calendar
		)

		#expect(state == .configured(title: "Today", remainingDays: 0, progress: 1.0))
	}

	@Test func endBeforeStartIsInvalid() {
		let calendar = Self.utcCalendar()
		let start = Self.date(2026, 7, 6, calendar: calendar)
		let end = Self.date(2026, 7, 5, calendar: calendar)

		let state = CountdownCalculator.state(
			title: "Broken",
			startDate: start,
			endDate: end,
			currentDate: start,
			calendar: calendar
		)

		#expect(state == .invalid(.endBeforeStart))
	}

	// MARK: - Title Fallback

	@Test func titleFallbackTrimsWhitespaceAndDefaultsToCountdown() {
		let nilIntent = CountdownConfigurationIntent()
		nilIntent.eventName = nil
		#expect(nilIntent.displayTitle == "Countdown")

		let blankIntent = CountdownConfigurationIntent()
		blankIntent.eventName = "  \n\t  "
		#expect(blankIntent.displayTitle == "Countdown")

		let paddedIntent = CountdownConfigurationIntent()
		paddedIntent.eventName = "  Mars trip \n"
		#expect(paddedIntent.displayTitle == "Mars trip")
	}

	// MARK: - Day & Progress Calculation Including DST

	@Test func calendarDayDistanceMatchesReferenceTable() {
		let calendar = Self.utcCalendar()
		let start = Self.date(2026, 7, 1, calendar: calendar)
		let end = Self.date(2026, 7, 11, calendar: calendar)

		#expect(
			CountdownCalculator.state(
				title: "Goal",
				startDate: start,
				endDate: end,
				currentDate: Self.date(2026, 7, 1, hour: 23, calendar: calendar),
				calendar: calendar
			) == .configured(title: "Goal", remainingDays: 10, progress: 0.0)
		)

		#expect(
			CountdownCalculator.state(
				title: "Goal",
				startDate: start,
				endDate: end,
				currentDate: Self.date(2026, 7, 6, hour: 1, calendar: calendar),
				calendar: calendar
			) == .configured(title: "Goal", remainingDays: 5, progress: 0.5)
		)

		#expect(
			CountdownCalculator.state(
				title: "Goal",
				startDate: start,
				endDate: end,
				currentDate: Self.date(2026, 7, 11, hour: 0, calendar: calendar),
				calendar: calendar
			) == .configured(title: "Goal", remainingDays: 0, progress: 1.0)
		)
	}

	@Test func dstSpringForwardAndFallBackPreserveWholeCalendarDays() {
		var nyCalendar = Calendar(identifier: .gregorian)
		nyCalendar.timeZone = TimeZone(identifier: "America/New_York")!

		// US spring forward in 2026 is March 8 (23-hour day).
		let springStart = Self.date(2026, 3, 7, hour: 12, calendar: nyCalendar)
		let springCurrent = Self.date(2026, 3, 9, hour: 12, calendar: nyCalendar)
		let springEnd = Self.date(2026, 3, 11, hour: 12, calendar: nyCalendar)

		#expect(
			CountdownCalculator.state(
				title: "Spring",
				startDate: springStart,
				endDate: springEnd,
				currentDate: springCurrent,
				calendar: nyCalendar
			) == .configured(title: "Spring", remainingDays: 2, progress: 0.5)
		)

		// US fall back in 2026 is November 1 (25-hour day).
		let fallStart = Self.date(2026, 10, 31, hour: 12, calendar: nyCalendar)
		let fallCurrent = Self.date(2026, 11, 2, hour: 12, calendar: nyCalendar)
		let fallEnd = Self.date(2026, 11, 4, hour: 12, calendar: nyCalendar)

		#expect(
			CountdownCalculator.state(
				title: "Fall",
				startDate: fallStart,
				endDate: fallEnd,
				currentDate: fallCurrent,
				calendar: nyCalendar
			) == .configured(title: "Fall", remainingDays: 2, progress: 0.5)
		)
	}

	// MARK: - Disallow Future Start Dates & Reload Policy

	@Test func futureStartDateIsInvalidAndSchedulesNextDayReload() {
		let calendar = Self.utcCalendar()
		let today = Self.date(2026, 7, 6, calendar: calendar)
		let tomorrow = Self.date(2026, 7, 7, calendar: calendar)
		let nextWeek = Self.date(2026, 7, 13, calendar: calendar)

		let state = CountdownCalculator.state(
			title: "Future",
			startDate: tomorrow,
			endDate: nextWeek,
			currentDate: today,
			calendar: calendar
		)
		#expect(state == .invalid(.futureStartDate))

		let provider = CountdownTimelineProvider()

		let unset = provider.makeTimeline(
			for: CountdownConfigurationIntent(), at: today, calendar: calendar)
		#expect(unset.entries.count == 1)
		#expect(unset.policy == .never)

		let completed = CountdownConfigurationIntent()
		completed.startDate = "01072026"
		completed.endDate = "06072026"
		let completedTimeline = provider.makeTimeline(for: completed, at: today, calendar: calendar)
		#expect(completedTimeline.entries.count == 1)
		#expect(completedTimeline.policy == .never)

		let active = CountdownConfigurationIntent()
		active.startDate = "01072026"
		active.endDate = "13072026"
		let activeTimeline = provider.makeTimeline(for: active, at: today, calendar: calendar)
		#expect(activeTimeline.policy == .atEnd)
		#expect(activeTimeline.entries.first?.date == today)
		#expect(activeTimeline.entries.last?.date == calendar.startOfDay(for: tomorrow))
		if case .configured(_, let todayRemaining, _) = activeTimeline.entries[0].state,
			case .configured(_, let tomorrowRemaining, _) = activeTimeline.entries[1].state
		{
			#expect(tomorrowRemaining == todayRemaining - 1)
		} else {
			Issue.record("Expected configured entries for an active countdown")
		}
	}

	// MARK: - Strict Numeric DDMMYYYY Parsing (ADR-021)

	@Test func numericDateParsingValidatesCalendarDaysAndTodayToken() {
		let calendar = Self.utcCalendar()
		let current = Self.date(2026, 7, 6, hour: 15, minute: 30, calendar: calendar)

		let intent = CountdownConfigurationIntent()
		intent.startDate = "  today "
		#expect(intent.resolvedStartDate(relativeTo: current, calendar: calendar) == current)

		intent.startDate = "01072026"
		#expect(
			intent.resolvedStartDate(relativeTo: current, calendar: calendar)
				== Self.date(2026, 7, 1, hour: 0, calendar: calendar)
		)

		intent.startDate = "invalid"
		#expect(intent.resolvedStartDate(relativeTo: current, calendar: calendar) == current)

		// Valid leap day
		intent.endDate = "29022024"
		#expect(
			intent.resolvedEndDate(calendar: calendar)
				== Self.date(2024, 2, 29, hour: 0, calendar: calendar)
		)

		// Invalid dates and non-conforming formats must return nil
		let invalidInputs = [
			"29022026",
			"31022026",
			"32012026",
			"01132026",
			"01/07/2026",
			"01-07-2026",
			"1072026",
			"010720261",
			"٠١٠٧٢٠٢٦",
			"",
			"   ",
		]
		for badInput in invalidInputs {
			intent.endDate = badInput
			#expect(
				intent.resolvedEndDate(calendar: calendar) == nil,
				"Expected \(badInput) to be rejected"
			)
		}
	}
}
