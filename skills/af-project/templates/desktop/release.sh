#!/usr/bin/env bash
# macOS only: build the .app and move it to the shared output folder.
# Usage: ./release.sh [target-triple]
set -euo pipefail
cd "$(dirname "$0")"

# Must match APP_NAME in packaging/macos/archive.sh.
APP_NAME="<AppName>"

bash packaging/macos/archive.sh "$@"

APP_BUNDLE="dist/${APP_NAME}.app"
OUTPUT_DIR="/Users/Shared/data/af-project"

echo "==> Moving ${APP_NAME}.app to ${OUTPUT_DIR}..."
mkdir -p "${OUTPUT_DIR}"
rm -rf "${OUTPUT_DIR:?}/${APP_NAME:?}.app"
mv "${APP_BUNDLE}" "${OUTPUT_DIR}/"

echo "==> Released: ${OUTPUT_DIR}/${APP_NAME}.app"
