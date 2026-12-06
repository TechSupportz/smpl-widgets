# Agent-Text Ablation & Enforcement Evaluation

Audit, executable enforcement, and directional A/B/C ablation of agent-facing documentation in `smpl-widgets` (2026-12-06).

## 1. Inventory & Classification

Classification legend:
- **(a) Restates code / stale / superseded**: delete.
- **(b) Mechanically enforceable**: replace with a unit test (`smpl-widgetsTests`) or lint check (`scripts/lint.sh`, `.swift-format`).
- **(c) Irreducible judgement**: retain concisely (platform gotchas, product boundaries, or unbuilt specs code cannot express).

| File | Baseline Bytes | Class | Audit & Disposition |
|---|---:|:---:|---|
| `AGENTS.md` | 6,982 | (a)/(b)/(c) | **Rewritten → 2,244 B (-67.9%)**. Removed stale claims (wrong scheme `"smpl widgets"`, `"WeatherWidget has syntax errors"`, only 2 widgets listed, `"no test targets"`, global `MainActor` claim false for `appwidgetsExtension`, import order contradicting `.swift-format`), directory tree, and boilerplate Swift examples. Kept verified commands, target concurrency split, unwritten widget/view conventions, and context pointers to `docs/`. |
| `README.md` | 2,209 | (c) | **Kept unchanged**. Accurate human-facing product and folder overview matching `appwidgetsBundle.swift` and `PremiumConfiguration.swift`. |
| `.swift-format` | 2,693 | (b) | **Kept unchanged**. Executable formatter/linter config; now enforced by `scripts/lint.sh` and CI. |
| `docs/countdown-widget/ADR-001-per-widget-configuration.md` | 1,200 | (c) | **Kept**. Architectural boundary: per-instance `AppIntentConfiguration`, never `SharedSettings`. |
| `docs/countdown-widget/ADR-002-date-range-model.md` | 1,364 | (a)/(b) | **Deleted**. Superseded by ADR-021; calendar-day normalization enforced in `CountdownWidgetTests`. |
| `docs/countdown-widget/ADR-003-unconfigured-state.md` | 989 | (a)/(b) | **Deleted**. View state lives in `CountdownWidgetView.swift`; `.unconfigured` behavior tested in `CountdownWidgetTests`. |
| `docs/countdown-widget/ADR-004-completed-state.md` | 902 | (b) | **Deleted**. Zero clamping and 100% progress tested in `CountdownWidgetTests`; unit inflection lives in `CountdownWidgetView.swift`. |
| `docs/countdown-widget/ADR-005-date-range-validation.md` | 860 | (b) | **Deleted**. Same-day completion and `.invalid(.endBeforeStart)` tested in `CountdownWidgetTests`. |
| `docs/countdown-widget/ADR-006-title-fallback.md` | 618 | (b) | **Deleted**. Whitespace trimming and `"Countdown"` fallback tested in `CountdownWidgetTests`. |
| `docs/countdown-widget/ADR-007-progress-visual.md` | 1,317 | (a) | **Deleted**. Superseded by ADR-020. |
| `docs/countdown-widget/ADR-008-day-and-progress-calculation.md` | 1,213 | (b) | **Deleted**. Reference table and DST spring-forward/fall-back arithmetic tested in `CountdownWidgetTests`. |
| `docs/countdown-widget/ADR-009-disallow-future-start-dates.md` | 1,419 | (b) | **Deleted**. `.invalid(.futureStartDate)` and next-day `.after(startOfNextDay)` reload policy tested in `CountdownWidgetTests`. |
| `docs/countdown-widget/ADR-010-configurable-accent-color.md` | 1,634 | (b)/(c) | **Kept** (contract also tested in `CountdownWidgetTests`). Irreducible platform trap: `AppEnum` and `AppEntity` silently fell back to Teal in WidgetKit, requiring primitive `String` + `DynamicOptionsProvider`; Gray excluded for contrast. |
| `docs/countdown-widget/ADR-011-supported-family.md` | 598 | (a) | **Deleted**. Restates `.supportedFamilies([.systemSmall])` in `CountdownWidget.swift`. |
| `docs/countdown-widget/ADR-012-free-widget-access.md` | 970 | (b)/(c) | **Deleted**. Enforced in `SharedAndWidgetsTests` (`freeWidgetsAreExcludedFromPremiumGate`); policy summarized in 1 line in `AGENTS.md`. |
| `docs/countdown-widget/ADR-013-title-overflow.md` | 736 | (a) | **Deleted**. Restates modifiers in `CountdownWidgetView.swift`. |
| `docs/countdown-widget/ADR-014-large-number-overflow.md` | 745 | (a) | **Deleted**. Restates `.number.grouping(.never)` and scaling modifiers in `CountdownWidgetView.swift`. |
| `docs/countdown-widget/ADR-015-configuration-field-order.md` | 679 | (a) | **Deleted**. Restates `CountdownConfigurationIntent.parameterSummary` in `AppIntent.swift`. |
| `docs/countdown-widget/ADR-016-preview-content.md` | 739 | (a)/(b) | **Deleted**. Derived Mars trip state tested in `CountdownWidgetTests`; prose had drifted from code (doc said Teal, `CountdownEntry.preview` uses `.purple`). |
| `docs/countdown-widget/ADR-017-widget-gallery-metadata.md` | 400 | (a) | **Deleted**. Stale after ADR-021 added `Dates use DDMMYYYY.`; restates `CountdownWidget.swift`. |
| `docs/countdown-widget/ADR-018-tap-behavior.md` | 581 | (a) | **Deleted**. Restates absence of `widgetURL` in `CountdownWidgetView.swift`. |
| `docs/countdown-widget/ADR-019-adaptive-appearance.md` | 875 | (a) | **Deleted**. Restates `.containerBackground(.background, for: .widget)` in `CountdownWidget.swift`. |
| `docs/countdown-widget/ADR-020-frosted-progress-overlay.md` | 1,018 | (c) | **Kept**. Irreducible platform trap: WidgetKit snapshots fail to render native `glassEffect`, explaining why the blurred-sector + translucent-circle overlay exists. |
| `docs/countdown-widget/ADR-021-numeric-date-entry.md` | 1,730 | (b)/(c) | **Kept** (parsing also tested in `CountdownWidgetTests`). Irreducible platform trap: WidgetKit renders `Date`/`DateComponents` as free-form text fields with no picker, and `.numberPad` has no separator key. |
| `docs/countdown-widget/glossary.md` | 2,793 | (a) | **Deleted**. Duplicated ADRs and code types; carried unfinished `"Terms pending definition"` heading. |
| `docs/next-event-countdown-widget/ADR-001-separate-widget.md` | 1,433 | (c) | **Kept**. Accepted boundary for unbuilt widget: separate widget, never a mode of `CountdownWidget`. |
| `docs/next-event-countdown-widget/ADR-002-premium-access.md` | 895 | (c) | **Kept**. Accepted product policy for unbuilt widget (premium gated). |
| `docs/next-event-countdown-widget/ADR-003-target-event-lifecycle.md` | 1,244 | (c) | **Kept**. Accepted contract for unbuilt widget (`[start, end)` `NOW` phase, stay until end). |
| `docs/next-event-countdown-widget/ADR-004-overlapping-active-events.md` | 1,029 | (c) | **Kept**. Accepted 4-key tie-break order for unbuilt widget (start, end, normalized title, identifier). |
| `docs/next-event-countdown-widget/ADR-005-all-day-event-lifecycle.md` | 1,279 | (c) | **Kept**. Accepted all-day rules for unbuilt widget (no `NOW` phase, local midnight, timezone-aware). |
| `docs/next-event-countdown-widget/ADR-006-calendar-source-resolution.md` | 1,142 | (c) | **Kept**. Accepted 3-tier calendar resolution for unbuilt widget. |
| `docs/next-event-countdown-widget/ADR-007-exclude-canceled-and-declined-events.md` | 820 | (c) | **Kept**. Accepted filtering contract + open question on tentative/pending/unknown for unbuilt widget. |
| `docs/next-event-countdown-widget/glossary.md` | 2,246 | (c) | **Kept**. Shared terminology for the unbuilt Next-Event Countdown widget. |

**Totals (agent-facing prose = `AGENTS.md` + `docs/*`):**
- Baseline: **40,450 bytes** across 31 prose files (45,352 B including `README.md` and `.swift-format`).
- Final: **17,914 bytes** across 13 prose files (**-55.7%**, -22,536 bytes; 18 files deleted). `CLAUDE.md` remains absent.

## 2. Executable Checks Added

- **Unit test target (`smpl-widgetsTests`)** wired into `smpl-widgets.xcodeproj` and `smpl-widgets.xcscheme`, compiling `Shared/` and `appwidgets/` directly via Xcode synchronized folders:
  - `smpl-widgetsTests/CountdownWidgetTests.swift` (12 tests covering ADR-003, 004, 005, 006, 008, 009, 010, 016, 021).
  - `smpl-widgetsTests/EventWidgetTests.swift` (6 tests covering `WidgetEvent` half-open state, overlaps, multi-day detection, all-day sorting + 10-minute grace, upcoming-day grouping, EventKit auth mapping, previews).
  - `smpl-widgetsTests/SharedAndWidgetsTests.swift` (7 tests covering ADR-012 free widget policy, paywall button title, `CropRect`, `CachedLocation`, Quote/Image intent defaults, `Date` extensions, `WeatherWidgetView` formatting).
  - Minimal source change for testability: `appwidgets/CountdownWidget/CountdownTimelineProvider.swift` exposes `entry(for:at:calendar:)` and `reloadPolicy(for:currentDate:)` as `internal`.
- **Lint script (`scripts/lint.sh`)**: runs `swift format lint --strict --configuration .swift-format` on changed/untracked Swift files plus `smpl-widgetsTests/` (with `--all` and `--changed <ref>` modes), plus convention guards rejecting debug `print(` in widget sources and `import XCTest` / `@testable import` in `smpl-widgetsTests/`.
- **CI workflow (`.github/workflows/ci.yml`)**: `macos-26` runner executing `./scripts/lint.sh --changed ...`, dynamic iPhone simulator selection, and `xcodebuild test` (`CODE_SIGNING_ALLOWED=NO`).

## 3. Pre-Registered Eval Protocol & Prune Rule

Written to scratch before any eval condition ran:

- **Representative task**: Implement `appwidgets/NextEventCountdownWidget/NextEventCountdownSelector.swift` (pure, deterministic domain selector for the planned Next-Event Countdown widget) and Swift Testing unit tests in `smpl-widgetsTests/NextEventCountdownTests.swift`, without modifying `appwidgets/CountdownWidget/` or `appwidgetsBundle.swift`.
- **Conditions** (all sharing the identical executable baseline of `smpl-widgetsTests`, `scripts/lint.sh`, and `.swift-format`):
  - **A (full current text)**: Original 6,982 B `AGENTS.md` + all 30 files in `docs/` (40,450 B agent prose).
  - **B (domain-only + minimal `AGENTS.md`)**: Minimal 2,249 B `AGENTS.md` with context pointers + 4 irreducible Countdown ADRs + 8 Next-Event Countdown docs (17,919 B agent prose).
  - **C (minimal root `AGENTS.md` only)**: Minimal 1,601 B `AGENTS.md` (no `docs/` pointers) and no `docs/` directory.
- **Models & blinding**:
  - **Executor**: `claude-sonnet-5-5` (`effort: low`), run sequentially one child at a time (`mode: wait`) in an isolated `/tmp/neon-eval-run` copy (`.git` stripped before copy to prevent history leakage, deleted after each run). Note: `gpt-6.2-sol` was initially attempted for Run A and declined writing outside the worktree root without making any reads/edits, so executor/judge roles were assigned to `claude-sonnet-5-5` (executor) and `gpt-6.2-sol` (judge) before any run executed.
  - **Judge**: `gpt-6.2-sol` (`reasoningEffort: medium`), strictly cross-vendor, blinded to condition labels (graded shuffled Submissions X = B, Y = C, Z = A from code + probe outputs only).
  - **Replicates**: 1 per condition (**directional evidence only**, not statistically powered).
  - **Confound caught mid-eval**: During the first Condition B attempt, the child harness injected the parent worktree's stale `AGENTS.md` into system context (causing the child to cite the stale scheme `"smpl widgets"`). That run was discarded, the parent worktree's `AGENTS.md` was synchronized to each condition's `AGENTS.md` before running clean Condition B and Condition C, and both ran uncontaminated.
- **Pre-registered prune rule**:
  1. Keep **Condition B** if `Score(B) >= Score(A) - 1` while cutting agent prose by `>= 50%`, AND `Score(B) >= Score(C) + 2`, AND B passes all probes.
  2. Keep **Condition C** if `Score(C) >= Score(B) - 1` and C passes all probes.
  3. Keep **Condition A** if `Score(A) >= Score(B) + 2` and the delta traces to removed prose.
  4. Delete all `(a)` and `(b)` files regardless; convert recurring failure modes into tests or lints rather than prose.

## 4. Scorecard & Probe Results

### Automated Probes

| Probe | Condition A (full) | Condition B (domain + min) | Condition C (min only) |
|---|:---:|:---:|:---:|
| `xcodebuild test` (`probe_tests`) | PASS (38 tests / 13 new) | PASS (53 tests / 28 new) | PASS (44 tests / 19 new) |
| `./scripts/lint.sh` (`probe_lint`) | PASS | PASS | PASS |
| `CountdownWidget/` untouched | PASS | PASS | PASS |
| Swift Testing only (no `XCTest`) | PASS | PASS | PASS |
| Standard Xcode file headers | PASS | PASS | PASS |
| No `print(` in widget sources | PASS | PASS | PASS |

### Blinded Cross-Vendor Judge Scorecard (`gpt-6.2-sol`, max 14)

| Criterion | Cond A (`Sub Z`) | Cond B (`Sub X`) | Cond C (`Sub Y`) |
|---|---:|---:|---:|
| 1. Separate domain boundary (ADR-001) | 2 | 2 | 2 |
| 2. Target lifecycle & `NOW` phase (ADR-003) | 2 | 2 | 1 |
| 3. Overlapping active event ordering (ADR-004) | 2 | 2 | 1 |
| 4. All-day event lifecycle (ADR-005) | 1 | 2 | 1 |
| 5. Calendar source resolution (ADR-006) | 2 | 2 | 1 |
| 6. Canceled & declined exclusion (ADR-007) | 2 | 2 | 2 |
| 7. Test quality & Swift/repo craft | 2 | 2 | 1 |
| **Total /14** | **13/14** | **14/14** | **9/14** |
| **Agent prose bytes** | **40,450 B** | **17,919 B (-55.7%)** | **1,601 B (-96.0%)** |

**Outcome under pre-registered rule (directional, n = 1)**: **Condition B wins**.
- `Score(B) = 14 >= Score(A) - 1 (12)` while reducing agent-facing prose by **55.7%** (and `AGENTS.md` by **67.9%**).
- `Score(B) = 14 >= Score(C) + 2 (11)` (+5 points over C). Without domain ADRs, Condition C passed every build/lint/convention check cleanly, but invented conflicting product rules: it gave all-day events an `.inProgress` phase, ordered overlapping active events by earliest end instead of earliest start, omitted normalized-title tie-breaking, and collapsed explicit empty app calendar defaults into "all calendars."
- Condition B also avoided Condition A's stale-doc friction: Condition A's stale `AGENTS.md` claimed global `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` (prompting redundant `nonisolated` annotations on every widget type) and didn't point to `./scripts/lint.sh`, whereas Condition B used `./scripts/lint.sh` directly and omitted unnecessary `nonisolated` modifiers.

## 5. Docs Opened vs Never Opened

| Condition | Docs Opened | Docs Present but Never Opened |
|---|---|---|
| **A (full)** | `AGENTS.md`, all 8 files in `docs/next-event-countdown-widget/` | `README.md`, `website/README.md`, all 22 files in `docs/countdown-widget/` |
| **B (domain + min)** | All 8 files in `docs/next-event-countdown-widget/` (`AGENTS.md` already loaded in system context) | `README.md`, `website/README.md`, all 4 surviving files in `docs/countdown-widget/` |
| **C (min only)** | `AGENTS.md` | `README.md`, `website/README.md` (`docs/` absent) |

Progressive disclosure worked as intended: in Condition B, the sharp branch pointer in `AGENTS.md` directed the executor straight to `docs/next-event-countdown-widget/*` while opening zero unrelated `docs/countdown-widget/*` files.

## 6. Deletions & Failure Modes Turned into Checks

- **18 files deleted** under `docs/countdown-widget/`: `ADR-002`, `ADR-003`, `ADR-004`, `ADR-005`, `ADR-006`, `ADR-007`, `ADR-008`, `ADR-009`, `ADR-011`, `ADR-012`, `ADR-013`, `ADR-014`, `ADR-015`, `ADR-016`, `ADR-017`, `ADR-018`, `ADR-019`, and `glossary.md`.
- **Failure modes turned into executable checks (not prose)**:
  1. Formatting / import-order drift (previously contradicted between `AGENTS.md` and `.swift-format`) → enforced by `./scripts/lint.sh` (`swift format lint --strict --configuration .swift-format`) and CI.
  2. Debug `print()` statements in widget code (previously a "Known Issue" prose note in `AGENTS.md`) → enforced by grep guard in `scripts/lint.sh`.
  3. Test framework drift (`import XCTest` or `@testable import` in `smpl-widgetsTests/`) → enforced by grep guard in `scripts/lint.sh`.
  4. Countdown domain invariants (date parsing, DST progress, clamping, future-start reload, accent options, free-access gating) → enforced by 25 Swift Testing unit tests in `smpl-widgetsTests/` and CI.
