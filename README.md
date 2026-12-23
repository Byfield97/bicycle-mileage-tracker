<p align="center">
  <img src="assets/images/app_logo.png" width="112" height="112" alt="Bicycle Mileage Tracker Logo" />
</p>

<h1 align="center">Bicycle Mileage Tracker</h1>

<p align="center">
  A native <strong>macOS</strong> desktop application (architected for <strong>iOS &amp; Android</strong>) built with Flutter and local SQLite to track bicycle mileage, component wear, service logs, annual &amp; lifetime stats, BikeBar vector diagrams, Strava <code>.csv</code> imports, iCloud sync, and Google Drive backups.
</p>

<p align="center">
  <a href="https://github.com/Byfield97/bicycle-mileage-tracker/releases/latest">
    <strong>⬇ Download Latest macOS Release (v1.1.0)</strong>
  </a>
</p>

---

## Screenshots

### Garage Overview — Lifetime Odometer & Annual Mileage Chart
![Garage Overview and Annual Mileage Chart](docs/screenshots/01_dashboard.png)

### Workshop Maintenance Queue & BikeBar Vector Quiver Cards
![Workshop Maintenance Queue and BikeBar Quiver Cards](docs/screenshots/02_quiver_and_alerts.png)

### Bicycles, Interactive Workshop Diagram & Component Wear Tracking
![Bicycles, Interactive BikeBar Workshop Diagram, and Components](docs/screenshots/03_bicycles_components.png)

### Rides Log & Cyclocomputer Telemetry
![Rides Log and Telemetry Strip](docs/screenshots/04_rides_log.png)

### Strava CSV Import Wizard
![Strava CSV Import Wizard](docs/screenshots/05_strava_import.png)

---

## Features

- **BikeBar Icons, Cargo Companions & Interactive Workshop Diagrams:** All 6 vector bicycle styles ported 1:1 from [Mac-Bike-Bar](https://github.com/Byfield97/Mac-Bike-Bar) (**Classic**, **Road Bike**, **MTB**, **Long-Tail Cargo**, **Tarran T1 Pro**, and **Univega Gran Turismo**) plus 7 **Cargo & Companions** (**None**, **Dog**, **Cat**, **Dog & Cat**, **Kid**, **Groceries**, **Cargo Boxes**). Pick a style per bicycle and click live color-coded wear pins directly on each bike's interactive workshop diagram to inspect or service components.
- **Strava `.csv` Import Wizard:** Drag-and-drop or browse for Strava's `activities.csv` bulk export. Automatically filters cycling activities, resolves Strava's duplicate `Distance` columns (km vs meters), maps `Activity Gear` to existing or newly created bicycles, and deduplicates re-imports by `Activity ID`.
- **Annual & Overall Lifetime Mileage:** Interactive fleet-wide and per-bicycle year-by-year bar charts highlighting your peak season, climbing elevation (`↑`), average ride distance, and pre-logged baseline mileage.
- **Bicycles, Photos & Detailed Specs:** Separate **Year** (`1950–present`), **Brand**, **Model**, **Serial Number (S/N)**, and **Type** (including **Road**, **Gravel**, **Mountain**, **Cargo Bike**, **E-Cargo Bike**, **E-Bike**, **Touring**, **Commuter**, and more), sorted automatically by mileage ridden.
- **Component Wear & Workshop Maintenance:** Track total lifetime mileage and miles since last service per component with machined **Chainring Wear Gauges**, service histories, `Due Soon` (≥80%) and `Overdue` (≥100%) alerts, and atomic **Retire & Swap** replacement workflows.
- **iCloud Sync (macOS & Future iOS):** Deterministic bidirectional merge sync (`syncId` + `updatedAt` + deletion tombstones + bike photos). Works immediately on macOS via a persisted iCloud Drive folder bookmark in **Settings → iCloud Sync**, and upgrades automatically to Apple's native iCloud Ubiquity Container (`FileManager` + `NSFileCoordinator`) when signed with an Apple Developer Team.
- **Google Drive Sync & Cloud Backups:** Cross-platform bidirectional sync and timestamped cloud snapshots stored in Google Drive's private `appDataFolder` via OAuth 2.0.
- **Units, Local Backups & Reset:** Defaults to **Miles (`mi` / `ft`)** with instant switching to **Kilometers (`km` / `m`)**, local JSON export/restore, and a confirmation-gated **Delete All User Data** option in Settings.

---

## Installing the macOS App (v1.1.0)

1. Download **`Bicycle-Mileage-Tracker-v1.1.0-macOS.zip`** from the [Releases page](https://github.com/Byfield97/bicycle-mileage-tracker/releases).
2. Unzip and drag **`Bicycle Mileage Tracker.app`** into your `/Applications` folder.
3. Since this build is not notarized with a paid Apple Developer certificate, on first launch right-click **`Bicycle Mileage Tracker.app` → Open** (or allow it in **System Settings → Privacy & Security**).

---

## Building from Source

Requires **Flutter 3.50+**, **CocoaPods**, and **Xcode** on macOS.

```bash
git clone https://github.com/Byfield97/bicycle-mileage-tracker.git
cd bicycle-mileage-tracker
flutter pub get
dart run build_runner build

# Run in debug mode
flutter run -d macos

# Or build standalone Release .app into dist/Bicycle Mileage Tracker.app
./build_macos_app.sh
```

### Running Tests

```bash
flutter analyze
flutter test
```

### Optional Cloud Sync Setup

- **Native Apple iCloud Container (macOS + iOS):** Open `macos/Runner.xcworkspace` (and `ios/Runner.xcworkspace`) in Xcode, select your Apple Developer Team under **Signing & Capabilities**, and add **+ Capability → iCloud (iCloud Documents)** with a shared container ID. The native Swift bridge (`com.bicycletracker/icloud`) detects and uses it automatically.
- **Google Drive Sync & Backups:** Enable **Google Drive API** in [Google Cloud Console](https://console.cloud.google.com/), create an **OAuth 2.0 Desktop app** Client ID, add your account as a Test User, and enter the Client ID & Secret in **Settings → Google Drive Sync & Backups**.
