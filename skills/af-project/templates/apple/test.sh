#!/usr/bin/env bash
# Run the Swift Testing suite on macOS. Extra arguments go to xcodebuild.
# A shared iOS and macOS app also runs on a simulator:
#   DESTINATION='platform=iOS Simulator,name=iPhone 17' ./test.sh
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="<AppName>"
BUILD_DIR=".build"

xcodebuild \
  -project "${APP_NAME}.xcodeproj" \
  -scheme "${APP_NAME}" \
  -destination "${DESTINATION:-platform=macOS}" \
  -derivedDataPath "${BUILD_DIR}" \
  test "$@"
