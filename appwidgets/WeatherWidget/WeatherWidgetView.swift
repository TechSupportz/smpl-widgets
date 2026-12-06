//
//  WeatherWidgetView.swift
//  appwidgets
//
//  Created by Nitish on 11/11/25.
//

import SwiftUI
import WidgetKit

struct WeatherWidgetView: View {
	var entry: WeatherEntry

	private var isError: Bool {
		entry.condition.contains("error")
	}

	private var isLocationError: Bool {
		isError && entry.condition.contains("location")
	}

	var conditionText: String {
		if isLocationError {
			return "No Location"
		}

		return isError ? "Unavailable" : entry.condition
	}

	var temperatureText: String {
		guard !isError else {
			return "--°"
		}

		return entry.temperature.formatted(
			.measurement(
				width: .narrow,
				usage: .weather,
				numberFormatStyle: .number.precision(.fractionLength(0))
			)
		)
	}

	var symbol: String {
		entry.condition == "error,location" ? "location.slash.circle.fill" : entry.symbol
	}

	var body: some View {
		VStack {
			VStack(alignment: .leading, spacing: 8) {
				Text(conditionText.capitalized)
					.font(.system(size: 26))
					.padding(.vertical, -5)
					.fontWidth(.condensed)
					.fontWeight(.semibold)
					.minimumScaleFactor(0.5)
					.lineLimit(2)
				Text(temperatureText)
					.font(.system(size: 32))
					.padding(.vertical, -6)
					.fontWidth(.compressed)
					.fontWeight(.medium)
					.foregroundStyle(.secondary)
					.lineLimit(1)
					.minimumScaleFactor(0.7)
					.contentTransition(.numericText())
			}
			.frame(
				minWidth: 0,
				maxWidth: .infinity,
				alignment: .topLeading
			)
			Spacer()
			Image(systemName: symbol)
				.symbolVariant(.fill)
				.widgetAccentable()
				.font(.system(size: 64))
				.fontWidth(.compressed)
				.fontWeight(.medium)
				.scaledToFit()
				.frame(
					minWidth: 0,
					maxWidth: .infinity,
					minHeight: 64,
					maxHeight: 64,
					alignment: .bottomTrailing
				)
		}
		.accessibilityElement(children: .ignore)
		.accessibilityLabel(accessibilityDescription)
		.premiumLockedWidgetStyle(isLocked: entry.isLocked)
		.widgetURL(widgetURL)
	}

	private var accessibilityDescription: String {
		if isLocationError {
			return "Weather unavailable. Location access is needed. Opens smpl."
		}

		if isError {
			return "Weather unavailable"
		}

		return "\(conditionText.capitalized), \(temperatureText)"
	}

	private var widgetURL: URL? {
		if entry.isLocked {
			return PremiumConfiguration.paywallURL
		}

		return URL(string: isLocationError ? "smplwidgets://permissions/weather" : "smplwidgets://weather")
	}
}
