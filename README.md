<p align="center">
  <img src="assets/images/app_logo.png" width="112" height="112" alt="Bicycle Mileage Tracker Logo" />
</p>

<h1 align="center">Bicycle Mileage Tracker</h1>

<p align="center">
  A native <strong>macOS</strong> &amp; <strong>iOS</strong> workshop application built with Flutter and local SQLite to track bicycle mileage, component wear, service logs, annual &amp; lifetime stats, BikeBar vector diagrams, automated <strong>Strava</strong> &amp; <strong>Ride with GPS</strong> syncing, native maintenance alerts, iCloud sync, and Google Drive backups.
</p>

<p align="center">
  <a href="https://github.com/Byfield97/bicycle-mileage-tracker/releases/latest">
    <strong>⬇ Download Latest macOS Release (v1.2.2)</strong>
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

- **Native macOS Look & Feel + Adaptive iOS Layout:** Real macOS sidebar vibrancy (`NSVisualEffectView`), unified transparent title bar & toolbar, native macOS menu bar (**Settings… `⌘,`**, **File**, **View**, **Window** with `⌘1`–`⌘5`, `⌘N`, `⌘L`, `⇧⌘S`, `⌘I`, `⌘R`), System Settings-style grouped lists, automatic **Light & Dark Mode**, and an adaptive iOS frosted-glass layout for compact screens.
- **Custom App & Per-Bike Accent Colors:** Follow your macOS System Settings accent color or pick a custom app accent in **Settings → Appearance**. Assign each bicycle its own custom paint/accent color (12 presets or full HSL + `#RRGGBB` hex picker) to personalize its BikeBar diagram, Quiver card, badges, and per-bike mileage chart—synced automatically across devices.
- **Dynamic Bicycle App Icon:** Ships with an Apple-native bicycle app icon across macOS & iOS, plus live macOS Dock icon customization under **Settings → Appearance → App Icon**. Star any bicycle as your **Favorite Bike** to match the Dock icon's bicycle silhouette & cargo companion, and set the background to follow your **App Accent**, your **Favorite Bike's color**, or default **Apple Blue**.
- **Automated Strava & Ride with GPS (RWGPS) Import:** Pull new cycling activities directly from the **Strava API v3** (local `localhost` OAuth loopback + automatic token refresh) or **Ride with GPS API v1** (API Key + Auth Token or one-time credential exchange—password never stored) with zero intermediary servers. Supports scheduled background polling, optional default bike routing, and seamless deduplication against existing CSV imports.
- **Native Maintenance Alerts & App Icon Badge:** Built-in Apple `UNUserNotificationCenter` notifications fire once per service cycle whenever a ride pushes a component past its configurable **Due Soon** threshold (`75%`, `80%`, `85%`, or `90%`) or **Overdue** (`100%+`), paired with a live macOS Dock / iOS app icon alert badge.
- **BikeBar Icons, Cargo Companions & Interactive Workshop Diagrams:** All 6 vector bicycle styles ported 1:1 from [Mac-Bike-Bar](https://github.com/Byfield97/Mac-Bike-Bar) (**Classic**, **Road Bike**, **MTB**, **Long-Tail Cargo**, **Tarran T1 Pro**, and **Univega Gran Turismo**) plus 7 **Cargo & Companions** (**None**, **Dog**, **Cat**, **Dog & Cat**, **Kid**, **Groceries**, **Cargo Boxes**). Click live color-coded wear pins directly on each bike's interactive workshop diagram to inspect or service components.
- **Strava `.csv` Import Wizard:** Drag-and-drop or browse for Strava's `activities.csv` bulk export. Automatically filters cycling activities, resolves Strava's duplicate `Distance` columns (km vs meters), maps `Activity Gear` to existing or newly created bicycles, and deduplicates re-imports by `Activity ID`.
- **Annual & Overall Lifetime Mileage:** Interactive fleet-wide and per-bicycle year-by-year bar charts highlighting your peak season, climbing elevation (`↑`), average ride distance, and pre-logged baseline mileage.
- **Bicycles, Photos & Detailed Specs:** Separate **Year** (`1950–present`), **Brand**, **Model**, **Serial Number (S/N)**, and **Type** (including **Road**, **Gravel**, **Mountain**, **Cargo Bike**, **E-Cargo Bike**, **E-Bike**, **Touring**, **Commuter**, and more), sorted automatically by mileage ridden.
- **Component Wear, Starter Kits & Workshop Maintenance:** Populate a new bike in seconds with a bike-type-tailored **Starter Component Kit** (installing on Today or the bike's first ride date). Track total lifetime mileage and miles since last service per component with machined **Chainring Wear Gauges**, editable service histories with category quick-fill presets, customizable wear thresholds, mileage-preserving **Move Bike** component transfers, and atomic **Retire & Swap** replacement workflows.
- **Rides Log, Sorting & CSV Export:** Log manual rides with distance, elevation gain, and duration; sort rides by newest, longest, or most climbing; jump directly from any year in the Dashboard chart to that year's rides; and export filtered ride logs to `.csv`.
- **iCloud Sync (macOS & iOS):** Deterministic bidirectional merge sync (`syncId` + `updatedAt` + deletion tombstones + bike photos + custom bike accents). Works immediately on macOS via a persisted iCloud Drive folder bookmark in **Settings → Cloud Sync & Backups**, and upgrades automatically to Apple's native iCloud Ubiquity Container (`FileManager` + `NSFileCoordinator`) when signed with an Apple Developer Team.
- **Google Drive Sync & Cloud Backups:** Cross-platform bidirectional sync and timestamped cloud snapshots stored in Google Drive's private `appDataFolder` via OAuth 2.0.
- **Units, Local Backups & Reset:** Defaults to **Miles (`mi` / `ft`)** with instant switching to **Kilometers (`km` / `m`)**, local JSON export/restore, and a confirmation-gated **Delete All User Data** option in Settings.

---

## Installing the macOS App (v1.2.2)

1. Download **`Bicycle-Mileage-Tracker-v1.2.2-macOS.zip`** from the [Releases page](https://github.com/Byfield97/bicycle-mileage-tracker/releases).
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

### Optional Integrations Setup (Zero Hosted Backend)

- **Strava Auto-Import:** Create a free personal API application at [strava.com/settings/api](https://www.strava.com/settings/api) with **Authorization Callback Domain** set to `localhost`, then enter your Client ID & Client Secret in **Settings → Ride Auto-Import → Configure Strava API** and click **Connect with Strava**.
- **Ride with GPS (RWGPS) Auto-Import:** Create a free API client in your Ride with GPS account settings to get an **API Key**, then paste an **Auth Token** or use the one-time sign-in flow in **Settings → Ride Auto-Import → Connect Ride with GPS** (your password is never stored).
- **Native Apple iCloud Container (macOS + iOS):** Open `macos/Runner.xcworkspace` (and `ios/Runner.xcworkspace`) in Xcode, select your Apple Developer Team under **Signing & Capabilities**, and add **+ Capability → iCloud (iCloud Documents)** with a shared container ID. The native Swift bridge (`com.bicycletracker/icloud`) detects and uses it automatically.
- **Google Drive Sync & Backups:** Enable **Google Drive API** in [Google Cloud Console](https://console.cloud.google.com/), create an **OAuth 2.0 Desktop app** Client ID, add your account as a Test User, and enter the Client ID & Secret in **Settings → Cloud Sync & Backups → Google Drive**.
