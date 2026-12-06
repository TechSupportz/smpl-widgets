//
//  CountdownTimelineProvider.swift
//  appwidgets
//
//  Created by Nitish on 06/07/26.
//

import AppIntents
import Foundation
import WidgetKit

struct CountdownTimelineProvider: AppIntentTimelineProvider {
	typealias Entry = CountdownEntry
	typealias Intent = CountdownConfigurationIntent

	func placeholder(in context: Context) -> CountdownEntry {
		.preview
	}

	func snapshot(
		for configuration: CountdownConfigurationIntent,
		in context: Context
	) async -> CountdownEntry {
		context.isPreview ? .preview : entry(for: configuration, at: .now)
	}

	func timeline(
		for configuration: CountdownConfigurationIntent,
		in context: Context
	) async -> Timeline<CountdownEntry> {
		makeTimeline(for: configuration, at: Date())
	}

	func makeTimeline(
		for configuration: CountdownConfigurationIntent,
		at currentDate: Date,
		calendar: Calendar = .current
	) -> Timeline<CountdownEntry> {
		let currentEntry = entry(for: configuration, at: currentDate, calendar: calendar)

		switch currentEntry.state {
		case .unconfigured, .invalid(.endBeforeStart):
			return Timeline(entries: [currentEntry], policy: .never)
		case .configured(_, let remainingDays, _) where remainingDays == 0:
			return Timeline(entries: [currentEntry], policy: .never)
		case .invalid(.futureStartDate), .configured:
			let startOfToday = calendar.startOfDay(for: currentDate)
			let nextDay =
				calendar.date(byAdding: .day, value: 1, to: startOfToday)
				?? currentDate.startOfNextDay
			let nextDayEntry = entry(for: configuration, at: nextDay, calendar: calendar)
			return Timeline(entries: [currentEntry, nextDayEntry], policy: .atEnd)
		}
	}

	func entry(
		for configuration: CountdownConfigurationIntent,
		at currentDate: Date,
		calendar: Calendar = .current
	) -> CountdownEntry {
		let startDate = configuration.resolvedStartDate(
			relativeTo: currentDate,
			calendar: calendar
		)
		let state = CountdownCalculator.state(
			title: configuration.displayTitle,
			startDate: startDate,
			endDate: configuration.resolvedEndDate(calendar: calendar),
			currentDate: currentDate,
			calendar: calendar
		)

		return CountdownEntry(
			date: currentDate,
			state: state,
			accent: configuration.resolvedAccent
		)
	}
}
