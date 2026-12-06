# ADR-019: Adapt to the System Color Scheme

- Status: Accepted
- Date: 2026-07-06

## Context

The reference image uses a white background, but the widget should remain native to the user's current appearance rather than forcing light mode.

## Decision

Allow the widget to adapt to light and dark mode.

- Use `smplWidgetStyle()`, which follows the shared Appearance setting (System by default) like every other widget, so a user who picks Light or Dark gets a consistent Home Screen. (Amended 2026-12-06; originally the system background only, when the shared style forced white.)
- Use semantic primary and secondary foreground styles for text.
- Allow the native Liquid Glass material to adapt to the environment.
- Keep the selected accent color for the radial progress layer, subject to a separate contrast decision for Black.

## Consequences

- The widget integrates with both light and dark Home Screens.
- Preview coverage must include both color schemes.
- A literal Black accent has insufficient contrast against a dark background and requires an explicit policy.
