# Flight Tracker

An offline-first, cross-platform Flutter flight tracker (**iOS, Android, and Web**) inspired by Flighty's airport departure-board visual language.

> **Multi-user & Privacy First:** The app launches clean with zero bundled personal data. Flights are loaded only at runtime via manual entry, notes/JSON/SQLite dump import, linked feed import, or upcoming Google Drive `appDataFolder` sync. Generic sample flights are strictly opt-in via Demo Mode.

## Highlights

- **15-State Smart Flight Engine:** Context-aware departure-board cards that automatically adapt across Pre-Flight, Airport & Boarding, Airborne, Post-Flight, and Disruption phases with tabular numerals (`FontFeature.tabularFigures()`) and Green/Amber/Red severity pills.
- **Interactive Great-Circle Map & Dead-Reckoning Telemetry:** Spherical Haversine / SLERP route arcs and offline in-flight position/ETA interpolation rendered on keyless Esri World Dark Gray Canvas tiles (`flutter_map`).
- **Adaptive Cross-Platform Layout:** Full-bleed map behind a draggable bottom sheet on mobile; 380px fixed dashboard sidebar paired with an interactive map canvas on desktop and web.
- **Offline-First Local Persistence (Drift):** Native SQLite on mobile/desktop and SQLite WASM (`sqlite3.wasm` + IndexedDB/OPFS) on web, storing flights, airports, soft-delete tombstones, LWW vector timestamps, and lightweight UI state atomically.
- **Portable Import & Export:** Supports freeform flight notes, canonical JSON (`flighty_backup_v1.json`), SQLite text dumps (`.sql`), binary SQLite databases (`.sqlite` / `.db`), and linked Google Docs feeds.
- **Multi-Language Support (i18n):** Built with Flutter `gen-l10n` ARB catalogs (`lib/l10n/app_en.arb`, `lib/l10n/app_es.arb`) supporting **English** and **Español** (with a persisted System / English / Español switcher ready for additional locales).
- **Travel Passport & Stats Logbook (M12):** Cumulative miles/km, Earth circumnavigations, Moon distance progress, flight time, longest/shortest flights, top hub & route, yearly mileage bars, airport stamp badges, airline/aircraft breakdowns, and 1-tap summary copy.
- **Native Live Flight Telemetry (M10 & M11):** Opt-in lock-screen telemetry bridge (`MethodChannel`) driving **Android Foreground Service ongoing notifications** (`FlightLiveNotificationService`) and **iOS ActivityKit Live Activities & Dynamic Island** (`FlightActivityAttributes`, `LiveActivityManager`, `FlightLiveActivityWidget`), plus an interactive lock-screen preview on Web.
- **Online Flight Enrichment & Aviation Weather (Phase 5, M13–M14):** Keyless Open-Meteo origin/destination weather (temp, wind, visibility, VFR/MVFR/IFR, route tailwind/headwind, and delay risk), keyless OpenSky Network ADS-B telemetry lookup, and optional user-configured AviationStack API enrichment.

## Tech Stack

- **Framework:** Flutter (iOS, Android, Web)
- **State Management:** Riverpod (`flutter_riverpod`)
- **Local Database:** Drift (`drift`, `drift_flutter`, `sqlite3`, Web WASM worker)
- **Map:** `flutter_map` + `latlong2` (Esri World Dark Gray Canvas)
- **Cloud Sync (Phase 3 — Opt-in):** `google_sign_in`, `googleapis` (`drive.appdata`), `flutter_secure_storage` (disabled by default; user-saved preference with enable, disable, and clear cloud backup controls)

## Getting Started

```bash
# Install dependencies
flutter pub get

# Run unit & widget tests
flutter test

# Run locally on Web
flutter run -d web-server --web-port 8080

# Or run on a connected Android / iOS device
flutter run
```

## Roadmap & Design Docs

See the full architecture, 15-state UX matrix, and persistence specification in:
- [docs/flighty_app_blueprint.md](docs/flighty_app_blueprint.md)
- [docs/persistence_design_doc.md](docs/persistence_design_doc.md)

### Milestone Status

- **Phase 1 — Core Models & Offline DB (M1–M3):** Done
- **Phase 2 — Flighty UI & 15-State Smart Engine (M4–M6):** Done
- **Local Persistence & SQLite Dump Import/Export:** Done
- **Phase 3 — Auth & Google Drive `appDataFolder` Sync (M7–M9):** Done *(opt-in user preference: enable / disable / clear cloud backup)*
- **Phase 4 — Platform Polish (Live Activities, Android Notifications, Passport Logbook, M10–M12):** Done
- **Phase 5 — Online Flight Enrichment & Aviation Weather (M13–M14):** Done
