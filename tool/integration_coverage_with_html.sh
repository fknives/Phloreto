#!/bin/bash
set -euo pipefail

# Runs the integration tests with coverage and renders an HTML report.
#
# Usage:
#   ./tool/integration_coverage_with_html.sh
#   DEVICE=macos ./tool/integration_coverage_with_html.sh
#   ./tool/integration_coverage_with_html.sh integration_test/face_detection
#
# The fixture assets live under the `staging` flavor, so integration tests must
# always run with --flavor staging. Override with FLAVOR if that ever changes.

DEVICE="${DEVICE:-macos}"
FLAVOR="${FLAVOR:-staging}"
PATHS=("$@")
if [[ ${#PATHS[@]} -eq 0 ]]; then
  PATHS=(integration_test)
fi

FLUTTER=(fvm flutter)
if [[ "$DEVICE" == "linux" && -z "${DISPLAY:-}" ]] && command -v xvfb-run >/dev/null 2>&1; then
  FLUTTER=(xvfb-run -a "${FLUTTER[@]}")
fi

"${FLUTTER[@]}" test "${PATHS[@]}" \
  --coverage --coverage-path=coverage/integration_lcov.info \
  -d "$DEVICE" \
  --flavor "$FLAVOR"

genhtml coverage/integration_lcov.info -o coverage/integration_html

if command -v open >/dev/null 2>&1; then
  open coverage/integration_html/index.html
elif command -v xdg-open >/dev/null 2>&1; then
  xdg-open coverage/integration_html/index.html
fi
