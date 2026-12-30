# Flighty App UI/UX Architecture & Flutter Implementation Blueprint

> Product design analysis, 15-state dynamic UX engine, and cross-platform Flutter implementation plan (**iOS, Android, Web**) with Google Drive `appDataFolder` sync.
>
> **Core Stack:** `Flutter 3.x` · `Riverpod` · `Drift (SQLite / IndexedDB WASM)` · `Google Drive API v3 (drive.appdata)`

---

## Table of Contents

1. [UI/UX & Visual Language Breakdown](#1-uiux--visual-language-breakdown)
2. [The 15 Context-Aware Smart States](#2-the-15-context-aware-smart-states)
3. [Flutter Cross-Platform Architecture (iOS, Android, Web)](#3-flutter-cross-platform-architecture-ios-android-web)
4. [Auth & Google Drive Sync Engine](#4-auth--google-drive-sync-engine)
5. [Build Roadmap & Milestones](#5-build-roadmap--milestones)

---

## 1. UI/UX & Visual Language Breakdown

Flighty translates fifty years of high-contrast airport departure boards into a calm, glanceable mobile interface. Its visual language prioritizes immediate legibility through strict typography and telemetry color-coding.

### Core Visual Pillars

1. **Airport Departure Board Metaphor**
   - High-contrast tabular typography, bold IATA codes (`SFO`, `LHR`), and monochrome high-frequency updates.
   - Reduces mental math by converting raw timestamps into relative countdowns (e.g., `Boarding in 25m`, `4h 20m left`).
2. **"Pack, Wrap & Color" Data Hierarchy**
   - Information is packed into tight visual groups, wrapped in context pills, and color-coded by operational severity:
     - **Green** — On-Time / Active / Ready (`On-Time`, `Check-In Open`, `Gate Assigned`, `Boarding Now`, `In-Flight`, `Landed`, `Baggage Ready`)
     - **Amber** — Scheduled / Warning / Gate Change / Archival (`Scheduled`, `Inbound En Route`, `Arrived`)
     - **Red** — Canceled / Severe Delay / Tight Connection (`Tight Connection`, `Delayed 1h 45m`, `Canceled`)
3. **Spatial Split-Screen Canvas**
   - Top 50% renders dynamic great-circle map telemetry or inbound aircraft tracking.
   - Bottom sheet presents draggable context-aware cards with dynamic step detail.

### UI Design Specification Matrix

| UI Component | Visual & Typographic Rule | Behavioral Intent |
| --- | --- | --- |
| **Tabular Numerals** | `FontFeature.tabularFigures()` (`tabular-nums`) with fixed-width monospace fonts for gate numbers, countdown timers, and flight numbers. | Prevents layout jitter during high-frequency live updates (countdown seconds, live altitude telemetry). |
| **Passport & Stats Gamification** | Vector passport map view with cumulative miles, airport logbook badges, and aircraft type breakdowns. | Drives long-term user retention and post-flight archival engagement. |
| **Inbound Aircraft Tracking** | Secondary telemetry badge showing tail number status (e.g., `"Tail N784BA 45m away"`). | Eliminates surprise delay announcements by tracking the incoming plane 2–4 hours prior to departure. |
| **Offline Dead-Reckoning Engine** | Interpolates speed, altitude, and distance along great-circle arcs when off-grid in-flight. | Ensures flight progress bar keeps moving even without cellular signal or satellite Wi-Fi. |

---

## 2. The 15 Context-Aware Smart States

Flighty mutates its core card structure across **15 distinct operational phases** spanning pre-flight, airport boarding, airborne navigation, post-flight arrival, and disruptions.

### Full 15-State Behavioral Taxonomy & Card Adaptations

| # | Category | Phase Name | Primary Status Pill | Severity Color | Primary Action / Focus Data | Example Card Telemetry (`BA 286`, `SFO → LHR`) | Key UI Adaptation |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Pre-Flight | **Far Out (>24h)** | `Scheduled` | Amber | Countdown in Days, Route Weather Forecast | Gate: `TBD` · Status: `In 3 Days` · Extra: `Route Weather: Clear` | Gate & terminal hidden. Displays countdown in days, weather forecast, and schedule lock. Map shows static origin/destination arc. |
| 2 | Pre-Flight | **Check-In Window** | `Check-In Open` | Green | 24h Countdown, Direct Airline Check-in Deep Link | Gate: `TBD` · Status: `23h 45m left` · Extra: `Check-in Deep Link` | Highlights airline check-in CTA button and passport validation. |
| 3 | Pre-Flight | **Head to Airport** | `On-Time` | Green | Airport Traffic ETA, Terminal & TSA Wait Time | Gate: `Intl T A` · Status: `Leave by 4:15 PM` · Extra: `Traffic: 42 mins` | Switches primary metric to TSA wait times and airport drive ETA. |
| 4 | Pre-Flight | **Inbound Aircraft Tracking** | `Inbound En Route` | Amber | Incoming Tail Location, Delay Risk Percentage | Gate: `A12` · Status: `Departs 7:30 PM` · Extra: `Tail N784BA 45m away` | Tracks incoming aircraft tail position to predict delays ahead of ATC/airline announcements. |
| 5 | Airport & Boarding | **At Gate** | `Gate Assigned` | Green | Gate Number, Zone Boarding Order, Departure Time | Gate: `Gate A12` · Status: `Boarding in 25m` · Extra: `Zone 2` | Large tabular display of Gate (`Gate A12`) and boarding zone badge. |
| 6 | Airport & Boarding | **Boarding Active** | `Boarding Now` | Green | Boarding Group Countdown, Pass Barcode Quick Access | Gate: `Gate A12` · Status: `Ends in 12m` · Extra: `Group 2 Active` | One-tap boarding pass barcode button surfaces at top sheet level. |
| 7 | Airport & Boarding | **Taxiing & Departure** | `Taxiing` | Green | Runway Queue Position, Actual Pushback Time | Gate: `Dep. 7:34 PM` · Status: `Runway Queue #3` · Extra: `Est Takeoff 7:42 PM` | Renders runway queue position and live taxi vector on map. |
| 8 | Airborne | **Airborne Climb** | `In-Flight` | Green | Current Altitude (ft), Groundspeed (mph) | Gate: `Alt 18,500 ft` · Status: `Spd 420 mph` · Extra: `Climbing to FL380` | Telemetry strip switches to live altitude, groundspeed, and rate of climb. |
| 9 | Airborne | **In-Flight Cruising** | `In-Flight` | Green | ETA at Destination, Offline Dead-Reckoning Progress Bar | Gate: `Alt 38,000 ft` · Status: `4h 20m left` · Extra: `Dead-Reckoning Active` | Uses offline great-circle interpolation to advance flight arc without Wi-Fi. |
| 10 | Airborne | **Descent & Approach** | `Descending` | Green | Local Arrival Weather, Expected Runway Touchdown | Gate: `Alt 12,000 ft` · Status: `Land in 18m` · Extra: `LHR Weather 14°C` | Preloads arrival airport terminal map, local weather, and runway touchdown ETA. |
| 11 | Post-Flight | **Landed & Taxi to Gate** | `Landed` | Green | Arrival Gate Assignment, On-Time Score | Gate: `Arr Gate 5B` · Status: `On-Time +4m` · Extra: `Taxi to Terminal 5` | Displays arrival gate assignment and on-time score breakdown. |
| 12 | Post-Flight | **Connection Assistant** | `Tight Connection` | Red | Connecting Flight Gate, Terminal Walking Path & Time | Gate: `Gate 22B (T3)` · Status: `38m to Boarding` · Extra: `Walk Time 14m` | Renders step-by-step terminal transfer path and tight connection warning. |
| 13 | Post-Flight | **Baggage Claim** | `Baggage Ready` | Green | Baggage Carousel Belt Number, Claim Status | Gate: `Belt 8` · Status: `Bags Arriving` · Extra: `Terminal 5 Claim` | Displays baggage belt number in bold high-contrast tabular typography. |
| 14 | Post-Flight | **Trip Completed** | `Arrived` | Amber | Flight Summary Log, Mileage Credit Logbook Prompt | Gate: `5,367 Miles` · Status: `Logged to Passport` · Extra: `A350-1000 Tail` | Logs flight miles, aircraft type, and updates vector passport statistics. |
| 15 | Disruption | **Delay / Cancellation** | `Delayed 1h 45m` | Red | Reason (ATC/Weather), Rebooking Options, Rights Checklist | Gate: `Est 9:15 PM` · Status: `ATC Flow Control` · Extra: `Rebook Available` | Highlights exact cause of delay, passenger rights checklist, and rebooking options. |

---

## 3. Flutter Cross-Platform Architecture (iOS, Android, Web)

An offline-first layered architecture utilizing **Riverpod** for reactive state management, **Drift (SQLite)** for cross-platform local persistence, adaptive responsive layouts, and native platform extensions.

### System Architecture Diagram

```mermaid
flowchart TD
    UI["Flutter UI Widgets\n(FlightCard / SplitPane)"] --> RP["Riverpod Providers\n(15-State UX Engine)"]
    RP --> REPO["Storage Repository\n(StorageProvider Interface)"]

    RP --> DRIFT["Drift DB (SQLite)\nIndexedDB WASM on Web"]
    REPO --> GDRIVE["Google Drive Provider\ndrive.appdata Scope"]

    subgraph PlatformExtensions["Platform Extensions"]
        IOS["iOS Live Activities Widget"]
        AND["Android Ongoing Notification"]
        WEB["Web Adaptive Split-Pane"]
    end

    UI -.-> IOS
    UI -.-> AND
    UI -.-> WEB
```

### Core Technical Strategies

1. **Offline-First Database (Drift)**
   - Uses `drift` (built on SQLite) for iOS and Android, paired with `drift/wasm` (IndexedDB backend) for Web.
   - All state mutations write to local storage first, emitting reactive streams to Riverpod providers for zero-latency UI updates.
2. **Adaptive Responsive Layouts**
   - Uses `LayoutBuilder` to switch layouts dynamically:
     - **Compact Mobile:** Draggable bottom sheet layered over a 100% map canvas.
     - **Desktop & Web:** 380px fixed left dashboard sidebar paired with a 60%+ right interactive map pane.
3. **Live Activities & Dynamic Island**
   - Integrates the `live_activities` Flutter plugin for iOS 16.1+ ActivityKit lock-screen widgets and Dynamic Island flight countdowns.
   - Mirrored on Android via Foreground Service ongoing notifications displaying live telemetry cards.
4. **Great-Circle Progress Interpolation**
   - Computes spherical great-circle distance and intermediate waypoints using Haversine / spherical linear interpolation (SLERP) formulas.
   - When offline in-flight, interpolates aircraft position, distance remaining, and ETA along the great-circle arc using scheduled/actual departure, cruising speed, and elapsed time.

### Project Directory Structure

```text
lib/
├── main.dart
├── app/
│   ├── app.dart                      # Root MaterialApp, adaptive shell, router
│   └── theme/                        # Flighty typography, tabular styles, semantic colors
├── core/
│   ├── constants/                    # Aviation & Earth math constants
│   ├── math/                         # Haversine great-circle & dead-reckoning engine
│   └── utils/                        # Countdown & formatting helpers
├── domain/
│   ├── models/                       # Core immutable Dart domain models
│   │   ├── aircraft.dart
│   │   ├── airport.dart
│   │   ├── flight.dart
│   │   ├── models.dart
│   │   ├── operational_status.dart
│   │   ├── sync_models.dart
│   │   └── telemetry.dart
│   └── repositories/
│       └── storage_provider.dart     # Abstract cloud backup/sync contract
├── data/
│   ├── local/                        # Drift SQLite/WASM schema, tables, DAOs
│   └── remote/                       # Google Drive appDataFolder sync provider
└── features/
    ├── flights/                      # 15-state UX engine, FlightCard, adaptive split view
    ├── map/                          # Great-circle route & live aircraft map layer
    ├── passport/                     # Cumulative mileage, airport badges, aircraft logbook
    └── sync/                         # OAuth2 sign-in & sync status UI/controllers
```

---

## 4. Auth & Google Drive Sync Engine

To back up and sync flight records across devices without operating a custom backend database, the app uses Google Drive OAuth2 integration targeting the isolated hidden `appDataFolder`.

### OAuth2 Scope & Packages

- **Packages:** `google_sign_in`, `googleapis` (`googleapis/drive/v3.dart`), `flutter_secure_storage`
- **OAuth2 Scope:** `https://www.googleapis.com/auth/drive.appdata`
  - Restricts access exclusively to the hidden app-specific container (`appDataFolder`) on the user's Google Drive, keeping user Drive files untouched and private.

### 3-Step Sync Lifecycle

1. **Silent Sign-In & Token Auth**
   - Attempts silent Google OAuth sign-in on app launch, securely caching tokens via `flutter_secure_storage`.
2. **AppFolder Serialization**
   - Serializes the local SQLite flight logbook into a versioned JSON payload (`flighty_backup_v1.json` / `flighty_logbook.json`) stored in `parents: ['appDataFolder']`.
3. **Conflict Resolution Strategy**
   - Uses **Last-Write-Wins (LWW)** backed by record-level vector timestamps (`modifiedAtUtc`, `deviceId`, `revision`) and soft-delete tombstones (`isDeleted`) so edits across iOS, Android, and Web merge deterministically without data loss.

### Modular Abstract `StorageProvider` Specification

```dart
// Abstract Storage Provider Contract
abstract class StorageProvider {
  Future<void> initialize();
  Future<bool> authenticate();
  Future<void> uploadBackup(List<FlightRecord> flights);
  Future<List<FlightRecord>> downloadBackup();
  Stream<SyncStatus> get syncStateStream;
}

// Extensible Implementation
class GoogleDriveStorageProvider implements StorageProvider {
  static const _appDataScope =
      'https://www.googleapis.com/auth/drive.appdata';

  // Backs up into hidden appDataFolder
  @override
  Future<void> uploadBackup(List<FlightRecord> flights) async {
    final file = drive.File()
      ..name = 'flighty_logbook.json'
      ..parents = ['appDataFolder'];
    // Upload stream logic...
  }
}
```

---

## 5. Build Roadmap & Milestones

### Phase 1: Core Models & Offline DB (Milestones 1–3)

- [x] **M1: Dart Domain Models** — Define `Flight`, `Airport`, `Aircraft`, `Telemetry`, `OperationalStatus` (including all 15 `FlightPhase` states), and `SyncModels` / `StorageProvider` contract.
- [x] **M2: Drift SQLite Database Setup** — Configure cross-platform SQLite schema for Mobile (`drift`) and IndexedDB WASM web worker (`drift/wasm`).
- [x] **M3: Haversine Great-Circle Engine** — Implement offline dead-reckoning flight progress interpolation math.

### Phase 2: Flighty UI & Smart State Engine (Milestones 4–6)

- [x] **M4: 15-State Behavioral State Machine** — Build Riverpod state notifier to compute context-aware card mutations automatically from schedule, telemetry, and disruption inputs.
- [x] **M5: Departure Board `FlightCard` Widget** — Build airport-signage styled `FlightCard` with tabular numerals and green/amber/red status pills.
- [x] **M6: Adaptive Responsive Split-View** — Implement `LayoutBuilder` bottom sheet on Mobile vs. 380px split dashboard pane on Desktop/Web.

### Phase 3: Auth & Google Drive Sync (Milestones 7–9)

- [x] **M7: Modular `StorageProvider` Abstract API** — Architect repository pattern separating UI and domain from cloud storage implementations.
- [x] **M8: Google Drive `appDataFolder` Provider** — Implement silent OAuth2 sign-in and JSON backup sync to the hidden `appDataFolder` container (opt-in user preference with disable & clear controls).
- [x] **M9: Conflict Resolution Engine** — Write Last-Write-Wins vector timestamp merge logic for multi-device sync.

### Phase 4: Platform Polish & Extensions (Milestones 10–12)

- [x] **M10: iOS Live Activities & Dynamic Island** — Configure ActivityKit extension channels (`FlightActivityAttributes`, `LiveActivityManager`, `FlightLiveActivityWidget`, `NSSupportsLiveActivities`) for lock-screen flight timers.
- [x] **M11: Android Ongoing Notifications** — Implement Foreground Service ongoing notification telemetry cards (`FlightLiveNotificationService` + MethodChannel bridge).
- [x] **M12: Passport & Travel Stats Logbook** — Build cumulative mileage summaries, Earth/Moon milestones, airport stamp badges, airline/aircraft breakdowns, and yearly mileage log.

### Phase 5 (Future): Online Flight Enrichment & Weather Intelligence

- [x] **M13: Live Flight Lookup & Enrichment** — When a user-entered flight includes a clear flight identifier (airline + flight number) and departure date/time, enrich flight details online (keyless OpenSky ADS-B live telemetry, optional user-configured AviationStack API key for actual times/aircraft/tail/gate/baggage, plus offline fleet/schedule fallback).
- [x] **M14: Aviation Weather & Inferred Route Intelligence** — Fetch keyless origin/destination weather (Open-Meteo temps, wind speed/direction, visibility, VFR/MVFR/IFR category), estimated along-track tailwind/headwind, and inferred weather delay risk.
