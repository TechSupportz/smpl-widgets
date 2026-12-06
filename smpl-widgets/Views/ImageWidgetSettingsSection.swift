//
//  ImageWidgetSettingsSection.swift
//  smpl-widgets
//
//  Created by Nitish on 22/03/26.
//

import ImageIO
import PhotosUI
import SwiftUI
import UIKit
import WidgetKit

struct ImageWidgetSettingsSection: View {
	let isSaving: Bool
	let slots: [ImageSlotMetadata]

	@Binding var selectedImageSlotItem: PhotosPickerItem?
	var onDeleteSlot: (ImageSlotMetadata) -> Void
	var onCropSaved: () -> Void

	@State private var editingPayload: EditingSlotPayload?
	@State private var slotPendingDeletion: ImageSlotMetadata?

	var body: some View {
		PremiumGatedSection {
			ForEach(slots) { slot in
				slotRow(slot)
			}
			.onDelete { offsets in
				if let index = offsets.first {
					slotPendingDeletion = slots[index]
				}
			}

			PhotosPicker(
				selection: $selectedImageSlotItem,
				matching: .images
			) {
				HStack {
					Label(
						isSaving ? "Adding Photo…" : "Add Photo",
						systemImage: "photo.badge.plus"
					)
					if isSaving {
						Spacer()
						ProgressView()
					}
				}
			}
			.disabled(isSaving)
		} header: {
			Text("Photos")
		} footer: {
			Text(
				slots.isEmpty
					? "Photos are copied into the app, so full library access isn't needed."
					: "Tap a photo to adjust how it's cropped in the widget."
			)
		}
		.sheet(item: $editingPayload) { payload in
			ImageCropEditorView(
				slot: payload.slot,
				image: payload.image,
				onSave: {
					onCropSaved()
					WidgetCenter.shared.reloadTimelines(ofKind: "ImageWidget")
				}
			)
		}
		.confirmationDialog(
			"Delete Photo?",
			isPresented: Binding(
				get: { slotPendingDeletion != nil },
				set: { isPresented in
					if !isPresented {
						slotPendingDeletion = nil
					}
				}
			),
			titleVisibility: .visible,
			presenting: slotPendingDeletion
		) { slot in
			Button("Delete Photo", role: .destructive) {
				onDeleteSlot(slot)
			}
		} message: { _ in
			Text("Image widgets showing this photo will be empty until you choose another one.")
		}
	}

	private func slotRow(_ slot: ImageSlotMetadata) -> some View {
		Button {
			openCropEditor(for: slot)
		} label: {
			HStack(spacing: 12) {
				ImageSlotThumbnail(slotID: slot.id)

				Text(slot.displayName)
					.foregroundStyle(.primary)
					.lineLimit(1)
					.frame(maxWidth: .infinity, alignment: .leading)

				Image(systemName: "crop")
					.foregroundStyle(.secondary)
					.accessibilityHidden(true)
			}
		}
		.accessibilityLabel(slot.displayName)
		.accessibilityHint("Adjusts how this photo is cropped in the widget")
		.contextMenu {
			Button("Adjust Crop", systemImage: "crop") {
				openCropEditor(for: slot)
			}
			Button("Delete", systemImage: "trash", role: .destructive) {
				slotPendingDeletion = slot
			}
		}
	}

	private func openCropEditor(for slot: ImageSlotMetadata) {
		let latestSlot = ImageWidgetStorage.shared.slot(for: slot.id) ?? slot
		guard let data = ImageWidgetStorage.shared.imageData(forSlotID: latestSlot.id),
			let image = UIImage(data: data)
		else {
			return
		}

		editingPayload = EditingSlotPayload(slot: latestSlot, image: image)
	}
}

private struct EditingSlotPayload: Identifiable {
	let slot: ImageSlotMetadata
	let image: UIImage

	var id: String { slot.id }
}

private struct ImageSlotThumbnail: View {
	let slotID: String
	@State private var image: UIImage?

	var body: some View {
		Group {
			if let image {
				Image(uiImage: image)
					.resizable()
					.scaledToFill()
			} else {
				Image(systemName: "photo")
					.font(.footnote)
					.foregroundStyle(.secondary)
					.frame(maxWidth: .infinity, maxHeight: .infinity)
					.background(.fill.tertiary)
			}
		}
		.frame(width: 40, height: 40)
		.clipShape(.rect(cornerRadius: 8))
		.accessibilityHidden(true)
		.task(id: slotID) {
			guard let data = ImageWidgetStorage.shared.imageData(forSlotID: slotID) else {
				image = nil
				return
			}

			image = await Self.thumbnail(from: data)
		}
	}

	private static func thumbnail(from data: Data) async -> UIImage? {
		await Task.detached(priority: .utility) {
			guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
				return nil
			}

			let options =
				[
					kCGImageSourceCreateThumbnailFromImageAlways: true,
					kCGImageSourceCreateThumbnailWithTransform: true,
					kCGImageSourceShouldCacheImmediately: true,
					kCGImageSourceThumbnailMaxPixelSize: 120,
				] as CFDictionary

			guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else {
				return nil
			}

			return UIImage(cgImage: cgImage)
		}
		.value
	}
}

// MARK: - Previews

#if DEBUG
	private let mockSlots: [ImageSlotMetadata] = [
		ImageSlotMetadata(
			id: "1",
			displayName: "Beach Trip - Jan 1, 2025",
			fileName: "IMG_001.jpg",
			createdAt: .now
		),
		ImageSlotMetadata(
			id: "2",
			displayName: "Sunset - Mar 5, 2025",
			fileName: "IMG_002.jpg",
			createdAt: .now
		),
	]

	#Preview("With slots") {
		Form {
			ImageWidgetSettingsSection(
				isSaving: false,
				slots: mockSlots,
				selectedImageSlotItem: .constant(nil),
				onDeleteSlot: { _ in },
				onCropSaved: {}
			)
		}
		.environment(PurchaseManager.previewUnlocked)
	}

	#Preview("Saving") {
		Form {
			ImageWidgetSettingsSection(
				isSaving: true,
				slots: [],
				selectedImageSlotItem: .constant(nil),
				onDeleteSlot: { _ in },
				onCropSaved: {}
			)
		}
		.environment(PurchaseManager.previewUnlocked)
	}
#endif
