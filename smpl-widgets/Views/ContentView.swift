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
	@Binding private var deepLinkTarget: String?
	@StateObject private var locationService = LocationService()
	@StateObject private var calendarService = CalendarService()
	@StateObject private var imageWidgetPhotoService = ImageWidgetPhotoService()
	@ObservedObject private var sharedSettings = SharedSettings.shared
	@State private var selectedImageSlotItem: PhotosPickerItem?
	@State private var imageSlots: [ImageSlotMetadata] = ImageWidgetStorage.shared.allSlots
	@State private var refreshCount = 0
	@State private var imageImportError: ImageImportError?
	@State private var navigationPath: [ContentRoute] = []

	private let logger = Logger(subsystem: "com.tnitish.smpl-widgets", category: "ContentView")
	static let weatherSectionID = "weatherSettings"
	static let eventsSectionID = "eventsSettings"
	private let imageWidgetSettingsSectionID = "imageWidgetSettings"
	private let premiumAccessSectionID = PremiumConfiguration.paywallSectionID
	private let privacyPolicyURL = URL(string: "https://smpl.tnitish.com/privacy-policy/")!
	private let supportURL = URL(string: "https://smpl.tnitish.com/support/")!

	init(deepLinkTarget: Binding<String?> = .constant(nil)) {
		_deepLinkTarget = deepLinkTarget
	}

	var body: some View {
		NavigationStack(path: $navigationPath) {
			ScrollViewReader { proxy in
				Form {
					Section {
						NavigationLink(value: ContentRoute.addWidgetGuide) {
							Label("Add a Widget", systemImage: "plus.square.on.square")
						}
					}

					if !purchaseManager.isPremiumUnlocked {
						PremiumUnlockSection()
							.id(premiumAccessSectionID)
					}

					appearanceSection
					weatherSection
						.id(Self.weatherSectionID)
					eventsSection
						.id(Self.eventsSectionID)

					ImageWidgetSettingsSection(
						isSaving: imageWidgetPhotoService.isSavingSlot,
						slots: imageSlots,
						selectedImageSlotItem: $selectedImageSlotItem,
						onDeleteSlot: deleteImageSlot,
						onCropSaved: refreshImageSlots
					)
					.id(imageWidgetSettingsSectionID)

					AppInformationSection(
						privacyPolicyURL: privacyPolicyURL,
						supportURL: supportURL
					)
				}
				.navigationTitle("smpl.widgets")
				.navigationDestination(for: ContentRoute.self) { route in
					switch route {
					case .addWidgetGuide:
						AddWidgetGuideView()
					}
				}
				.toolbar {
					ToolbarItem(placement: .topBarTrailing) {
						Button("Refresh Widgets", systemImage: "arrow.clockwise", action: reloadWidgets)
							.sensoryFeedback(.success, trigger: refreshCount)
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
				.onChange(of: purchaseManager.isPremiumUnlocked) {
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
		}
	}

	// MARK: - Appearance

	private var appearanceSection: some View {
		Section {
			Picker(selection: $sharedSettings.widgetColorScheme) {
				ForEach(WidgetColorScheme.allCases, id: \.self) { scheme in
					Text(scheme.displayName)
						.tag(scheme)
				}
			} label: {
				Label("Appearance", systemImage: "circle.lefthalf.filled")
			}
			.pickerStyle(.menu)
			.sensoryFeedback(.selection, trigger: sharedSettings.widgetColorScheme)

			#if DEBUG
				Toggle(isOn: $sharedSettings.isMockDataEnabled) {
					Label("Mock Data", systemImage: "hammer")
				}
			#endif
		} header: {
			Text("Widgets")
		} footer: {
			Text(sharedSettings.widgetColorScheme.description)
		}
	}

	// MARK: - Weather

	private var weatherSection: some View {
		PremiumGatedSection("Weather", footer: locationFooterText) {
			LabeledContent {
				Text(locationStatusText)
			} label: {
				Label {
					Text("Location")
				} icon: {
					Image(systemName: locationStatusIcon)
						.foregroundStyle(locationStatusColor)
						.accessibilityHidden(true)
				}
			}

			if !isLocationAuthorized {
				Button(isLocationDeniedOrRestricted ? "Open Settings" : "Allow Location Access") {
					if isLocationDeniedOrRestricted {
						openSettings()
					} else {
						locationService.requestPermission()
					}
				}
			}
		}
	}

	private var isLocationAuthorized: Bool {
		locationService.authorizationStatus == .authorizedWhenInUse
			|| locationService.authorizationStatus == .authorizedAlways
	}

	private var isLocationDeniedOrRestricted: Bool {
		locationService.authorizationStatus == .denied
			|| locationService.authorizationStatus == .restricted
	}

	private var locationStatusIcon: String {
		switch locationService.authorizationStatus {
		case .authorizedWhenInUse, .authorizedAlways:
			return "location.fill"
		case .denied, .restricted:
			return "location.slash.fill"
		default:
			return "location"
		}
	}

	private var locationStatusColor: Color {
		switch locationService.authorizationStatus {
		case .authorizedWhenInUse, .authorizedAlways:
			return .blue
		case .denied, .restricted:
			return .red
		default:
			return .secondary
		}
	}

	private var locationStatusText: String {
		switch locationService.authorizationStatus {
		case .authorizedWhenInUse, .authorizedAlways:
			return "On"
		case .denied:
			return "Off"
		case .restricted:
			return "Restricted"
		default:
			return "Not Set"
		}
	}

	private var locationFooterText: String {
		guard isLocationAuthorized else {
			return "The Weather widget uses your location to show the local forecast."
		}

		guard let cachedLocation = sharedSettings.lastKnownLocation else {
			return "The Weather widget will update once your location is available."
		}

		let updated = cachedLocation.timestamp.formatted(.relative(presentation: .named))
		return "The Weather widget last updated your location \(updated)."
	}

	// MARK: - Events

	private var eventsSection: some View {
		PremiumGatedSection("Events", footer: calendarFooterText) {
			LabeledContent {
				Text(calendarStatusText)
			} label: {
				Label {
					Text("Calendars")
				} icon: {
					Image(systemName: calendarService.authorizationStatus.iconName)
						.foregroundStyle(calendarService.authorizationStatus.iconColor)
						.accessibilityHidden(true)
				}
			}

			if calendarService.isAuthorized {
				ForEach(calendarService.calendars) { calendar in
					calendarToggle(calendar)
				}

				if sharedSettings.defaultEventCalendarIDs != nil {
					Button("Use All Calendars") {
						useAllEventCalendarsByDefault()
					}
				}
			} else {
				Button(calendarService.isDenied ? "Open Settings" : "Allow Calendar Access") {
					if calendarService.isDenied {
						openSettings()
					} else {
						calendarService.requestPermission()
					}
				}
			}
		}
	}

	private var calendarStatusText: String {
		switch calendarService.authorizationStatus {
		case .fullAccess:
			return "On"
		case .denied:
			return "Off"
		case .restricted:
			return "Restricted"
		case .writeOnly:
			return "Add Only"
		default:
			return "Not Set"
		}
	}

	private var calendarFooterText: String {
		guard calendarService.isAuthorized else {
			return "The Events widget shows upcoming events. Calendar data stays on this device."
		}

		if calendarService.calendars.isEmpty {
			return "No calendars found on this device."
		}

		return "Events widgets show events from the selected calendars unless a widget picks its own."
	}

	private func calendarToggle(_ calendar: CalendarSelectionOption) -> some View {
		Toggle(
			isOn: Binding(
				get: { selectedDefaultEventCalendarIDs.contains(calendar.id) },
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
					.accessibilityHidden(true)

				VStack(alignment: .leading, spacing: 2) {
					Text(calendar.title)

					if let sourceDisplayName = calendar.sourceDisplayName {
						Text(sourceDisplayName)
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

		let scrollTarget =
			purchaseManager.isPremiumUnlocked || target == premiumAccessSectionID
			? target : premiumAccessSectionID
		let needsPop = !navigationPath.isEmpty
		navigationPath.removeAll()

		Task { @MainActor in
			try? await Task.sleep(for: .milliseconds(needsPop ? 450 : 100))
			withAnimation(reduceMotion ? nil : .smooth) {
				proxy.scrollTo(scrollTarget, anchor: .top)
			}

			if deepLinkTarget == target {
				deepLinkTarget = nil
			}
		}
	}
}

private enum ContentRoute: Hashable {
	case addWidgetGuide
}

private enum ImageImportError {
	case unreadable
	case saveFailed

	var message: String {
		switch self {
		case .unreadable:
			return "This photo couldn't be read. Try a different one."
		case .saveFailed:
			return "The photo couldn't be saved. Check that your iPhone has free storage, then try again."
		}
	}
}

// MARK: - About

private struct AppInformationSection: View {
	let privacyPolicyURL: URL
	let supportURL: URL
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
					Image(systemName: "questionmark.circle")
						.foregroundStyle(.blue)
				}
			}

			ExternalLinkRow(destination: privacyPolicyURL) {
				Label {
					Text("Privacy Policy")
				} icon: {
					Image(systemName: "hand.raised")
						.foregroundStyle(.blue)
				}
			}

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
		} header: {
			Text("About")
		} footer: {
			Text(versionText)
				.frame(maxWidth: .infinity)
				.padding(.top, 16)
		}
		.task {
			weatherAttribution = try? await WeatherService.shared.attribution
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
