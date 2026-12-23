# Bicycle Mileage Tracker

A native **Flutter** desktop application for **macOS** (with **iOS** and **Android** targets already configured) to track bicycle mileage, component mileage, installation dates, service histories, bike photos, and maintenance wear intervals—with guided **Strava `.csv` import**, **iCloud Sync**, and **Google Drive Sync & Backups**.

## Features

- **Strava CSV Import Wizard**: Drag-and-drop or browse for Strava's `activities.csv` bulk export. Automatically filters cycling activities, resolves Strava's duplicate `Distance` columns (km vs meters), maps `Activity Gear` to existing or newly created bicycles, and skips already-imported rides on future re-imports.
- **Bicycles, Photos & Components**: Upload bike photos (shown across Dashboard cards, Garage list, and clickable full-size Detail previews), track starting/baseline mileage, and manage active and retired components with descriptions, install dates, and service intervals.
- **Service History & Wear Alerts**: Log service events per component (tracking both lifetime mileage and miles since last service), get visual `Due Soon` (≥80%) and `Overdue` (≥100%) alerts, and use **Retire & Swap** to replace worn parts without double-counting historical mileage.
- **iCloud Sync (macOS & Future iOS)**: Deterministic bidirectional merge sync (`syncId` + `updatedAt` + deletion tombstones + bike photos). Works immediately on macOS via a persisted iCloud Drive folder bookmark in **Settings → iCloud Sync**, and automatically switches to Apple's native iCloud Ubiquity Container (`FileManager` + `NSFileCoordinator`) once signed with an Apple Developer Team in Xcode.
- **Google Drive Sync & Cloud Backups (Cross-Platform)**: Bidirectional merge sync + timestamped cloud snapshots stored in Google Drive's private `appDataFolder` via OAuth 2.0 (ideal for syncing across macOS, iOS, and Android).
- **Miles / Kilometers & Local JSON Backups**: Defaults to **Miles (`mi`)** with instant switching to **Kilometers (`km`)** (stored canonically in meters in local SQLite).

## Running on macOS

```bash
cd "/Users/byfield97/Documents/Bicycle Mileage Tracker"
flutter run -d macos
```

Or build a standalone macOS `.app` bundle:

```bash
flutter build macos --release
open build/macos/Build/Products/Release/bicycle_mileage_tracker.app
```

### Enabling Native Apple iCloud Container (macOS + iOS)
To sync directly via Apple's native Ubiquity Container between signed macOS and iOS builds:
1. Open `macos/Runner.xcworkspace` (and `ios/Runner.xcworkspace`) in Xcode.
2. Under **Signing & Capabilities**, select your Apple Developer Team and click **+ Capability → iCloud**, enabling **iCloud Documents** with a shared container ID (e.g., `iCloud.com.bicycletracker.bicycleMileageTracker`).
3. Both macOS and iOS Swift bridges (`com.bicycletracker/icloud`) automatically detect and use the container!

### Enabling Google Drive Sync & Backups
1. In [Google Cloud Console](https://console.cloud.google.com/), enable **Google Drive API**.
2. Create an **OAuth 2.0 Client ID** with application type **Desktop app** (and add your Google email as a Test User on the OAuth consent screen).
3. In the app, open **Settings → Google Drive Sync & Backups → Configure Google OAuth**, paste your Client ID & Secret, and click **Sign in with Google**.

## Testing

```bash
flutter analyze
flutter test
```
