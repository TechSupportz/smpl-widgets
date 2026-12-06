//
//  ImageEntry.swift
//  appwidgets
//
//  Created by Nitish on 03/22/26.
//

import Foundation
import WidgetKit

struct ImageEntry: TimelineEntry {
	let date: Date
	let imageData: Data?
	let hasSavedImages: Bool
	let tintImage: Bool
	let isPlaceholder: Bool
	let isLocked: Bool
	let displayName: String?

	init(
		date: Date,
		imageData: Data?,
		hasSavedImages: Bool = false,
		tintImage: Bool = false,
		isPlaceholder: Bool = false,
		isLocked: Bool = false,
		displayName: String? = nil
	) {
		self.date = date
		self.imageData = imageData
		self.hasSavedImages = hasSavedImages
		self.tintImage = tintImage
		self.isPlaceholder = isPlaceholder
		self.isLocked = isLocked
		self.displayName = displayName
	}
}
