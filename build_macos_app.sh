#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

echo "Building VeloTracker (macOS Release)..."
flutter build macos --release

mkdir -p dist
rm -rf "dist/VeloTracker.app"
ditto "build/macos/Build/Products/Release/bicycle_mileage_tracker.app" "dist/VeloTracker.app"

echo "Ready: $(pwd)/dist/VeloTracker.app"
