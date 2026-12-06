# AGENTS.md

iOS SwiftUI container app (`smpl-widgets`) + WidgetKit extension (`appwidgetsExtension`), Apple frameworks only, targeting iOS 26.1.

## Verify

Run before finishing any Swift change:

```bash
# Strict swift-format + convention lint on changed Swift files and tests (uses .swift-format)
./scripts/lint.sh

# Build app + extension and run Swift Testing unit tests on an available iPhone simulator
xcodebuild test \
  -project smpl-widgets.xcodeproj \
  -scheme smpl-widgets \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  CODE_SIGNING_ALLOWED=NO
```

## Conventions

- **Concurrency split**: `smpl-widgets` sets `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`; `appwidgetsExtension` and `smpl-widgetsTests` do not. All targets enable `SWIFT_APPROACHABLE_CONCURRENCY` and `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY`.
- **Widget layout**: place each widget under `appwidgets/<Name>Widget/` with `*Entry.swift`, `*TimelineProvider.swift`, `*Widget.swift`, and `*WidgetView.swift`.
- **Headers & views**: start Swift files with the standard Xcode header (`//  FileName.swift` / `//  TargetName`). Use `// MARK:` headings in SwiftUI views and keep view bodies free of inline comments.
- **Tests**: place pure-logic unit tests under `smpl-widgetsTests/` using Swift Testing (`import Testing`, `@Test`, `#expect`); `Shared/` and `appwidgets/` compile directly into the test target via synchronized folders.
- **Free vs premium**: only `MinimalCalendarWidget` and `CountdownWidget` are free. Gate other widgets through `PremiumConfiguration` and `.premiumLockedWidgetStyle(isLocked:)`.

## Domain decisions

- [`docs/countdown-widget/`](docs/countdown-widget/): read before changing `CountdownWidget` or `CountdownConfigurationIntent` — WidgetKit/AppIntents constraints (primitive `String` accent options, frosted overlay instead of `glassEffect`, separator-free `DDMMYYYY` dates, per-instance storage).
- [`docs/next-event-countdown-widget/`](docs/next-event-countdown-widget/): read before designing or implementing the Next-Event Countdown widget — accepted contract for target lifecycle, `NOW` phase, overlap tie-breaking, all-day boundaries, calendar resolution, canceled/declined filtering, and premium gating.
