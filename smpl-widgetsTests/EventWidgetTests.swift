//
//  EventWidgetTests.swift
//  smpl-widgetsTests
//

import EventKit
import Foundation
import Testing
import WidgetKit

struct EventWidgetTests {
	private static func utcCalendar() -> Calendar {
		var calendar = Calendar(identifier: .gregorian)
		calendar.timeZone = TimeZone(secondsFromGMT: 0)!
		return calendar
	}

	private static func date(
		_ year: Int,
		_ month: Int,
		_ day: Int,
		hour: Int = 0,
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

	@Test func eventStateFollowsHalfOpenInProgressInterval() {
		let calendar = Self.utcCalendar()
		let start = Self.date(2026, 7, 6, hour: 10, calendar: calendar)
		let end = Self.date(2026, 7, 6, hour: 11, calendar: calendar)
		let event = WidgetEvent(title: "Standup", startDate: start, endDate: end)

		#expect(event.state(at: start.addingTimeInterval(-1)) == .upcoming)
		#expect(event.state(at: start) == .inProgress)
		#expect(event.state(at: end.addingTimeInterval(-1)) == .inProgress)
		#expect(event.state(at: end) == .recentlyEnded)
	}

	@Test func eventOverlapAndMultiDayDetection() {
		let calendar = Self.utcCalendar()
		let day1 = Self.date(2026, 7, 6, hour: 12, calendar: calendar)
		let day2 = Self.date(2026, 7, 7, hour: 12, calendar: calendar)

		let singleDay = WidgetEvent(
			title: "Single",
			startDate: Self.date(2026, 7, 6, hour: 0, calendar: calendar),
			endDate: Self.date(2026, 7, 7, hour: 0, calendar: calendar),
			isAllDay: true
		)
		#expect(singleDay.overlaps(day: day1, calendar: calendar))
		#expect(!singleDay.overlaps(day: day2, calendar: calendar))
		#expect(!singleDay.spansMultipleDays(calendar: calendar))

		let multiDay = WidgetEvent(
			title: "Conference",
			startDate: Self.date(2026, 7, 6, hour: 9, calendar: calendar),
			endDate: Self.date(2026, 7, 7, hour: 17, calendar: calendar)
		)
		#expect(multiDay.overlaps(day: day1, calendar: calendar))
		#expect(multiDay.overlaps(day: day2, calendar: calendar))
		#expect(multiDay.spansMultipleDays(calendar: calendar))
	}

	@Test func sortedAndDisplayableEventsHonorAllDayOrderAndTenMinuteGrace() {
		let calendar = Calendar.current
		let now = calendar.date(
			from: DateComponents(year: 2026, month: 7, day: 6, hour: 12, minute: 0)
		)!
		let startOfToday = calendar.startOfDay(for: now)
		let startOfTomorrow = calendar.date(byAdding: .day, value: 1, to: startOfToday)!

		let allDay = WidgetEvent(
			title: "All Day",
			startDate: startOfToday,
			endDate: startOfTomorrow,
			isAllDay: true
		)
		let endedLongAgo = WidgetEvent(
			title: "Old",
			startDate: now.addingTimeInterval(-3600),
			endDate: now.addingTimeInterval(-601)
		)
		let endedRecently = WidgetEvent(
			title: "Recent",
			startDate: now.addingTimeInterval(-3600),
			endDate: now.addingTimeInterval(-300)
		)
		let upcoming = WidgetEvent(
			title: "Upcoming",
			startDate: now.addingTimeInterval(1800),
			endDate: now.addingTimeInterval(3600)
		)

		let entry = EventEntry(
			date: now,
			events: [upcoming, endedLongAgo, allDay, endedRecently]
		)

		#expect(entry.sortedEvents.map(\.title) == ["All Day", "Old", "Recent", "Upcoming"])
		#expect(entry.displayableEvents.map(\.title) == ["All Day", "Recent", "Upcoming"])
	}

	@Test func upcomingDaysGroupsFutureEventsAndExcludesTodayAndOutOfWindow() {
		let calendar = Calendar.current
		let now = calendar.date(
			from: DateComponents(year: 2026, month: 7, day: 6, hour: 9, minute: 0)
		)!
		let startOfToday = calendar.startOfDay(for: now)
		let tomorrow = calendar.date(byAdding: .day, value: 1, to: startOfToday)!
		let dayAfter = calendar.date(byAdding: .day, value: 2, to: startOfToday)!
		let farFuture = calendar.date(byAdding: .day, value: 20, to: startOfToday)!

		let todayEvent = WidgetEvent(
			title: "Today",
			startDate: now.addingTimeInterval(3600),
			endDate: now.addingTimeInterval(7200)
		)
		let tomorrowLate = WidgetEvent(
			title: "Tomorrow Late",
			startDate: tomorrow.addingTimeInterval(14 * 3600),
			endDate: tomorrow.addingTimeInterval(15 * 3600)
		)
		let tomorrowEarly = WidgetEvent(
			title: "Tomorrow Early",
			startDate: tomorrow.addingTimeInterval(9 * 3600),
			endDate: tomorrow.addingTimeInterval(10 * 3600)
		)
		let dayAfterEvent = WidgetEvent(
			title: "Day After",
			startDate: dayAfter.addingTimeInterval(10 * 3600),
			endDate: dayAfter.addingTimeInterval(11 * 3600)
		)
		let outOfWindow = WidgetEvent(
			title: "Out of Window",
			startDate: farFuture.addingTimeInterval(10 * 3600),
			endDate: farFuture.addingTimeInterval(11 * 3600)
		)

		let entry = EventEntry(
			date: now,
			events: [todayEvent, tomorrowLate, tomorrowEarly, dayAfterEvent, outOfWindow],
			upcomingWindowDays: 14
		)

		let grouped = entry.upcomingDaysEvents
		#expect(grouped.count == 2)
		#expect(grouped[0].date == tomorrow)
		#expect(grouped[0].events.map(\.title) == ["Tomorrow Early", "Tomorrow Late"])
		#expect(grouped[1].date == dayAfter)
		#expect(grouped[1].events.map(\.title) == ["Day After"])
	}
}
