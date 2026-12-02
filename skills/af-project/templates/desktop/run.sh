#!/usr/bin/env bash
# Run the desktop app in debug mode. Extra arguments go to the app.
set -euo pipefail
cd "$(dirname "$0")"

cargo run --locked -p "<app>-desktop" -- "$@"
