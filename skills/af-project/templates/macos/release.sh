#!/usr/bin/env bash
# Build the Release .app and move it to the shared output folder.
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="<AppName>"
BUILD_DIR=".build"

echo "==> Building ${APP_NAME} (Release)..."
xcodebuild \
  -project "${APP_NAME}.xcodeproj" \
  -scheme "${APP_NAME}" \
  -configuration Release \
  -destination 'platform=macOS' \
  -derivedDataPath "${BUILD_DIR}" \
  build

APP_BUNDLE="${BUILD_DIR}/Build/Products/Release/${APP_NAME}.app"
OUTPUT_DIR="/Users/Shared/data/af-project"

echo "==> Moving ${APP_NAME}.app to ${OUTPUT_DIR}..."
mkdir -p "${OUTPUT_DIR}"
rm -rf "${OUTPUT_DIR:?}/${APP_NAME:?}.app"
mv "${APP_BUNDLE}" "${OUTPUT_DIR}/"

echo "==> Released: ${OUTPUT_DIR}/${APP_NAME}.app"
