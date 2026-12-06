#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

MODE="changed"
BASE_REF=""
TARGETS=()

while [[ $# -gt 0 ]]; do
	case "$1" in
	--all)
		MODE="all"
		shift
		;;
	--changed)
		MODE="changed"
		shift
		if [[ $# -gt 0 && "$1" != -* ]]; then
			BASE_REF="$1"
			shift
		fi
		;;
	*)
		MODE="paths"
		TARGETS+=("$1")
		shift
		;;
	esac
done

if [[ "$MODE" == "all" ]]; then
	TARGETS=(Shared appwidgets smpl-widgets smpl-widgetsTests)
elif [[ "$MODE" == "changed" ]]; then
	FILES=()
	if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
		if [[ -n "$BASE_REF" ]] && git rev-parse --verify "$BASE_REF" >/dev/null 2>&1; then
			while IFS= read -r f; do
				[[ -n "$f" ]] && FILES+=("$f")
			done < <(git diff --name-only --diff-filter=ACMR "${BASE_REF}...HEAD" -- '*.swift')
		fi
		if git rev-parse --verify HEAD >/dev/null 2>&1; then
			while IFS= read -r f; do
				[[ -n "$f" ]] && FILES+=("$f")
			done < <(git diff --name-only --diff-filter=ACMR HEAD -- '*.swift' 2>/dev/null || true)
		else
			while IFS= read -r f; do
				[[ -n "$f" ]] && FILES+=("$f")
			done < <(git diff --name-only --diff-filter=ACMR -- '*.swift' 2>/dev/null || true)
		fi
		while IFS= read -r f; do
			[[ -n "$f" ]] && FILES+=("$f")
		done < <(git ls-files --others --exclude-standard -- '*.swift')
	fi

	# Always lint the test suite alongside changed Swift sources.
	if [[ -d smpl-widgetsTests ]]; then
		while IFS= read -r f; do
			[[ -n "$f" ]] && FILES+=("$f")
		done < <(find smpl-widgetsTests -name '*.swift' -type f | sort)
	fi

	if [[ ${#FILES[@]} -gt 0 ]]; then
		while IFS= read -r f; do
			[[ -f "$f" ]] && TARGETS+=("$f")
		done < <(printf '%s\n' "${FILES[@]}" | sort -u)
	fi
fi

if [[ ${#TARGETS[@]} -eq 0 ]]; then
	echo "No Swift files to lint."
	exit 0
fi

# Convention checks on linted Swift files
CHECK_FAILED=0
WIDGET_FILES=()
TEST_FILES=()
for target in "${TARGETS[@]}"; do
	if [[ -d "$target" ]]; then
		while IFS= read -r f; do
			case "$f" in
			appwidgets/*) WIDGET_FILES+=("$f") ;;
			smpl-widgetsTests/*) TEST_FILES+=("$f") ;;
			esac
		done < <(find "$target" -name '*.swift' -type f)
	elif [[ -f "$target" ]]; then
		case "$target" in
		appwidgets/*) WIDGET_FILES+=("$target") ;;
		smpl-widgetsTests/*) TEST_FILES+=("$target") ;;
		esac
	fi
done

if [[ ${#WIDGET_FILES[@]} -gt 0 ]]; then
	if grep -HnE '(^|[^[:alnum:]_])print\(' "${WIDGET_FILES[@]}"; then
		echo "error: remove debug print() calls from widget sources" >&2
		CHECK_FAILED=1
	fi
fi

if [[ ${#TEST_FILES[@]} -gt 0 ]]; then
	if grep -HnE '^[[:space:]]*import[[:space:]]+XCTest\b' "${TEST_FILES[@]}"; then
		echo "error: use Swift Testing (import Testing), not XCTest, in smpl-widgetsTests" >&2
		CHECK_FAILED=1
	fi
	if grep -HnE '^[[:space:]]*@testable[[:space:]]+import\b' "${TEST_FILES[@]}"; then
		echo "error: omit @testable import in smpl-widgetsTests (sources are compiled directly)" >&2
		CHECK_FAILED=1
	fi
fi

if [[ "$CHECK_FAILED" -ne 0 ]]; then
	exit 1
fi

exec swift format lint --strict --configuration .swift-format -r "${TARGETS[@]}"
