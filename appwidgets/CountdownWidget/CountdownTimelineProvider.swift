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
		let currentDate = Date()
		let currentEntry = entry(for: configuration, at: currentDate)

		switch currentEntry.state {
		case .unconfigured, .invalid(.endBeforeStart):
			return Timeline(entries: [currentEntry], policy: .never)
		case .configured(_, let remainingDays, _) where remainingDays == 0:
			return Timeline(entries: [currentEntry], policy: .never)
		case .invalid(.futureStartDate), .configured:
			let nextDayEntry = entry(for: configuration, at: currentDate.startOfNextDay)
			return Timeline(entries: [currentEntry, nextDayEntry], policy: .atEnd)
		}
	}

	private func entry(
		for configuration: CountdownConfigurationIntent,
		at currentDate: Date
	) -> CountdownEntry {
		let startDate = configuration.resolvedStartDate(relativeTo: currentDate)
		let state = CountdownCalculator.state(
			title: configuration.displayTitle,
			startDate: startDate,
			endDate: configuration.resolvedEndDate(),
			currentDate: currentDate
		)

		return CountdownEntry(
			date: currentDate,
			state: state,
			accent: configuration.resolvedAccent
		)
	}
}
