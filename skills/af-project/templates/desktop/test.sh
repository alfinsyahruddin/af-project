#!/usr/bin/env bash
# Check formatting, lint, and test the whole workspace.
set -euo pipefail
cd "$(dirname "$0")"

cargo fmt --all --check
cargo clippy --workspace --all-targets --locked -- -D warnings
cargo test --workspace --locked
