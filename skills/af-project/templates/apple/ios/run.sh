#!/usr/bin/env bash
# iOS-only apps: build Debug, then launch in the simulator. Logs stream to this terminal.
# Another device: SIMULATOR='iPad Air 11-inch (M4)' ./run.sh
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="<AppName>"
BUILD_DIR=".build"
SIMULATOR="${SIMULATOR:-iPhone 17}"

xcodebuild \
  -project "${APP_NAME}.xcodeproj" \
  -scheme "${APP_NAME}" \
  -configuration Debug \
  -destination "platform=iOS Simulator,name=${SIMULATOR}" \
  -derivedDataPath "${BUILD_DIR}" \
  build

APP_BUNDLE="${BUILD_DIR}/Build/Products/Debug-iphonesimulator/${APP_NAME}.app"
BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "${APP_BUNDLE}/Info.plist")"

xcrun simctl bootstatus "${SIMULATOR}" -b
open -a Simulator
xcrun simctl install "${SIMULATOR}" "${APP_BUNDLE}"
exec xcrun simctl launch --console-pty --terminate-running-process "${SIMULATOR}" "${BUNDLE_ID}"
