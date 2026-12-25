#!/usr/bin/env bash
# iOS-only apps: run the Swift Testing suite on a simulator. Extra arguments go to xcodebuild.
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="<AppName>"
BUILD_DIR=".build"
SIMULATOR="${SIMULATOR:-iPhone 17}"

xcodebuild \
  -project "${APP_NAME}.xcodeproj" \
  -scheme "${APP_NAME}" \
  -destination "platform=iOS Simulator,name=${SIMULATOR}" \
  -derivedDataPath "${BUILD_DIR}" \
  test "$@"
