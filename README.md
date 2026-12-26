<p align="center">
  <img src="assets/images/app_logo.png" width="112" height="112" alt="VeloTracker Logo" />
</p>

<h1 align="center">VeloTracker</h1>

<p align="center">
  A native <strong>macOS</strong> &amp; <strong>iOS</strong> bicycle mileage &amp; workshop maintenance application built with Flutter and local SQLite to track bicycle mileage, component wear, service logs, annual &amp; lifetime stats, BikeBar vector diagrams, dynamic macOS Dock icon customization, automated <strong>Strava</strong> &amp; <strong>Ride with GPS</strong> syncing, native maintenance alerts, iCloud sync, and Google Drive backups.
</p>

<p align="center">
  <a href="https://github.com/Byfield97/velotracker/releases/latest">
    <strong>⬇ Download Latest macOS Release (v1.2.4)</strong>
  </a>
</p>

---

## Screenshots

*Previews automatically match your GitHub Light or Dark theme.*

### Garage Overview — Lifetime Odometer & Annual Mileage Chart
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/01_dashboard.png">
  <source media="(prefers-color-scheme: light)" srcset="docs/screenshots/01_dashboard_light.png">
  <img alt="Garage Overview and Annual Mileage Chart" src="docs/screenshots/01_dashboard.png">
</picture>

### Workshop Maintenance Queue & BikeBar Vector Quiver Cards
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/02_quiver_and_alerts.png">
  <source media="(prefers-color-scheme: light)" srcset="docs/screenshots/02_quiver_and_alerts_light.png">
  <img alt="Workshop Maintenance Queue and BikeBar Quiver Cards" src="docs/screenshots/02_quiver_and_alerts.png">
</picture>

### Bicycles, Interactive Workshop Diagram & Component Wear Tracking
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/03_bicycles_components.png">
  <source media="(prefers-color-scheme: light)" srcset="docs/screenshots/03_bicycles_components_light.png">
  <img alt="Bicycles, Interactive BikeBar Workshop Diagram, and Components" src="docs/screenshots/03_bicycles_components.png">
</picture>

### Rides Log, Filtering, Sorting & Telemetry
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/04_rides_log.png">
  <source media="(prefers-color-scheme: light)" srcset="docs/screenshots/04_rides_log_light.png">
  <img alt="Rides Log and Telemetry Strip" src="docs/screenshots/04_rides_log.png">
</picture>

### Strava CSV Import Wizard
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/05_strava_import.png">
  <source media="(prefers-color-scheme: light)" srcset="docs/screenshots/05_strava_import_light.png">
  <img alt="Strava CSV Import Wizard" src="docs/screenshots/05_strava_import.png">
</picture>

### Settings — Custom Accent, Dynamic Bicycle App Icon & Ride Auto-Import
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/06_settings_appearance.png">
  <source media="(prefers-color-scheme: light)" srcset="docs/screenshots/06_settings_appearance_light.png">
  <img alt="Settings — Custom Accent, Dynamic Bicycle App Icon, and Ride Auto-Import" src="docs/screenshots/06_settings_appearance.png">
</picture>

---

## Features

- **Native macOS Look & Feel + Liquid Glass Controls:** Real macOS sidebar vibrancy (`NSVisualEffectView`), unified transparent title bar & toolbar, native macOS menu bar, translucent Liquid Glass pop-up dropdowns & action menus with frosted `BackdropFilter` popovers and keyboard navigation, gradual hover states in Light & Dark Mode, and an adaptive iOS frosted-glass layout for compact screens.
- **Custom App & Per-Bike Accent Colors:** Follow your macOS System Settings accent color or pick a custom app accent in **Settings → Appearance**. Assign each bicycle its own custom paint/accent color (12 presets or full HSL + `#RRGGBB` hex picker) to personalize its BikeBar diagram, Quiver card, badges, and per-bike mileage chart—synced automatically across devices.
- **Dynamic Bicycle App Icon:** Ships with an Apple-native bicycle app icon across macOS & iOS, plus live macOS Dock icon customization under **Settings → Appearance → App Icon**. Star any bicycle as your **Favorite Bike** to match the Dock icon's bicycle silhouette & cargo companion, and set the background to follow your **App Accent**, your **Favorite Bike's color**, or default **Apple Blue**.
- **BikeBar Synthesized Bicycle Bell Sounds:** All 6 synthesized bicycle bells ported 1:1 from [Mac-Bike-Bar](https://github.com/Byfield97/Mac-Bike-Bar) (*Bright Brass Ding*, *Titanium Ting-Ting*, *Trail Brass Clink-Clink*, *Cruiser Twin Ding-Dong*, *Electric Smart Chime*, and *Vintage 70s Steel Ding*) are mapped to their matching bicycle styles. Notifications automatically ring your **Favorite Bike's** bell, or pick & audition any custom bell (or **Silent**) under **Settings → Maintenance Alerts → Notification Bell Sound**.
- **Sidebar Notification Center & Lower-Right Liquid Glass Toasts:** Compact frosted lower-right boxed toast popups (pausing auto-dismiss on hover) paired with a sidebar **Notification Bell** popover listing active maintenance alerts and recent sync/app activity.
- **Automated Strava & Ride with GPS (RWGPS) Import:** Pull new cycling activities directly from the **Strava API v3** (local `localhost` OAuth loopback + automatic token refresh) or **Ride with GPS API v1** (API Key + Auth Token or one-time credential exchange—password never stored) with zero intermediary servers. Supports scheduled background polling, optional default bike routing, and seamless deduplication against existing CSV imports.
- **Native Maintenance Alerts & App Icon Badge:** Built-in Apple `UNUserNotificationCenter` notifications fire once per service cycle whenever a ride pushes a component past its configurable **Due Soon** threshold (`75%`, `80%`, `85%`, or `90%`) or **Overdue** (`100%+`), paired with a live macOS Dock / iOS app icon alert badge and your BikeBar bell sound.
- **BikeBar Icons, Cargo Companions & Interactive Workshop Diagrams:** All 6 vector bicycle styles ported 1:1 from [Mac-Bike-Bar](https://github.com/Byfield97/Mac-Bike-Bar) (**Classic**, **Road Bike**, **MTB**, **Long-Tail Cargo**, **Tarran T1 Pro**, and **Univega Gran Turismo**) plus 7 **Cargo & Companions** (**None**, **Dog**, **Cat**, **Dog & Cat**, **Kid**, **Groceries**, **Cargo Boxes**). Click live color-coded wear pins directly on each bike's interactive workshop diagram to inspect or service components.
- **Strava `.csv` Import Wizard:** Drag-and-drop or browse for Strava's `activities.csv` bulk export. Automatically filters cycling activities, resolves Strava's duplicate `Distance` columns (km vs meters), maps `Activity Gear` to existing or newly created bicycles, and deduplicates re-imports by `Activity ID`.
- **Annual & Overall Lifetime Mileage:** Interactive fleet-wide and per-bicycle year-by-year bar charts highlighting your peak season, climbing elevation (`↑`), average ride distance, pre-logged baseline mileage, and one-click jump into that year's rides.
- **Bicycles, Photos & Detailed Specs:** Separate **Year** (`1950–present`), **Brand**, **Model**, **Serial Number (S/N)**, and **Type** (including **Road**, **Gravel**, **Mountain**, **Cargo Bike**, **E-Cargo Bike**, **E-Bike**, **Touring**, **Commuter**, and more), sorted automatically by mileage ridden.
- **Component Wear, Starter Kits & Workshop Maintenance:** Populate a new bike in seconds with a bike-type-tailored **Starter Component Kit** (installing on Today or the bike's first ride date). Track total lifetime mileage and miles since last service per component with machined **Chainring Wear Gauges**, editable service histories with category quick-fill presets, customizable wear thresholds, mileage-preserving **Move Bike** component transfers, and atomic **Retire & Swap** replacement workflows.
- **Rides Log, Sorting & CSV Export:** Log manual rides with distance, elevation gain, and duration; filter by bicycle, year, or source (`Strava`, `RWGPS`, `Manual`); sort by newest, longest, or most climbing; and export filtered ride logs to `.csv`.
- **iCloud Sync & Google Drive Backups:** Deterministic bidirectional merge sync (`syncId` + `updatedAt` + deletion tombstones + bike photos + custom bike accents) via macOS iCloud Drive / Apple iCloud Ubiquity Container and Google Drive's private `appDataFolder`, plus local JSON export/restore and a confirmation-gated **Delete All User Data** option.

---

## Installing the macOS App (v1.2.4)

1. Download **`VeloTracker-v1.2.4-macOS.zip`** from the [Releases page](https://github.com/Byfield97/velotracker/releases/latest).
2. Unzip the archive and drag **`VeloTracker.app`** into your `/Applications` folder.
3. Because this release is not notarized with a paid Apple Developer certificate, on first launch **right-click `VeloTracker.app` → Open** (or click **Open Anyway** in **System Settings → Privacy & Security**).

---

## Getting Started & Usage Guide

### 1. Set Up Your Bicycles & Starter Component Kits
1. Click **+ Add Bicycle** (or press `⌘N`) to enter your bike's **Year**, **Brand**, **Model**, **Serial Number**, **Type**, and optional starting baseline mileage.
2. Choose a **BikeBar Icon Style** (plus a **Cargo Companion** for cargo bikes), upload a bike photo, and pick a **Custom Accent Color** to match your bike's paint job.
3. Open your new bike under **Bicycles** and click **Starter Kit** to add a curated set of wear parts (chain, cassette, tires, brake pads, sealant, suspension, etc.) tailored to your bike type—installed either **Today** or backdated to your bike's **First Ride**.

### 2. Import or Sync Your Rides
- **Strava Bulk Export (`activities.csv`):** Open **Import CSV** (`⌘I`), drag-and-drop your `activities.csv` file from Strava's archive download, map any new `Activity Gear` names to bicycles, and commit. Re-importing later automatically skips duplicate activities.
- **Automatic Strava Sync (API v3):** Go to **Settings → Ride Auto-Import → Configure Strava API**, enter your personal Strava Client ID & Secret, and click **Connect with Strava**. Use **Sync Strava Now** or choose a background polling interval (`15 min`, `30 min`, `1 hr`, `4 hr`, `Daily`).
- **Automatic Ride with GPS Sync (API v1):** Go to **Settings → Ride Auto-Import → Connect Ride with GPS**, enter your RWGPS API Key, and either paste an Auth Token or sign in once to fetch a token (your password is never saved).
- **Manual Rides & CSV Export:** Press `⌘L` from anywhere to log a manual ride with distance, elevation, and moving time. Filter and export your ride log to `.csv` from **Rides → Export CSV**.

### 3. Track Wear, Log Service & Transfer Parts
- **Workshop Diagram Pins:** In **Bicycles**, click any color-coded pin on the bike diagram to inspect that component, view its full service history, or log maintenance.
- **Log Service (`⇧⌘S`):** Record maintenance with one-click category presets (e.g., *Wax / lube chain*, *Replace brake pads*, *Refresh tubeless sealant*) and reset the component's service-interval wear counter.
- **Move Bike & Retire/Swap:** Open **Details & History** on any component to **Move Bike** (transfers the part to another bicycle while preserving its exact mileage earned on the previous bike) or **Retire & Swap** (retires the worn part and installs its replacement in one atomic step).
- **Maintenance Alerts:** Enable native macOS/iOS notifications and the live Dock icon alert badge under **Settings → Maintenance Alerts**, and tune your **Due Soon** warning threshold (`75%`–`90%`).

### 4. Customize the App Accent, Dynamic macOS Dock Icon & BikeBar Bell Sounds
- **App Accent Color:** Under **Settings → Appearance**, follow your macOS System Settings accent color or pick a custom swatch / hex color.
- **Dynamic Bicycle App Icon:** Star any bike in **Bicycles** (or select it in **Settings → Appearance → App Icon → Favorite Bike**). Choose whether the live macOS Dock icon displays your **Favorite Bike** silhouette & companion or the **Default Road** bike, and whether the icon background matches your **App Accent**, **Bike Color**, or default **Apple Blue**. *(Note: macOS displays the bundled static blue Road Bike icon in Finder when quit and updates the Dock & Cmd-Tab icon live whenever the app is running.)*
- **BikeBar Notification Bell Sound:** By default, VeloTracker rings your starred **Favorite Bike's** synthesized BikeBar bell for maintenance alerts and in-app notifications. To override it, open **Settings → Maintenance Alerts → Notification Bell Sound**, choose any of the 6 BikeBar bells (or **Silent**), and click **Test Bell**—or audition a bike's bell directly from **Add/Edit Bicycle** or its `⋮` **Ring Bell** menu.
- **Notification Center:** Click the **bell icon** at the top of the sidebar anytime to inspect active maintenance alerts or review recent sync & app activity.

### 5. Cloud Sync & Backups
- **iCloud Drive Sync:** Under **Settings → Cloud Sync & Backups**, select your iCloud Drive folder once (stored via a macOS security-scoped bookmark) and click **Sync Now**—or enable **Auto-sync on app launch** to keep Macs in sync automatically.
- **Google Drive Sync & Backups:** Enter your Google OAuth Desktop Client ID & Secret in **Settings → Cloud Sync & Backups → Google Drive**, sign in, and sync or manage timestamped cloud snapshots stored in your private `appDataFolder`.
- **Local JSON Backup:** Export or restore a portable JSON snapshot of your entire garage anytime under **Settings → Local Data & Backup**.

### macOS Keyboard Shortcuts

| Shortcut | Action |
| --- | --- |
| `⌘1` – `⌘5` | Switch between **Dashboard**, **Bicycles**, **Rides**, **Import CSV**, and **Settings** |
| `⌘,` | Open **Settings** |
| `⌘N` | Add a new **Bicycle** |
| `⌘L` | **Log Manual Ride** |
| `⇧⌘S` | Quick **Log Component Service** |
| `⌘I` | Jump to **Import Strava CSV** |
| `⌘R` | **Sync Now** (Strava, RWGPS & connected cloud backends) |

---

## Optional API & Cloud Setup (Zero Hosted Backend)

- **Strava Auto-Import:** Create a free personal API application at [strava.com/settings/api](https://www.strava.com/settings/api) with **Authorization Callback Domain** set to `localhost`, then enter your Client ID & Client Secret in **Settings → Ride Auto-Import → Configure Strava API** and click **Connect with Strava**.
- **Ride with GPS (RWGPS) Auto-Import:** Create a free API client in your Ride with GPS account settings to get an **API Key**, then paste an **Auth Token** or use the one-time sign-in flow in **Settings → Ride Auto-Import → Connect Ride with GPS** (your password is never stored).
- **Native Apple iCloud Container (macOS + iOS):** Open `macos/Runner.xcworkspace` (and `ios/Runner.xcworkspace`) in Xcode, select your Apple Developer Team under **Signing & Capabilities**, and add **+ Capability → iCloud (iCloud Documents)** with a shared container ID. The native Swift bridge (`com.bicycletracker/icloud`) detects and uses it automatically.
- **Google Drive Sync & Backups:** Enable **Google Drive API** in [Google Cloud Console](https://console.cloud.google.com/), create an **OAuth 2.0 Desktop app** Client ID, add your account as a Test User, and enter the Client ID & Secret in **Settings → Cloud Sync & Backups → Google Drive**.

---

## Building from Source

Requires **Flutter 3.50+**, **CocoaPods**, and **Xcode** on macOS.

```bash
git clone https://github.com/Byfield97/velotracker.git
cd velotracker
flutter pub get
dart run build_runner build

# Run in debug mode
flutter run -d macos

# Or build standalone Release .app into dist/VeloTracker.app
./build_macos_app.sh
```

### Running Tests

```bash
flutter analyze
flutter test
```
