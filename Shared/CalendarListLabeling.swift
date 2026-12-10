//
//  CalendarListLabeling.swift
//  smpl-widgets
//
//  Created by Nitish on 12/11/26.
//

import Foundation

enum CalendarListLabeling {
	static var untitledTitle: String {
		String(localized: "Untitled Calendar")
	}

	static func displayTitle(_ title: String) -> String {
		title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? untitledTitle : title
	}

	static func collidingTitles(in titles: [String]) -> Set<String> {
		var seen: Set<String> = []
		var colliding: Set<String> = []

		for title in titles {
			let key = collisionKey(title)
			if !seen.insert(key).inserted {
				colliding.insert(key)
			}
		}

		return colliding
	}

	static func sourceCaption(
		title: String,
		sourceTitle: String,
		collidingTitles: Set<String>
	) -> String? {
		let source = sourceTitle.trimmingCharacters(in: .whitespacesAndNewlines)
		guard !source.isEmpty, collidingTitles.contains(collisionKey(title)) else {
			return nil
		}

		return source
	}

	private static func collisionKey(_ title: String) -> String {
		displayTitle(title)
			.trimmingCharacters(in: .whitespacesAndNewlines)
			.lowercased()
	}
}
