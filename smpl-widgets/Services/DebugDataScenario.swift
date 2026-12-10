//
//  DebugDataScenario.swift
//  smpl-widgets
//
//  Created by Nitish on 12/10/26.
//

#if DEBUG
	import EventKit
	import SwiftUI
	import UIKit

	/// Debug-only fixtures injected at the service and storage boundaries.
	///
	/// Launch arguments (read once at launch, so a relaunch reproduces the same state):
	/// - `-SMPLDataScenario demo|worst|empty|one|huge`
	/// - `-SMPLPremium locked|unlocked` (optional, forces the paywall state)
	/// - `-SMPLLayoutDirection rtl` (optional, forces right-to-left layout)
	enum DebugDataScenario: String {
		case demo
		case worst
		case empty
		case one
		case huge

		static let current: DebugDataScenario? = {
			value(for: "-SMPLDataScenario").flatMap(DebugDataScenario.init(rawValue:))
		}()

		static let premiumOverride: Bool? = {
			switch value(for: "-SMPLPremium") {
			case "locked": false
			case "unlocked": true
			default: nil
			}
		}()

		static let layoutDirectionOverride: LayoutDirection? = {
			value(for: "-SMPLLayoutDirection") == "rtl" ? .rightToLeft : nil
		}()

		private static func value(for flag: String) -> String? {
			let arguments = ProcessInfo.processInfo.arguments
			guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1)
			else {
				return nil
			}

			return arguments[index + 1]
		}

		// MARK: - Calendars

		var calendars: [CalendarSelectionOption] {
			switch self {
			case .demo:
				return [
					Self.calendar("home", "Home", "iCloud", .orange),
					Self.calendar("work", "Work", "Google", .blue),
					Self.calendar("birthdays", "Birthdays", "iCloud", .pink),
				]
			case .worst:
				return Self.worstCalendars
			case .empty:
				return []
			case .one:
				return [Self.calendar("home", "Home", "iCloud", .orange)]
			case .huge:
				return (1...120)
					.map { index in
						Self.calendar(
							"huge-\(index)",
							"Subscribed Calendar \(index)",
							index.isMultiple(of: 3) ? "Subscribed" : "iCloud",
							Color(hue: Double(index % 12) / 12, saturation: 0.7, brightness: 0.85)
						)
					}
			}
		}

		private static let worstCalendars: [CalendarSelectionOption] = [
			calendar(
				"w1", "Aleksandra Wiśniewska-Kowalczyk — Team Offsite & Planning Calendar (Shared)",
				"iCloud", .orange),
			calendar(
				"w2", "bartholomew.fitzgerald@northwind-industries-holdings.example.com", "Google",
				.blue),
			calendar(
				"w3", "J",
				"Exchange – northwind-industries-holdings.example.com (Singapore Region)",
				.green),
			calendar("w4", "Work", "Work", .red),
			calendar("w5", "Work", "iCloud", .purple),
			calendar("w6", "王秀英的日历", "iCloud", .teal),
			calendar("w7", "التقويم العائلي", "iCloud", .indigo),
			calendar("w8", "🦊 Fox Birthdays 🎂", "", .pink),
			calendar("w9", "Đặng Thị Ngọc Hân", "Yahoo", .mint),
			calendar("w10", "Benachrichtigungseinstellungen", "Lokal", .brown),
			calendar("w11", "Night Shift", "iCloud", Color(white: 0)),
			calendar("w12", "Snow Days", "iCloud", Color(white: 1)),
			calendar("w13", "", "Other", .gray),
		]

		private static func calendar(
			_ id: String, _ title: String, _ source: String, _ color: Color
		) -> CalendarSelectionOption {
			CalendarSelectionOption(id: id, title: title, sourceTitle: source, color: color)
		}

		// MARK: - Image slots

		var imageSlots: [ImageSlotMetadata] {
			switch self {
			case .demo:
				return [
					Self.slot("d1", "Photo - Dec 10, 2026 at 9:41 AM", .landscape, 0),
					Self.slot("d2", "Photo - Dec 9, 2026 at 6:12 PM", .portrait, 1),
				]
			case .worst:
				return Self.worstSlots
			case .empty:
				return []
			case .one:
				return [Self.slot("o1", "Photo - Dec 10, 2026 at 9:41 AM", .landscape, 0)]
			case .huge:
				return (0..<200)
					.map { index in
						Self.slot(
							"huge-\(index)",
							"Photo - Dec \(1 + index % 28), 2026 at \(1 + index % 12):\(10 + index % 50) PM",
							index.isMultiple(of: 2) ? .landscape : .portrait,
							index
						)
					}
			}
		}

		private static let worstSlots: [ImageSlotMetadata] = [
			slot(
				"w1",
				"Singapore Marina Bay Sands Skyline at Blue Hour — Panorama from Level 57 Observation Deck (final edit v3)",
				.panorama, 0),
			slot("w2", "J", .tall, 1),
			slot("w3", "🦊 Fox", .landscape, 2),
			slot("w4", "نور الهدى عبد الرحمن", .portrait, 3),
			slot("w5", "Photo - 10 Dec 2026 at 11:59 pm", .landscape, 4),
			slot("w6", "IMG_20250914_183022_HDR_portrait_edited_edited.HEIC", .portrait, 5),
			slot("w7", "Đặng Thị Ngọc Hân — Sinh nhật", .landscape, 6),
			slot("w8", "👩🏽‍💻 Priya", .portrait, 7),
			slot("w9", "Photo with missing file", .missing, 8),
		]

		private static func slot(
			_ id: String, _ name: String, _ kind: ImageKind, _ order: Int
		) -> ImageSlotMetadata {
			ImageSlotMetadata(
				id: id,
				displayName: name,
				fileName: "debug-\(kind.rawValue)-\(id).jpg",
				createdAt: Date(timeIntervalSinceReferenceDate: 786_000_000 - Double(order) * 3600)
			)
		}

		enum ImageKind: String {
			case landscape
			case portrait
			case panorama
			case tall
			case missing

			var size: CGSize? {
				switch self {
				case .landscape: CGSize(width: 1200, height: 900)
				case .portrait: CGSize(width: 900, height: 1200)
				case .panorama: CGSize(width: 2400, height: 180)
				case .tall: CGSize(width: 150, height: 1500)
				case .missing: nil
				}
			}
		}

		nonisolated(unsafe) private static var imageDataCache: [ImageKind: Data] = [:]

		func imageData(forSlotID id: String) -> Data? {
			guard let slot = imageSlots.first(where: { $0.id == id }),
				let kind = Self.imageKind(for: slot.fileName),
				let size = kind.size
			else {
				return nil
			}

			if let cached = Self.imageDataCache[kind] {
				return cached
			}

			let renderer = UIGraphicsImageRenderer(size: size)
			let data = renderer.jpegData(withCompressionQuality: 0.8) { context in
				let colors = [UIColor.systemTeal.cgColor, UIColor.systemIndigo.cgColor]
				if let gradient = CGGradient(
					colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray,
					locations: [0, 1])
				{
					context.cgContext.drawLinearGradient(
						gradient, start: .zero, end: CGPoint(x: size.width, y: size.height),
						options: [])
				}
				UIColor.white.withAlphaComponent(0.85).setStroke()
				let inset = min(size.width, size.height) * 0.15
				let frame = CGRect(origin: .zero, size: size).insetBy(dx: inset, dy: inset)
				let path = UIBezierPath(ovalIn: frame)
				path.lineWidth = max(4, min(size.width, size.height) * 0.04)
				path.stroke()
			}
			Self.imageDataCache[kind] = data
			return data
		}

		private static func imageKind(for fileName: String) -> ImageKind? {
			fileName.split(separator: "-").dropFirst().first
				.flatMap { ImageKind(rawValue: String($0)) }
		}

		// MARK: - Purchase

		var priceText: String? {
			switch self {
			case .worst: "IDR 1.299.000,00"
			case .empty: nil
			default: "$4.99"
			}
		}

		var isLoadingProducts: Bool {
			self == .empty
		}

		var purchaseStatusMessage: PurchaseStatusMessage? {
			switch self {
			case .worst:
				PurchaseStatusMessage(
					text: PremiumConfiguration.verificationFailedMessage, tone: .error)
			default:
				nil
			}
		}
	}

	extension CalendarSelectionOption {
		init(id: String, title: String, sourceTitle: String, color: Color) {
			self.id = id
			self.title = title
			self.sourceTitle = sourceTitle
			self.color = color
		}
	}

	struct DebugLayoutDirectionModifier: ViewModifier {
		@ViewBuilder
		func body(content: Content) -> some View {
			if let direction = DebugDataScenario.layoutDirectionOverride {
				content.environment(\.layoutDirection, direction)
			} else {
				content
			}
		}
	}
#endif
