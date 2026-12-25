#!/usr/bin/env bash
# Build the Debug app and launch it. Logs stream to this terminal.
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="<AppName>"
BUILD_DIR=".build"

xcodebuild \
  -project "${APP_NAME}.xcodeproj" \
  -scheme "${APP_NAME}" \
  -configuration Debug \
  -destination 'platform=macOS' \
  -derivedDataPath "${BUILD_DIR}" \
  build

exec "${BUILD_DIR}/Build/Products/Debug/${APP_NAME}.app/Contents/MacOS/${APP_NAME}" "$@"
