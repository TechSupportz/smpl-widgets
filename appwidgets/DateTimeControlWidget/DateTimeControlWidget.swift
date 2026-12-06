//
//  DateTimeControlWidget.swift
//  appwidgets
//
//  Created by Nitish on 10/05/26.
//

import AppIntents
import SwiftUI
import WidgetKit

struct DateTimeControlWidget: ControlWidget {
	let kind: String = "DateTimeControlWidget"

	var body: some ControlWidgetConfiguration {
		StaticControlConfiguration(kind: kind, provider: DateTimeControlValueProvider()) { currentDate in
			ControlWidgetButton(action: DateTimeControlIntent()) {
				Label {
					VStack {
						Text(currentDate, format: .dateTime.day().month(.defaultDigits).year(.twoDigits))
						Text(currentDate, format: .dateTime.weekday(.wide))
					}
				} icon: {
					Image(systemName: "calendar.circle.fill")
				}
			}
		}
		.displayName("smpl.date")
		.description("Shows today's date. Tap to open Calendar.")
	}
}

private struct DateTimeControlValueProvider: ControlValueProvider {
	var previewValue: Date { .now }

	func currentValue() async throws -> Date {
		.now
	}
}

struct DateTimeControlIntent: AppIntent {
	static var title: LocalizedStringResource = "Open Calendar"
	static var description = IntentDescription("Opens Calendar to today.")

	func perform() async throws -> some IntentResult {
		guard let url = URL(string: "smplwidgets://calendar") else {
			throw URLError(.badURL)
		}
		return .result(opensIntent: OpenURLIntent(url))
	}
}
