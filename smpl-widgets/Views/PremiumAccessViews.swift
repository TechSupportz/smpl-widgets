//
//  PremiumAccessViews.swift
//  smpl-widgets
//
//  Created by OpenCode on 26/04/26.
//

import SwiftUI

struct PremiumUnlockSection: View {
	@Environment(PurchaseManager.self) private var purchaseManager
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	private var featureRows: [[PremiumFeature]] {
		let columnCount = dynamicTypeSize.isAccessibilitySize ? 1 : 2
		let features = PremiumConfiguration.premiumFeatures
		return stride(from: 0, to: features.count, by: columnCount)
			.map { start in
				Array(features[start..<min(start + columnCount, features.count)])
			}
	}

	var body: some View {
		Section {
			VStack(alignment: .leading, spacing: 16) {
				header
				featureGrid
				PremiumPurchaseActions()
			}
			.padding(.vertical, 8)
		}
	}

	private var header: some View {
		VStack(alignment: .leading, spacing: 6) {
			Text(PremiumConfiguration.paywallTitle)
				.font(.title3.weight(.semibold))

			Text(PremiumConfiguration.paywallSubtitle)
				.font(.subheadline)
				.foregroundStyle(.secondary)
				.fixedSize(horizontal: false, vertical: true)
		}
	}

	private var featureGrid: some View {
		Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
			ForEach(featureRows, id: \.self) { row in
				GridRow {
					ForEach(row, id: \.self) { feature in
						Label {
							Text(feature.name)
						} icon: {
							Image(systemName: feature.systemImage)
								.foregroundStyle(.tint)
						}
						.font(.subheadline)
						.frame(maxWidth: .infinity, alignment: .leading)
					}
				}
			}
		}
		.accessibilityElement(children: .combine)
	}
}

struct PremiumGatedSection<Content: View, Header: View, Footer: View>: View {
	@Environment(PurchaseManager.self) private var purchaseManager

	@ViewBuilder var content: Content
	@ViewBuilder var header: Header
	@ViewBuilder var footer: Footer

	init(
		@ViewBuilder content: () -> Content,
		@ViewBuilder header: () -> Header,
		@ViewBuilder footer: () -> Footer
	) {
		self.content = content()
		self.header = header()
		self.footer = footer()
	}

	var body: some View {
		if purchaseManager.isPremiumUnlocked {
			Section {
				content
			} header: {
				header
			} footer: {
				footer
			}
		}
	}
}

extension PremiumGatedSection where Header == EmptyView, Footer == EmptyView {
	init(@ViewBuilder content: () -> Content) {
		self.init(content: content, header: { EmptyView() }, footer: { EmptyView() })
	}
}

private struct PremiumPurchaseActions: View {
	@Environment(PurchaseManager.self) private var purchaseManager
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	var body: some View {
		VStack(spacing: 12) {
			Button {
				Task {
					await purchaseManager.purchaseUnlock()
				}
			} label: {
				HStack(spacing: 8) {
					if purchaseManager.isPurchasing {
						ProgressView()
							.controlSize(.small)
					}

					Text(purchaseButtonLabel)
						.font(.headline)
				}
				.frame(maxWidth: .infinity)
			}
			.buttonStyle(.glassProminent)
			.buttonBorderShape(
				dynamicTypeSize.isAccessibilitySize ? .roundedRectangle(radius: 20) : .capsule
			)
			.controlSize(.large)
			.disabled(purchaseManager.isBusy)

			Button {
				Task {
					await purchaseManager.restorePurchases()
				}
			} label: {
				Text(PremiumConfiguration.restorePurchasesTitle)
					.font(.subheadline.weight(.semibold))
					.frame(maxWidth: .infinity, minHeight: 44)
					.contentShape(.rect)
			}
			.buttonStyle(.borderless)
			.disabled(purchaseManager.isBusy)

			if purchaseManager.isLoadingProducts && purchaseManager.priceText == nil {
				Text("Fetching current price…")
					.font(.caption)
					.foregroundStyle(.secondary)
					.frame(maxWidth: .infinity)
			}

			if let statusMessage = purchaseManager.statusMessage {
				StatusMessageBanner(statusMessage: statusMessage)
					.transition(.opacity)
			}
		}
		.animation(reduceMotion ? nil : .smooth, value: purchaseManager.statusMessage)
		.sensoryFeedback(.success, trigger: purchaseManager.isPremiumUnlocked) { _, isUnlocked in
			isUnlocked
		}
		.sensoryFeedback(.error, trigger: purchaseManager.statusMessage) { _, message in
			message?.tone == .error
		}
	}

	private var purchaseButtonLabel: String {
		if purchaseManager.isPurchasing {
			return "Purchasing…"
		}

		return purchaseManager.purchaseButtonTitle
	}
}

private struct StatusMessageBanner: View {
	let statusMessage: PurchaseStatusMessage

	var body: some View {
		Label {
			Text(statusMessage.text)
				.font(.footnote)
				.foregroundStyle(.primary)
				.fixedSize(horizontal: false, vertical: true)
		} icon: {
			Image(systemName: iconName)
				.foregroundStyle(color)
		}
		.padding(.horizontal, 12)
		.padding(.vertical, 10)
		.frame(maxWidth: .infinity, alignment: .leading)
		.background(color.opacity(0.12), in: .rect(cornerRadius: 12))
	}

	private var iconName: String {
		switch statusMessage.tone {
		case .info:
			return "clock"
		case .error:
			return "exclamationmark.triangle.fill"
		}
	}

	private var color: Color {
		switch statusMessage.tone {
		case .info:
			return .secondary
		case .error:
			return .red
		}
	}
}

#if DEBUG
	#Preview("Locked") {
		Form {
			PremiumUnlockSection()
		}
		.environment(PurchaseManager.previewLocked)
	}

	#Preview("Unlocked") {
		Form {
			PremiumGatedSection {
				Text("Location")
			}
		}
		.environment(PurchaseManager.previewUnlocked)
	}
#endif
