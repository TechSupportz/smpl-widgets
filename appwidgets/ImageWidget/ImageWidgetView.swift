//
//  ImageWidgetView.swift
//  appwidgets
//
//  Created by Nitish on 03/22/26.
//

import ImageIO
import SwiftUI
import UIKit
import WidgetKit

struct ImageWidgetView: View {
	@Environment(\.widgetFamily) private var family
	@Environment(\.redactionReasons) private var redactionReasons
	@Environment(\.showsWidgetContainerBackground) private var showsBackground

	let entry: ImageEntry

	private let insetPadding: CGFloat = 10

	private var frameInset: CGFloat {
		showsBackground ? insetPadding : 0
	}

	private var isPlaceholder: Bool {
		redactionReasons.contains(.placeholder) || entry.isPlaceholder
	}

	private var widgetURL: URL? {
		entry.isLocked ? PremiumConfiguration.paywallURL : URL(string: "smplwidgets://image")
	}

	var body: some View {
		Group {
			if isPlaceholder {
				placeholderView
			} else if let widgetImage {
				imageContent(widgetImage)
			} else {
				emptyStateView
			}
		}
		.premiumLockedWidgetStyle(isLocked: entry.isLocked)
		.widgetURL(widgetURL)
	}

	private var placeholderView: some View {
		ContainerRelativeShape()
			.fill(.tertiary.opacity(0.18))
			.padding(frameInset)
	}

	private func imageContent(_ image: Image) -> some View {
		imageFrameContent {
			image
				.resizable()
				.widgetAccentedRenderingMode(entry.tintImage ? .accentedDesaturated : .fullColor)
				.scaledToFill()
		}
		.accessibilityElement()
		.accessibilityLabel(entry.displayName ?? "Saved photo")
		.accessibilityAddTraits(.isImage)
	}

	private func imageFrameContent<Content: View>(
		@ViewBuilder content: @escaping () -> Content
	) -> some View {
		GeometryReader { proxy in
			content()
				.frame(width: proxy.size.width, height: proxy.size.height)
				.clipped()
		}
		.clipShape(ContainerRelativeShape())
		.padding(frameInset)
	}

	private var emptyStateView: some View {
		VStack(spacing: 10) {
			Image(systemName: entry.hasSavedImages
				  ? "photo.on.rectangle.angled.fill" : "photo.badge.plus.fill")
				.font(.system(size: 32, weight: .medium))
				.foregroundStyle(.tertiary)
				.accessibilityHidden(true)

			Text(
				entry.hasSavedImages
					? "Press and hold\nto edit this widget" : "Open app to save\nan image first"
			)
			.font(.system(size: 14, weight: .regular))
			.multilineTextAlignment(.center)
			.foregroundStyle(.secondary)
		}
		.padding(16)
		.frame(maxWidth: .infinity, maxHeight: .infinity)
		.accessibilityElement(children: .combine)
	}

	private var widgetImage: Image? {
		guard let data = entry.imageData else {
			return nil
		}
		guard let uiImage = downsampledImage(from: data) else {
			return nil
		}
		return Image(uiImage: uiImage)
	}

	private func downsampledImage(from data: Data) -> UIImage? {
		let maxPixelSize: CGFloat
		switch family {
		case .systemSmall:
			maxPixelSize = 900
		case .systemMedium:
			maxPixelSize = 1200
		case .systemLarge:
			maxPixelSize = 1400
		default:
			maxPixelSize = 900
		}

		guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
			return UIImage(data: data)
		}

		let options: CFDictionary =
			[
				kCGImageSourceCreateThumbnailFromImageAlways: true,
				kCGImageSourceCreateThumbnailWithTransform: true,
				kCGImageSourceShouldCacheImmediately: true,
				kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
			] as CFDictionary

		guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else {
			return UIImage(data: data)
		}

		return UIImage(cgImage: cgImage)
	}
}
