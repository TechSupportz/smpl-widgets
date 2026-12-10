//
//  ContentView.swift
//  smpl-widgets
//
//  Created by Nitish on 11/11/25.
//

import CoreLocation
import EventKit
import PhotosUI
import SwiftUI
import UIKit
import WeatherKit
import WidgetKit
import os

struct ContentView: View {
	@Environment(PurchaseManager.self) private var purchaseManager
	@Environment(\.openURL) private var openURL
	@Environment(\.scenePhase) private var scenePhase
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@Environment(\.horizontalSizeClass) private var horizontalSizeClass
	@Binding private var deepLinkTarget: String?
	@StateObject private var locationService = LocationService()
	@StateObject private var calendarService = CalendarService()
	@StateObject private var imageWidgetPhotoService = ImageWidgetPhotoService()
	@ObservedObject private var sharedSettings = SharedSettings.shared
	@State private var selectedImageSlotItem: PhotosPickerItem?
	@State private var cropEditingPayload: ImageCropEditingPayload?
	@State private var imageSlots: [ImageSlotMetadata] = ImageWidgetStorage.shared.allSlots
	@State private var refreshCount = 0
	@State private var imageImportError: ImageImportError?
	@State private var isHeaderHidden = false
	@State private var path: [WidgetSettingsPage] = []
	@State private var isHingeUnfolded = false
	@State private var windowWidth: CGFloat = 0

	private let logger = Logger(subsystem: "com.tnitish.smpl-widgets", category: "ContentView")
	static let weatherSectionID = "weatherSettings"
	static let eventsSectionID = "eventsSettings"
	static let imageWidgetSettingsSectionID = "imageWidgetSettings"
	private let premiumAccessSectionID = PremiumConfiguration.paywallSectionID
	private let privacyPolicyURL = URL(string: "https://smpl.tnitish.com/privacy-policy/")!
	private let supportURL = URL(string: "https://smpl.tnitish.com/support/")!
	private let creatorURL = URL(string: "https://tnitish.com")!

	init(deepLinkTarget: Binding<String?> = .constant(nil)) {
		_deepLinkTarget = deepLinkTarget
	}

	var body: some View {
		Group {
			if spansUnfoldedHinge {
				unfoldedLayout
			} else {
				stackLayout
			}
		}
		.onGeometryChange(for: CGFloat.self) { proxy in
			proxy.size.width + proxy.safeAreaInsets.leading + proxy.safeAreaInsets.trailing
		} action: { _, width in
			windowWidth = width
		}
		.modifier(HingeUnfoldObserver(isUnfolded: $isHingeUnfolded))
		#if DEBUG
			.modifier(DebugLayoutDirectionModifier())
		#endif
		.sheet(item: $cropEditingPayload) { payload in
			ImageCropEditorView(
				slot: payload.slot,
				image: payload.image,
				onSave: {
					refreshImageSlots()
					WidgetCenter.shared.reloadTimelines(ofKind: "ImageWidget")
				}
			)
		}
		.onChange(of: selectedImageSlotItem) { _, newValue in
			guard let newValue else { return }
			Task { await saveSelectedImageSlot(from: newValue) }
		}
		.alert(
			"Couldn't Add Photo",
			isPresented: Binding(
				get: { imageImportError != nil },
				set: { isPresented in
					if !isPresented {
						imageImportError = nil
					}
				}
			),
			presenting: imageImportError
		) { _ in
			Button("OK", role: .cancel) {}
		} message: { error in
			Text(error.message)
		}
	}

	// MARK: - Layout

	private var spansUnfoldedHinge: Bool {
		horizontalSizeClass == .regular && isHingeUnfolded && windowWidth > 0
	}

	private var foldColumnWidth: CGFloat {
		windowWidth / 2
	}

	private var stackLayout: some View {
		NavigationStack(path: $path) {
			settingsRoot(showsPaywall: true)
				.navigationDestination(for: WidgetSettingsPage.self) { page in
					destination(for: page)
				}
		}
	}

	private var unfoldedLayout: some View {
		HStack(spacing: 0) {
			NavigationStack {
				settingsRoot(showsPaywall: false)
			}
			.frame(width: foldColumnWidth)

			Divider()
				.ignoresSafeArea()

			NavigationStack {
				unfoldedDetailRoot
			}
			.id(path.last)
		}
	}

	@ViewBuilder
	private var unfoldedDetailRoot: some View {
		if purchaseManager.isPremiumUnlocked, let page = path.last {
			destination(for: page)
		} else if purchaseManager.isPremiumUnlocked {
			ContentUnavailableView {
				Label("Widget Settings", systemImage: "square.grid.2x2")
			} description: {
				Text("Choose a widget to set it up.")
			}
		} else {
			Form {
				PremiumUnlockSection()
					.id(premiumAccessSectionID)
			}
			.navigationBarTitleDisplayMode(.inline)
		}
	}

	private func settingsRoot(showsPaywall: Bool) -> some View {
		ScrollViewReader { proxy in
			Form {
				Section {
				} header: {
					AppHeader()
						.frame(maxWidth: .infinity, alignment: .leading)
						.foregroundStyle(.primary)
						.textCase(nil)
				}
				.listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
				.listSectionSpacing(20)

				if showsPaywall, !purchaseManager.isPremiumUnlocked {
					PremiumUnlockSection()
						.id(premiumAccessSectionID)
				}

				generalSection
				widgetsSection(selectsInPlace: !showsPaywall)

				AppInformationSection(
					privacyPolicyURL: privacyPolicyURL,
					supportURL: supportURL,
					creatorURL: creatorURL
				)
			}
			.modifier(ReadableFormWidth())
			.contentMargins(.top, 0, for: .scrollContent)
			.navigationBarTitleDisplayMode(.inline)
			.onScrollGeometryChange(for: Bool.self) { geometry in
				geometry.contentOffset.y + geometry.contentInsets.top > 44
			} action: { _, isHidden in
				isHeaderHidden = isHidden
			}
			.toolbar {
				ToolbarItem(placement: .principal) {
					Text("smpl.widgets")
						.font(.headline)
						.opacity(isHeaderHidden ? 1 : 0)
						.animation(
							reduceMotion ? nil : .smooth(duration: 0.2),
							value: isHeaderHidden
						)
						.accessibilityHidden(!isHeaderHidden)
				}
			}
			.refreshable {
				await purchaseManager.refresh()
				reloadWidgets()
			}
			.animation(reduceMotion ? nil : .smooth, value: purchaseManager.isPremiumUnlocked)
			.animation(reduceMotion ? nil : .smooth, value: imageSlots)
			.onAppear {
				refreshPermissionState()
				scrollToDeepLinkTarget(using: proxy)
			}
			.onChange(of: scenePhase) { _, newPhase in
				if newPhase == .active {
					refreshPermissionState()
				}
			}
			.onChange(of: deepLinkTarget) {
				scrollToDeepLinkTarget(using: proxy)
			}
			.onChange(of: purchaseManager.isPremiumUnlocked) { _, isUnlocked in
				if !isUnlocked {
					path = []
				}
				scrollToDeepLinkTarget(using: proxy)
			}
			.onChange(of: sharedSettings.widgetColorScheme) {
				WidgetCenter.shared.reloadAllTimelines()
			}
			#if DEBUG
				.onChange(of: sharedSettings.isMockDataEnabled) {
					WidgetCenter.shared.reloadAllTimelines()
				}
			#endif
		}
	}

	// MARK: - General

	private var generalSection: some View {
		Section {
			Picker(selection: $sharedSettings.widgetColorScheme) {
				ForEach(WidgetColorScheme.allCases, id: \.self) { scheme in
					Text(scheme.displayName)
						.tag(scheme)
				}
			} label: {
				Label {
					Text("Appearance")
				} icon: {
					RowIconBadge(systemImage: "circle.lefthalf.filled", color: .gray)
				}
			}
			.pickerStyle(.menu)
			.tint(.secondary)
			.sensoryFeedback(.selection, trigger: sharedSettings.widgetColorScheme)

			Button(action: reloadWidgets) {
				HStack(alignment: .center, spacing: 10) {
					Image(systemName: "arrow.clockwise")
					Text("Reload Widgets")
				}
			}
			.sensoryFeedback(.success, trigger: refreshCount)

			#if DEBUG
				Toggle(isOn: $sharedSettings.isMockDataEnabled) {
					Label {
						Text("Mock Data")
					} icon: {
						RowIconBadge(systemImage: "hammer.fill", color: .orange)
					}
				}
			#endif
		} header: {
			Text("General")
		}
	}

	// MARK: - Widgets

	private func widgetsSection(selectsInPlace: Bool) -> some View {
		Section {
			ForEach(WidgetSettingsPage.allCases) { page in
				widgetRow(page, selectsInPlace: selectsInPlace)
			}
		} header: {
			Text("Widgets")
		} footer: {
			Text(
				purchaseManager.isPremiumUnlocked
					? "Other widgets are set up from the widget itself. Touch and hold it, then tap Edit Widget."
					: "Included when you unlock all widgets."
			)
		}
	}

	@ViewBuilder
	private func widgetRow(_ page: WidgetSettingsPage, selectsInPlace: Bool) -> some View {
		if purchaseManager.isPremiumUnlocked, selectsInPlace {
			let isSelected = path.last == page
			Button {
				path = [page]
			} label: {
				HStack {
					widgetRowLabel(page)

					Spacer(minLength: 8)

					Image(systemName: "chevron.right")
						.font(.footnote.weight(.semibold))
						.foregroundStyle(.tertiary)
						.accessibilityHidden(true)
				}
			}
			.tint(.primary)
			.listRowBackground(isSelected ? Color.accentColor.opacity(0.18) : nil)
			.accessibilityAddTraits(isSelected ? .isSelected : [])
		} else if purchaseManager.isPremiumUnlocked {
			NavigationLink(value: page) {
				widgetRowLabel(page)
			}
		} else {
			LabeledContent {
				Image(systemName: "lock.fill")
					.font(.footnote)
					.foregroundStyle(.tertiary)
			} label: {
				Label {
					Text(page.title)
				} icon: {
					RowIconBadge(systemImage: page.systemImage, color: page.iconColor)
				}
				.opacity(0.45)
			}
			.disabled(true)
			.accessibilityElement(children: .combine)
			.accessibilityValue("Locked")
		}
	}

	@ViewBuilder
	private func widgetRowLabel(_ page: WidgetSettingsPage) -> some View {
		if let status = trailingStatus(for: page) {
			LabeledContent {
				Text(status)
			} label: {
				Label {
					Text(page.title)
				} icon: {
					RowIconBadge(systemImage: page.systemImage, color: page.iconColor)
				}
			}
		} else {
			Label {
				Text(page.title)
			} icon: {
				RowIconBadge(systemImage: page.systemImage, color: page.iconColor)
			}
		}
	}

	private func trailingStatus(for page: WidgetSettingsPage) -> String? {
		switch page {
		case .weather:
			return isLocationAuthorized ? nil : "Off"
		case .events:
			return calendarService.isAuthorized ? nil : "Off"
		case .image:
			return nil
		}
	}

	@ViewBuilder
	private func destination(for page: WidgetSettingsPage) -> some View {
		switch page {
		case .weather:
			weatherPage
		case .events:
			eventsPage
		case .image:
			imagePage
		}
	}

	// MARK: - Weather

	private var weatherPage: some View {
		WidgetPageForm(page: .weather) {
			Section {
				PermissionRow(
					title: "Location",
					systemImage: "location",
					isOn: isLocationAuthorized,
					value: locationStatusText,
					action: locationAction
				)
			} header: {
				Text("Permissions")
			} footer: {
				Text("Your location is only used to get the weather.")
			}

			WeatherAttributionSection()
		}
	}

	private var locationAction: (() -> Void)? {
		if isLocationAuthorized {
			return nil
		}

		if isLocationDeniedOrRestricted {
			return openSettings
		}

		return { locationService.requestPermission() }
	}

	private var isLocationAuthorized: Bool {
		locationService.authorizationStatus == .authorizedWhenInUse
			|| locationService.authorizationStatus == .authorizedAlways
	}

	private var isLocationDeniedOrRestricted: Bool {
		locationService.authorizationStatus == .denied
			|| locationService.authorizationStatus == .restricted
	}

	private var locationStatusText: String {
		switch locationService.authorizationStatus {
		case .authorizedWhenInUse, .authorizedAlways:
			return "On"
		case .denied, .restricted:
			return "Open Settings"
		default:
			return "Allow"
		}
	}

	// MARK: - Events

	private var eventsPage: some View {
		WidgetPageForm(page: .events) {
			Section {
				PermissionRow(
					title: "Calendars",
					systemImage: "calendar",
					isOn: calendarService.isAuthorized,
					value: calendarStatusText,
					action: calendarAction
				)
			} header: {
				Text("Permissions")
			} footer: {
				if !calendarService.isAuthorized {
					Text("Calendar access is only used to show your events in the widget.")
				}
			}

			if calendarService.isAuthorized {
				Section {
					if calendarService.calendars.isEmpty {
						Text("No calendars found")
							.foregroundStyle(.secondary)
					}

					let selectedIDs = selectedDefaultEventCalendarIDs
					let collidingTitles = CalendarListLabeling.collidingTitles(
						in: calendarService.calendars.map(\.title)
					)
					ForEach(calendarService.calendars) { calendar in
						calendarToggle(
							calendar,
							isSelected: selectedIDs.contains(calendar.id),
							collidingTitles: collidingTitles
						)
					}

					if sharedSettings.defaultEventCalendarIDs != nil {
						Button("Use All Calendars") {
							useAllEventCalendarsByDefault()
						}
					}
				} header: {
					Text("Show in Events Widget")
				} footer: {
					if !calendarService.calendars.isEmpty {
						Text("When all calendars are on, new calendars are included automatically.")
					}
				}
			}
		}
	}

	private var calendarAction: (() -> Void)? {
		if calendarService.isAuthorized {
			return nil
		}

		if calendarService.isDenied {
			return openSettings
		}

		return { calendarService.requestPermission() }
	}

	private var calendarStatusText: String {
		switch calendarService.authorizationStatus {
		case .fullAccess:
			return "On"
		case .denied, .restricted:
			return "Open Settings"
		default:
			return "Allow"
		}
	}

	private func calendarToggle(
		_ calendar: CalendarSelectionOption,
		isSelected: Bool,
		collidingTitles: Set<String>
	) -> some View {
		Toggle(
			isOn: Binding(
				get: { isSelected },
				set: { isSelected in
					var updatedSelection = selectedDefaultEventCalendarIDs
					if isSelected {
						updatedSelection.insert(calendar.id)
					} else {
						updatedSelection.remove(calendar.id)
					}
					updateDefaultEventCalendars(updatedSelection)
				}
			)
		) {
			HStack(spacing: 12) {
				Circle()
					.fill(calendar.color)
					.frame(width: 12, height: 12)
					.overlay(
						Circle().strokeBorder(Color.secondary.opacity(0.4), lineWidth: 1)
					)
					.accessibilityHidden(true)

				VStack(alignment: .leading, spacing: 2) {
					Text(calendar.displayTitle)

					if let sourceCaption = CalendarListLabeling.sourceCaption(
						title: calendar.title,
						sourceTitle: calendar.sourceTitle,
						collidingTitles: collidingTitles
					) {
						Text(sourceCaption)
							.font(.caption)
							.foregroundStyle(.secondary)
					}
				}
			}
		}
	}

	private var selectedDefaultEventCalendarIDs: Set<String> {
		let availableIDs = Set(calendarService.calendars.map(\.id))
		if let defaultEventCalendarIDs = sharedSettings.defaultEventCalendarIDs {
			return Set(defaultEventCalendarIDs).intersection(availableIDs)
		}

		return availableIDs
	}

	private func updateDefaultEventCalendars(_ selectedIDs: Set<String>) {
		sharedSettings.defaultEventCalendarIDs = calendarService.calendars
			.map(\.id)
			.filter { selectedIDs.contains($0) }
		WidgetCenter.shared.reloadTimelines(ofKind: "EventWidget")
	}

	private func useAllEventCalendarsByDefault() {
		sharedSettings.defaultEventCalendarIDs = nil
		WidgetCenter.shared.reloadTimelines(ofKind: "EventWidget")
	}

	// MARK: - Image

	private var imagePage: some View {
		WidgetPageForm(page: .image) {
			ImageWidgetSettingsSection(
				isSaving: imageWidgetPhotoService.isSavingSlot,
				slots: imageSlots,
				selectedImageSlotItem: $selectedImageSlotItem,
				editingPayload: $cropEditingPayload,
				onDeleteSlot: deleteImageSlot
			)
		}
		.animation(reduceMotion ? nil : .smooth, value: imageSlots)
	}

	private func saveSelectedImageSlot(from item: PhotosPickerItem) async {
		defer {
			selectedImageSlotItem = nil
		}

		do {
			_ = try await imageWidgetPhotoService.createSlot(from: item, quality: 0.85)
			refreshImageSlots()
			WidgetCenter.shared.reloadTimelines(ofKind: "ImageWidget")
		} catch ImageWidgetPhotoService.SlotCreationError.saveFailed {
			logger.error("Failed to save selected image slot")
			imageImportError = .saveFailed
		} catch {
			logger.error("Failed to read selected image slot: \(error.localizedDescription)")
			imageImportError = .unreadable
		}
	}

	private func deleteImageSlot(_ slot: ImageSlotMetadata) {
		ImageWidgetStorage.shared.deleteSlot(id: slot.id)
		refreshImageSlots()
		WidgetCenter.shared.reloadTimelines(ofKind: "ImageWidget")
	}

	private func refreshImageSlots() {
		imageSlots = ImageWidgetStorage.shared.allSlots
	}

	// MARK: - Helpers

	private func reloadWidgets() {
		WidgetCenter.shared.reloadAllTimelines()
		ControlCenter.shared.reloadAllControls()
		refreshCount += 1
	}

	private func refreshPermissionState() {
		locationService.refreshAuthorizationStatus()
		calendarService.refreshStatus()
		refreshImageSlots()
	}

	private func openSettings() {
		if let url = URL(string: UIApplication.openSettingsURLString) {
			openURL(url)
		}
	}

	private func scrollToDeepLinkTarget(using proxy: ScrollViewProxy) {
		guard let target = deepLinkTarget else {
			return
		}

		if let page = WidgetSettingsPage(sectionID: target) {
			guard purchaseManager.isPremiumUnlocked else {
				scrollToSection(premiumAccessSectionID, using: proxy, clearTarget: false)
				return
			}

			path = [page]
			deepLinkTarget = nil
			return
		}

		if target == premiumAccessSectionID, purchaseManager.isPremiumUnlocked {
			deepLinkTarget = nil
			return
		}

		scrollToSection(target, using: proxy, clearTarget: true)
	}

	private func scrollToSection(
		_ sectionID: String,
		using proxy: ScrollViewProxy,
		clearTarget: Bool
	) {
		let originalTarget = deepLinkTarget
		path = []
		Task { @MainActor in
			try? await Task.sleep(for: .milliseconds(100))
			withAnimation(reduceMotion ? nil : .smooth) {
				proxy.scrollTo(sectionID, anchor: .top)
			}

			if clearTarget, deepLinkTarget == originalTarget {
				deepLinkTarget = nil
			}
		}
	}
}

private struct AppHeader: View {
	@ScaledMetric(relativeTo: .largeTitle) private var glyphSize = 25

	var body: some View {
		HStack(alignment: .center, spacing: 8) {
			Image("IconGlyph")
				.resizable()
				.scaledToFit()
				.frame(width: glyphSize, height: glyphSize)
				.accessibilityHidden(true)

			Text("smpl.widgets")
				.font(.largeTitle.weight(.black).italic())
				.lineLimit(1)
				.minimumScaleFactor(0.5)
		}
		.accessibilityElement(children: .combine)
		.accessibilityAddTraits(.isHeader)
	}
}

// MARK: - Widget Pages

private enum WidgetSettingsPage: String, CaseIterable, Identifiable, Hashable {
	case weather
	case events
	case image

	var id: Self { self }

	init?(sectionID: String) {
		switch sectionID {
		case ContentView.weatherSectionID:
			self = .weather
		case ContentView.eventsSectionID:
			self = .events
		case ContentView.imageWidgetSettingsSectionID:
			self = .image
		default:
			return nil
		}
	}

	var title: LocalizedStringKey {
		switch self {
		case .weather:
			"Weather"
		case .events:
			"Events"
		case .image:
			"Image"
		}
	}

	var summary: LocalizedStringKey {
		switch self {
		case .weather:
			"Shows the current weather and temperature where you are."
		case .events:
			"Shows today's events and what's coming up, from the calendars you choose."
		case .image:
			"Shows one of the photos you've saved here on your Home Screen."
		}
	}

	var systemImage: String {
		switch self {
		case .weather:
			"cloud.sun.fill"
		case .events:
			"calendar.day.timeline.left"
		case .image:
			"photo.fill"
		}
	}

	var iconColor: Color {
		switch self {
		case .weather:
			.cyan
		case .events:
			.red
		case .image:
			.purple
		}
	}
}

private struct ReadableFormWidth: ViewModifier {
	@Environment(\.horizontalSizeClass) private var horizontalSizeClass
	@State private var container = ReadableFormContainer()

	private let maxReadableWidth: CGFloat = 640

	private var centeredMargin: CGFloat? {
		guard horizontalSizeClass == .regular, container.fullWidth > maxReadableWidth else {
			return nil
		}

		return (container.fullWidth - maxReadableWidth) / 2
	}

	func body(content: Content) -> some View {
		content
			.onGeometryChange(for: ReadableFormContainer.self) { proxy in
				ReadableFormContainer(
					fullWidth: proxy.size.width + proxy.safeAreaInsets.leading
						+ proxy.safeAreaInsets.trailing,
					leadingInset: proxy.safeAreaInsets.leading,
					trailingInset: proxy.safeAreaInsets.trailing
				)
			} action: { _, newContainer in
				container = newContainer
			}
			.contentMargins(
				.leading,
				centeredMargin.map { max($0, container.leadingInset) },
				for: .scrollContent
			)
			.contentMargins(
				.trailing,
				centeredMargin.map { max($0, container.trailingInset) },
				for: .scrollContent
			)
	}
}

private nonisolated struct ReadableFormContainer: Equatable, Sendable {
	var fullWidth: CGFloat = 0
	var leadingInset: CGFloat = 0
	var trailingInset: CGFloat = 0
}

private struct HingeUnfoldObserver: ViewModifier {
	@Binding var isUnfolded: Bool

	func body(content: Content) -> some View {
		if #available(iOS 27.1, *) {
			content.onHingeChange { _, context in
				isUnfolded = context.hinge.map { $0.status != .closed } ?? false
			}
		} else {
			content
		}
	}
}

private struct WidgetPageForm<Content: View>: View {
	let page: WidgetSettingsPage
	@ViewBuilder var content: Content

	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@State private var isHeroHidden = false

	var body: some View {
		Form {
			Section {
				WidgetPageHero(page: page)
			}

			content
		}
		.modifier(ReadableFormWidth())
		.navigationTitle(page.title)
		.navigationBarTitleDisplayMode(.inline)
		.onScrollGeometryChange(for: Bool.self) { geometry in
			geometry.contentOffset.y + geometry.contentInsets.top > 90
		} action: { _, isHidden in
			isHeroHidden = isHidden
		}
		.toolbar {
			ToolbarItem(placement: .principal) {
				Text(page.title)
					.font(.headline)
					.opacity(isHeroHidden ? 1 : 0)
					.animation(reduceMotion ? nil : .smooth(duration: 0.2), value: isHeroHidden)
					.accessibilityHidden(!isHeroHidden)
			}
		}
	}
}

private struct SettingsIconBadge: View {
	let systemImage: String
	let color: Color
	let size: CGFloat

	var body: some View {
		Image(systemName: systemImage)
			.font(.system(size: size * 0.46, weight: .medium))
			.foregroundStyle(.white)
			.frame(width: size, height: size)
			.background(
				color.gradient,
				in: .rect(cornerRadius: size * 0.225, style: .continuous)
			)
			.accessibilityHidden(true)
	}
}

private struct RowIconBadge: View {
	let systemImage: String
	let color: Color

	@ScaledMetric(relativeTo: .body) private var size = 29

	var body: some View {
		SettingsIconBadge(systemImage: systemImage, color: color, size: size)
	}
}

private struct WidgetPageHero: View {
	let page: WidgetSettingsPage

	@ScaledMetric(relativeTo: .title2) private var tileSize = 56

	var body: some View {
		VStack(alignment: .leading, spacing: 0) {
			SettingsIconBadge(
				systemImage: page.systemImage,
				color: page.iconColor,
				size: tileSize
			)

			Text(page.title)
				.font(.title2.bold())
				.padding(.top, 14)

			Text(page.summary)
				.foregroundStyle(.secondary)
				.fixedSize(horizontal: false, vertical: true)
				.padding(.top, 4)
		}
		.frame(maxWidth: .infinity, alignment: .leading)
		.padding(.vertical, 8)
		.accessibilityElement(children: .combine)
		.accessibilityAddTraits(.isHeader)
	}
}

// MARK: - Permissions

private struct PermissionRow: View {
	let title: LocalizedStringKey
	let systemImage: String
	let isOn: Bool
	let value: String
	let action: (() -> Void)?

	var body: some View {
		if let action {
			Button(action: action) {
				row(valueStyle: Color.accentColor)
			}
			.tint(.primary)
		} else {
			row(valueStyle: .secondary)
		}
	}

	private func row(valueStyle: some ShapeStyle) -> some View {
		LabeledContent {
			Text(value)
				.foregroundStyle(valueStyle)
		} label: {
			Label {
				Text(title)
			} icon: {
				Image(systemName: systemImage)
					.foregroundStyle(isOn ? AnyShapeStyle(.blue) : AnyShapeStyle(.secondary))
					.accessibilityHidden(true)
			}
		}
	}
}

private enum ImageImportError {
	case unreadable
	case saveFailed

	var message: String {
		switch self {
		case .unreadable:
			return "This photo couldn't be read. Try a different one."
		case .saveFailed:
			return "The photo couldn't be saved. Free up some storage and try again."
		}
	}
}

// MARK: - About

private struct WeatherAttributionSection: View {
	@Environment(\.colorScheme) private var colorScheme
	@State private var weatherAttribution: WeatherAttribution?

	private static let weatherLegalFallbackURL = URL(
		string: "https://weatherkit.apple.com/legal-attribution.html"
	)!

	private var weatherMarkURL: URL? {
		guard let weatherAttribution else { return nil }
		return colorScheme == .dark
			? weatherAttribution.combinedMarkDarkURL
			: weatherAttribution.combinedMarkLightURL
	}

	var body: some View {
		Section {
			if let weatherAttribution {
				ExternalLinkRow(destination: weatherAttribution.legalPageURL) {
					HStack {
						AsyncImage(url: weatherMarkURL) { image in
							image
								.resizable()
								.scaledToFit()
						} placeholder: {
							Text(weatherAttribution.serviceName).foregroundStyle(.primary)
						}
						.frame(height: 14)
						.accessibilityLabel(weatherAttribution.serviceName)

						Spacer()

						Text("Data Sources")
							.foregroundStyle(.secondary)
					}
				}
			} else {
				ExternalLinkRow(destination: Self.weatherLegalFallbackURL) {
					HStack {
						Text("Apple Weather")
							.foregroundStyle(.primary)

						Spacer()

						Text("Data Sources")
							.foregroundStyle(.secondary)
					}
				}
			}
		}
		.task {
			weatherAttribution = try? await WeatherService.shared.attribution
		}
	}
}

private struct AppInformationSection: View {
	let privacyPolicyURL: URL
	let supportURL: URL
	let creatorURL: URL
	@ScaledMetric(relativeTo: .body) private var badgeSize = 29

	private var versionText: String {
		let info = Bundle.main.infoDictionary
		let version = info?["CFBundleShortVersionString"] as? String ?? "–"
		let build = info?["CFBundleVersion"] as? String ?? "–"
		return "Version \(version) (\(build))"
	}

	var body: some View {
		Section {
			ExternalLinkRow(destination: supportURL) {
				Label {
					Text("Support")
				} icon: {
					RowIconBadge(systemImage: "questionmark.circle.fill", color: .gray)
				}
			}

			ExternalLinkRow(destination: privacyPolicyURL) {
				Label {
					Text("Privacy Policy")
				} icon: {
					RowIconBadge(systemImage: "hand.raised.fill", color: .gray)
				}
			}

			ExternalLinkRow(destination: creatorURL) {
				Label {
					Text("built by nitish.")
				} icon: {
					Image("NitishMark")
						.resizable()
						.scaledToFit()
						.frame(width: badgeSize * 0.72, height: badgeSize * 0.72)
						.frame(width: badgeSize, height: badgeSize)
						.accessibilityHidden(true)
				}
			}
		} footer: {
			Text(versionText)
				.frame(maxWidth: .infinity)
				.padding(.top, 16)
		}
	}
}

private struct ExternalLinkRow<Content: View>: View {
	let destination: URL
	@ViewBuilder let content: Content

	var body: some View {
		Link(destination: destination) {
			HStack {
				content

				Spacer(minLength: 8)

				Image(systemName: "arrow.up.right")
					.font(.footnote.weight(.semibold))
					.foregroundStyle(.tertiary)
					.accessibilityHidden(true)
			}
		}
		.tint(.primary)
		.accessibilityHint("Opens in Safari")
	}
}

#if DEBUG
	#Preview("Locked") {
		ContentView(deepLinkTarget: .constant(nil))
			.environment(PurchaseManager.previewLocked)
	}

	#Preview("Unlocked") {
		ContentView(deepLinkTarget: .constant(nil))
			.environment(PurchaseManager.previewUnlocked)
	}
#endif
