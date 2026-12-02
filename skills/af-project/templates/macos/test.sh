#!/usr/bin/env bash
# Run the Swift Testing suite. Extra arguments go to xcodebuild.
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="<AppName>"
BUILD_DIR=".build"

xcodebuild \
  -project "${APP_NAME}.xcodeproj" \
  -scheme "${APP_NAME}" \
  -destination 'platform=macOS' \
  -derivedDataPath "${BUILD_DIR}" \
  test "$@"
