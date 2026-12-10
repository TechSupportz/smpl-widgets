//
//  ImageCropEditorView.swift
//  smpl-widgets
//
//  Created by Nitish on 04/21/26.
//

import SwiftUI
import UIKit

struct ImageCropEditorView: View {
	let slot: ImageSlotMetadata
	let originalImage: UIImage
	var onSave: () -> Void

	@Environment(\.dismiss) private var dismiss
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@State private var resetFeedbackCount = 0
	@State private var displayName: String
	@State private var squareCrop: CropRect
	@State private var wideCrop: CropRect
	@State private var selectedGroup: WidgetCropFamilyGroup = .square
	@State private var editorContainerSize: CGSize = .zero

	@State private var scale: CGFloat = 1.0
	@State private var offset: CGSize = .zero
	@State private var lastScale: CGFloat = 1.0
	@State private var lastOffset: CGSize = .zero

	init(slot: ImageSlotMetadata, image: UIImage, onSave: @escaping () -> Void) {
		self.slot = slot
		self.originalImage = image
		self.onSave = onSave

		_displayName = State(initialValue: slot.displayName)
		_squareCrop = State(
			initialValue: slot.cropSquare
				?? CropRect.defaultCrop(
					imageSize: image.size, maskAspect: WidgetCropFamilyGroup.square.maskAspectRatio)
		)
		_wideCrop = State(
			initialValue: slot.cropWide
				?? CropRect.defaultCrop(
					imageSize: image.size, maskAspect: WidgetCropFamilyGroup.wide.maskAspectRatio))
	}

	var body: some View {
		NavigationStack {
			scrollContent
				.navigationTitle(navigationTitle)
				.navigationBarTitleDisplayMode(.inline)
				.toolbar {
					ToolbarItem(placement: .principal) {
						Text(navigationTitle)
							.font(.headline)
							.lineLimit(1)
							.truncationMode(.middle)
					}
					ToolbarItem(placement: .cancellationAction) {
						Button("Cancel", role: .cancel) {
							dismiss()
						}
					}
					ToolbarItem(placement: .confirmationAction) {
						Button("Save") {
							saveAndDismiss()
						}
					}
				}
		}
	}

	private var navigationTitle: String {
		let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
		return trimmed.isEmpty ? slot.displayName : trimmed
	}

	private var cropAnimation: Animation? {
		reduceMotion ? nil : .spring(duration: 0.35, bounce: 0)
	}

	// MARK: - Scrollable Content

	private var scrollContent: some View {
		GeometryReader { geometry in
			ScrollView(.vertical) {
				VStack(spacing: 20) {
					tabPicker
					cropEditor(
						containerWidth: geometry.size.width - ImageCropEditorLayout
							.horizontalPadding * 2,
						viewportHeight: geometry.size.height
					)
					controls
					nameField
				}
				.padding(.bottom, 32)
			}
			.scrollDismissesKeyboard(.interactively)
		}
	}

	// MARK: - Tab Picker

	private var tabPicker: some View {
		Picker("Crop Mode", selection: $selectedGroup.animation(cropAnimation)) {
			Text("Small & Large").tag(WidgetCropFamilyGroup.square)
			Text("Medium").tag(WidgetCropFamilyGroup.wide)
		}
		.pickerStyle(.segmented)
		.sensoryFeedback(.selection, trigger: selectedGroup)
		.padding(.horizontal)
		.padding(.top, 8)
	}

	// MARK: - Crop Editor Canvas

	private func cropEditor(containerWidth: CGFloat, viewportHeight: CGFloat) -> some View {
		GeometryReader { geo in
			let containerSize = geo.size
			let maskAspect = selectedGroup.maskAspectRatio
			let maskSize = cropMaskSize(containerSize: containerSize, maskAspect: maskAspect)
			let renderedSize = renderedImageSize(
				containerSize: containerSize,
				imageSize: originalImage.size,
				scale: scale
			)

			ZStack {
				Image(uiImage: originalImage)
					.resizable()
					.frame(width: renderedSize.width, height: renderedSize.height)
					.position(
						x: (containerSize.width / 2) + offset.width,
						y: (containerSize.height / 2) + offset.height
					)

				Rectangle()
					.fill(.black.opacity(0.5))
					.overlay {
						RoundedRectangle(cornerRadius: 20, style: .continuous)
							.frame(width: maskSize.width, height: maskSize.height)
							.blendMode(.destinationOut)
					}
					.compositingGroup()

				RoundedRectangle(cornerRadius: 20, style: .continuous)
					.stroke(.white, lineWidth: 2)
					.frame(width: maskSize.width, height: maskSize.height)
			}
			.clipped()
			.contentShape(Rectangle())
			.gesture(
				SimultaneousGesture(
					MagnifyGesture()
						.onChanged { value in
							scale = lastScale * value.magnification
							applyClamping(containerSize: containerSize, maskAspect: maskAspect)
						}
						.onEnded { _ in
							lastScale = scale
						},
					DragGesture()
						.onChanged { value in
							offset = CGSize(
								width: lastOffset.width + value.translation.width,
								height: lastOffset.height + value.translation.height
							)
							applyClamping(containerSize: containerSize, maskAspect: maskAspect)
						}
						.onEnded { _ in
							lastOffset = offset
						}
				)
			)
			.onTapGesture(count: 2) {
				resetCurrentCrop()
			}
			.accessibilityElement(children: .ignore)
			.accessibilityLabel(
				selectedGroup == .square
					? "Crop area for Small and Large widgets"
					: "Crop area for Medium widget"
			)
			.accessibilityValue("Zoom \(Int((scale * 100).rounded())) percent")
			.accessibilityHint("Swipe up or down to adjust zoom. Double tap to reset.")
			.accessibilityAction(named: "Reset Crop") {
				resetCurrentCrop()
			}
			.accessibilityAction(named: "Move Left") {
				nudgeCrop(
					by: CGSize(width: 24, height: 0), containerSize: containerSize,
					maskAspect: maskAspect)
			}
			.accessibilityAction(named: "Move Right") {
				nudgeCrop(
					by: CGSize(width: -24, height: 0), containerSize: containerSize,
					maskAspect: maskAspect)
			}
			.accessibilityAction(named: "Move Up") {
				nudgeCrop(
					by: CGSize(width: 0, height: 24), containerSize: containerSize,
					maskAspect: maskAspect)
			}
			.accessibilityAction(named: "Move Down") {
				nudgeCrop(
					by: CGSize(width: 0, height: -24), containerSize: containerSize,
					maskAspect: maskAspect)
			}
			.accessibilityAdjustableAction { direction in
				switch direction {
				case .increment:
					scale = lastScale * 1.25
				case .decrement:
					scale = lastScale * 0.8
				@unknown default:
					break
				}
				applyClamping(containerSize: containerSize, maskAspect: maskAspect)
				lastScale = scale
				lastOffset = offset
			}
			.onAppear {
				syncEditorState(to: containerSize, for: selectedGroup)
			}
			.onChange(of: containerSize) { _, newSize in
				withAnimation(cropAnimation) {
					syncEditorState(to: newSize, for: selectedGroup)
				}
			}
			.onChange(of: selectedGroup) { oldGroup, newGroup in
				guard editorContainerSize != .zero else { return }
				saveCurrentCrop(
					for: oldGroup,
					containerSize: editorContainerSize,
					maskAspect: oldGroup.maskAspectRatio
				)
				withAnimation(cropAnimation) {
					setupState(
						for: newGroup,
						containerSize: editorContainerSize,
						maskAspect: newGroup.maskAspectRatio
					)
				}
			}
		}
		.frame(maxWidth: .infinity)
		.frame(
			height: cropEditorHeight(
				containerWidth: containerWidth,
				viewportHeight: viewportHeight,
				maskAspect: selectedGroup.maskAspectRatio
			)
		)
		.clipShape(.rect(cornerRadius: 16, style: .continuous))
		.padding(.horizontal)
	}

	// MARK: - Controls

	private var controls: some View {
		HStack(spacing: 16) {
			Button {
				resetCurrentCrop()
			} label: {
				Label("Reset", systemImage: "arrow.uturn.backward")
			}
			.buttonStyle(.bordered)
			.sensoryFeedback(.impact(flexibility: .soft), trigger: resetFeedbackCount)

			Spacer()
		}
		.padding(.horizontal)
	}

	private var nameField: some View {
		VStack(alignment: .leading, spacing: 6) {
			Text("Name")
				.font(.footnote)
				.foregroundStyle(.secondary)
				.padding(.horizontal, 4)

			TextField("Photo Name", text: $displayName)
				.onChange(of: displayName) { _, newValue in
					let clamped = ImageSlotMetadata.clampedDisplayName(newValue)
					if clamped != newValue {
						displayName = clamped
					}
				}
				.textInputAutocapitalization(.words)
				.submitLabel(.done)
				.padding(.horizontal, 14)
				.padding(.vertical, 12)
				.background(
					.secondary.opacity(0.12),
					in: .rect(cornerRadius: 12, style: .continuous)
				)
		}
		.padding(.horizontal)
	}

	// MARK: - Actions

	private func saveAndDismiss() {
		guard editorContainerSize != .zero else {
			dismiss()
			return
		}
		saveCurrentCrop(
			for: selectedGroup,
			containerSize: editorContainerSize,
			maskAspect: selectedGroup.maskAspectRatio
		)
		ImageWidgetStorage.shared.updateSlot(
			id: slot.id,
			displayName: displayName,
			square: squareCrop,
			wide: wideCrop
		)
		onSave()
		dismiss()
	}

	private func nudgeCrop(by delta: CGSize, containerSize: CGSize, maskAspect: CGFloat) {
		offset = CGSize(
			width: lastOffset.width + delta.width, height: lastOffset.height + delta.height)
		applyClamping(containerSize: containerSize, maskAspect: maskAspect)
		lastOffset = offset
	}

	private func resetCurrentCrop() {
		resetFeedbackCount += 1
		let defaultCrop = CropRect.defaultCrop(
			imageSize: originalImage.size,
			maskAspect: selectedGroup.maskAspectRatio
		)
		switch selectedGroup {
		case .square:
			squareCrop = defaultCrop
		case .wide:
			wideCrop = defaultCrop
		}
		if editorContainerSize != .zero {
			withAnimation(cropAnimation) {
				setupState(
					for: selectedGroup,
					containerSize: editorContainerSize,
					maskAspect: selectedGroup.maskAspectRatio
				)
			}
		}
	}

	private func saveCurrentCrop(
		for group: WidgetCropFamilyGroup,
		containerSize: CGSize,
		maskAspect: CGFloat
	) {
		let crop = computeCropRect(
			containerSize: containerSize,
			imageSize: originalImage.size,
			maskAspect: maskAspect
		)
		switch group {
		case .square:
			squareCrop = crop
		case .wide:
			wideCrop = crop
		}
	}

	private func setupState(
		for group: WidgetCropFamilyGroup, containerSize: CGSize, maskAspect: CGFloat
	) {
		let crop = group == .square ? squareCrop : wideCrop
		let (newScale, newOffset) = computeScaleOffset(
			crop: crop,
			containerSize: containerSize,
			imageSize: originalImage.size,
			maskAspect: maskAspect
		)
		scale = newScale
		lastScale = newScale
		offset = newOffset
		lastOffset = newOffset
	}

	private func syncEditorState(to containerSize: CGSize, for group: WidgetCropFamilyGroup) {
		guard containerSize != .zero else { return }

		let previousSize = editorContainerSize
		if previousSize == .zero {
			editorContainerSize = containerSize
			setupState(for: group, containerSize: containerSize, maskAspect: group.maskAspectRatio)
			return
		}

		guard previousSize != containerSize else { return }

		saveCurrentCrop(for: group, containerSize: previousSize, maskAspect: group.maskAspectRatio)
		editorContainerSize = containerSize
		setupState(for: group, containerSize: containerSize, maskAspect: group.maskAspectRatio)
	}

	// MARK: - Geometry

	private func renderedImageSize(
		containerSize: CGSize, imageSize: CGSize, scale: CGFloat
	) -> CGSize {
		guard imageSize.width > 0, imageSize.height > 0, containerSize.width > 0,
			containerSize.height > 0
		else {
			return .zero
		}

		let baseScale = max(
			containerSize.width / imageSize.width, containerSize.height / imageSize.height)
		return CGSize(
			width: imageSize.width * baseScale * scale,
			height: imageSize.height * baseScale * scale
		)
	}

	private func computeScaleOffset(
		crop: CropRect,
		containerSize: CGSize,
		imageSize: CGSize,
		maskAspect: CGFloat
	) -> (scale: CGFloat, offset: CGSize) {
		guard imageSize.width > 0, imageSize.height > 0, containerSize.width > 0,
			containerSize.height > 0, crop.width > 0
		else {
			return (1.0, .zero)
		}

		let maskSize = cropMaskSize(containerSize: containerSize, maskAspect: maskAspect)
		let maskW = maskSize.width
		let baseScale = max(
			containerSize.width / imageSize.width, containerSize.height / imageSize.height)
		let scaleVal = maskW / (crop.width * imageSize.width * baseScale)
		let renderedW = imageSize.width * baseScale * scaleVal
		let renderedH = imageSize.height * baseScale * scaleVal

		let maskLeft = (containerSize.width - maskW) / 2
		let maskTop = (containerSize.height - maskSize.height) / 2

		let offsetX = maskLeft - containerSize.width / 2 - (crop.x - 0.5) * renderedW
		let offsetY = maskTop - containerSize.height / 2 - (crop.y - 0.5) * renderedH

		return (scaleVal, CGSize(width: offsetX, height: offsetY))
	}

	private func computeCropRect(
		containerSize: CGSize,
		imageSize: CGSize,
		maskAspect: CGFloat
	) -> CropRect {
		guard imageSize.width > 0, imageSize.height > 0, containerSize.width > 0,
			containerSize.height > 0, scale > 0
		else {
			return CropRect(x: 0, y: 0, width: 1, height: 1)
		}

		let maskSize = cropMaskSize(containerSize: containerSize, maskAspect: maskAspect)
		let maskW = maskSize.width
		let maskH = maskSize.height
		let baseScale = max(
			containerSize.width / imageSize.width, containerSize.height / imageSize.height)
		let renderedW = imageSize.width * baseScale * scale
		let renderedH = imageSize.height * baseScale * scale

		let maskLeft = (containerSize.width - maskW) / 2
		let maskTop = (containerSize.height - maskH) / 2

		let normX = (maskLeft - containerSize.width / 2 - offset.width) / renderedW + 0.5
		let normY = (maskTop - containerSize.height / 2 - offset.height) / renderedH + 0.5
		let normW = maskW / renderedW
		let normH = maskH / renderedH

		return CropRect(
			x: max(0, min(1 - normW, normX)),
			y: max(0, min(1 - normH, normY)),
			width: min(1, normW),
			height: min(1, normH)
		)
	}

	private func applyClamping(containerSize: CGSize, maskAspect: CGFloat) {
		guard originalImage.size.width > 0, originalImage.size.height > 0, containerSize.width > 0,
			containerSize.height > 0
		else {
			return
		}

		let maskSize = cropMaskSize(containerSize: containerSize, maskAspect: maskAspect)
		let maskW = maskSize.width
		let maskH = maskSize.height
		let baseScale = max(
			containerSize.width / originalImage.size.width,
			containerSize.height / originalImage.size.height)
		let minScaleW = maskW / (originalImage.size.width * baseScale)
		let minScaleH = maskH / (originalImage.size.height * baseScale)
		let minScale = max(minScaleW, minScaleH)
		scale = max(minScale, min(scale, 8.0))

		let renderedW = originalImage.size.width * baseScale * scale
		let renderedH = originalImage.size.height * baseScale * scale

		let maskLeft = (containerSize.width - maskW) / 2
		let maskTop = (containerSize.height - maskH) / 2

		var normX = (maskLeft - containerSize.width / 2 - offset.width) / renderedW + 0.5
		var normY = (maskTop - containerSize.height / 2 - offset.height) / renderedH + 0.5
		let normW = maskW / renderedW
		let normH = maskH / renderedH

		normX = max(0, min(1 - normW, normX))
		normY = max(0, min(1 - normH, normY))

		offset = CGSize(
			width: maskLeft - containerSize.width / 2 - (normX - 0.5) * renderedW,
			height: maskTop - containerSize.height / 2 - (normY - 0.5) * renderedH
		)
	}

	private func cropEditorHeight(
		containerWidth: CGFloat,
		viewportHeight: CGFloat,
		maskAspect: CGFloat
	) -> CGFloat {
		ImageCropEditorLayout.editorHeight(
			containerWidth: containerWidth,
			viewportHeight: viewportHeight,
			maskAspect: maskAspect
		)
	}

	private func cropMaskSize(containerSize: CGSize, maskAspect: CGFloat) -> CGSize {
		guard containerSize.width > 0, containerSize.height > 0, maskAspect > 0 else {
			return .zero
		}

		let widthLimit = containerSize.width * ImageCropEditorLayout.maskWidthRatio
		let heightLimit = containerSize.height * ImageCropEditorLayout.maskHeightRatio
		let width = min(widthLimit, heightLimit * maskAspect)

		return CGSize(width: width, height: width / maskAspect)
	}
}

private enum ImageCropEditorLayout {
	static let horizontalPadding: CGFloat = 16
	static let maskWidthRatio: CGFloat = 0.8
	static let maskHeightRatio: CGFloat = 0.86
	static let verticalMaskPadding: CGFloat = 48
	static let minimumHeight: CGFloat = 300
	static let maximumHeight: CGFloat = 560
	static let compactMinimumHeight: CGFloat = 220
	static let reservedControlsHeight: CGFloat = 140

	/// Sizes the canvas from the available width, then shrinks it so the mode picker
	/// and Reset button stay on screen in short windows such as an unfolded landscape sheet.
	static func editorHeight(
		containerWidth: CGFloat,
		viewportHeight: CGFloat,
		maskAspect: CGFloat
	) -> CGFloat {
		let safeWidth = max(0, containerWidth)
		let targetMaskWidth = safeWidth * maskWidthRatio
		let targetHeight = targetMaskWidth / maskAspect + verticalMaskPadding
		let widthDrivenHeight = min(maximumHeight, max(minimumHeight, targetHeight))

		guard viewportHeight > 0 else {
			return widthDrivenHeight
		}

		let viewportLimit = max(compactMinimumHeight, viewportHeight - reservedControlsHeight)
		return min(widthDrivenHeight, viewportLimit)
	}
}

// MARK: - Preview Helpers

#if DEBUG

	private func previewImage() -> UIImage {
		let size = CGSize(width: 800, height: 600)
		let format = UIGraphicsImageRendererFormat()
		format.scale = 1
		return UIGraphicsImageRenderer(size: size, format: format)
			.image { ctx in
				let colors = [UIColor.systemBlue.cgColor, UIColor.systemPurple.cgColor]
				if let gradient = CGGradient(
					colorsSpace: CGColorSpaceCreateDeviceRGB(),
					colors: colors as CFArray,
					locations: [0.0, 1.0]
				) {
					ctx.cgContext.drawLinearGradient(
						gradient,
						start: CGPoint(x: 0, y: 0),
						end: CGPoint(x: size.width, y: size.height),
						options: []
					)
				}
				for i in 0..<6 {
					let rect = CGRect(
						x: CGFloat(i) * 100 + 50,
						y: CGFloat(i) * 80 + 50,
						width: 120,
						height: 120
					)
					UIColor.white.withAlphaComponent(0.3).setFill()
					ctx.cgContext.fillEllipse(in: rect)
				}
			}
	}

	// MARK: - Canvas Preview

	#Preview("Image Crop Editor") {
		let image = previewImage()
		let slot = ImageSlotMetadata(
			id: "preview",
			displayName: "Beach Trip",
			fileName: "IMG_preview.jpg",
			createdAt: .now,
			cropSquare: nil,
			cropWide: nil
		)

		return ImageCropEditorView(
			slot: slot,
			image: image,
			onSave: {}
		)
	}
#endif
