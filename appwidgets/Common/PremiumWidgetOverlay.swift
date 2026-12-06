//
//  PremiumWidgetOverlay.swift
//  appwidgets
//
//  Created by OpenCode on 26/04/26.
//

import SwiftUI
import WidgetKit

extension View {
	func premiumLockedWidgetStyle(isLocked: Bool) -> some View {
		modifier(PremiumLockedWidgetModifier(isLocked: isLocked))
	}
}

private struct PremiumLockedWidgetModifier: ViewModifier {
	let isLocked: Bool

	func body(content: Content) -> some View {
		ZStack {
			content
				.frame(maxWidth: .infinity, maxHeight: .infinity)
				.blur(radius: isLocked ? 10 : 0)
				.opacity(isLocked ? 0.3 : 1)
				.accessibilityHidden(isLocked)

			if isLocked {
				PremiumWidgetOverlay()
			}
		}
	}
}

private struct PremiumWidgetOverlay: View {
	var body: some View {
		ZStack {

			VStack(spacing: 8) {
				Image(systemName: "lock.fill")
					.font(.system(size: 20, weight: .semibold))
					.widgetAccentable()
					.accessibilityHidden(true)

				Text(PremiumConfiguration.widgetOverlayTitle)
					.font(.system(size: 14, weight: .semibold))
					.multilineTextAlignment(.center)

				Text("Tap to purchase in-app")
					.font(.system(size: 12, weight: .medium))
					.foregroundStyle(.secondary)
					.multilineTextAlignment(.center)
			}
			.padding(12)
			.accessibilityElement(children: .combine)
		}
		.frame(maxWidth: .infinity, maxHeight: .infinity)
	}
}
