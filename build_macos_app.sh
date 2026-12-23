#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

echo "Building Bicycle Mileage Tracker (macOS Release)..."
flutter build macos --release

mkdir -p dist
rm -rf "dist/Bicycle Mileage Tracker.app"
ditto "build/macos/Build/Products/Release/bicycle_mileage_tracker.app" "dist/Bicycle Mileage Tracker.app"

echo "Ready: $(pwd)/dist/Bicycle Mileage Tracker.app"
