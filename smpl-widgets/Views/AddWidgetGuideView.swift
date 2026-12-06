//
//  AddWidgetGuideView.swift
//  smpl-widgets
//
//  Created by Nitish on 06/12/26.
//

import SwiftUI

struct AddWidgetGuideView: View {
	private struct GuideStep: Identifiable {
		let id: Int
		let symbol: String
		let text: LocalizedStringKey
	}

	private let steps: [GuideStep] = [
		GuideStep(id: 1, symbol: "hand.tap", text: "Touch and hold an empty area of your Home Screen until the icons jiggle."),
		GuideStep(id: 2, symbol: "plus.circle", text: "Tap **Edit** in the top corner, then **Add Widget**."),
		GuideStep(id: 3, symbol: "magnifyingglass", text: "Search for **smpl** and choose a widget and size."),
		GuideStep(id: 4, symbol: "checkmark.circle", text: "Tap **Add Widget**, drag it into place, then tap **Done**."),
	]

	var body: some View {
		Form {
			Section {
				ForEach(steps) { step in
					Label {
						Text(step.text)
							.fixedSize(horizontal: false, vertical: true)
					} icon: {
						Image(systemName: step.symbol)
							.foregroundStyle(.tint)
							.accessibilityHidden(true)
					}
				}
			} footer: {
				Text(
					"To change a widget later, touch and hold it and choose Edit Widget. On iPhone, widgets also appear in StandBy: charge it on its side while it's locked, then swipe between views."
				)
			}
		}
		.navigationTitle("Add a Widget")
		.navigationBarTitleDisplayMode(.inline)
	}
}

#Preview {
	NavigationStack {
		AddWidgetGuideView()
	}
}
