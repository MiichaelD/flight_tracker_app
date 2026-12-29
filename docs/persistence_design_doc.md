# Flight Tracker — Cross-Platform Persistence & Data Format Design Doc

> **Status:** Proposed (Decision Ready)  
> **Scope:** Local persistence across **iOS, Android, Desktop, and Web**, lightweight UI state storage, canonical schemas (SQLite + JSON), and **SQLite dump import/export**.  
> **Guiding Principle:** Strict **User Data Separation** — the app ships with zero personal flight data; every user's flights, notes, preferences, and linked feed URLs are stored locally on their device/browser (and later synced via their own Google Drive `appDataFolder` in Phase 3).

---

## 1. Knowledge Section: Core Concepts & Web Storage Tradeoffs

### 1.1 What is Drift and what are its benefits?

**Drift** (formerly `moor`) is a reactive persistence library for Dart & Flutter built directly on top of **SQLite**.

Key benefits for `flight_tracker`:
1. **Compile-time SQL & type safety:** Tables are declared in Dart ([tables.dart](../lib/data/local/database/tables.dart)), and `drift_dev` generates strongly-typed row classes (`FlightRow`, `AirportRow`), insert/update companions, and queries. Schema or column typos fail at compile time instead of crashing in production.
2. **Reactive Streams (`watch()`):** Every query can return a `Stream<List<T>>` that automatically re-emits whenever an `INSERT`, `UPDATE`, or `DELETE` touches the underlying table—plugging directly into Riverpod `StreamProvider`s for zero-boilerplate UI updates.
3. **True cross-platform parity:** The exact same Dart tables, indexes, transactions, and migrations run on:
   - **Android / iOS / Desktop:** Native C `sqlite3` via Dart FFI (stored as `flight_tracker.sqlite` in the app's documents directory).
   - **Web:** SQLite compiled to WebAssembly (`sqlite3.wasm`) backed by browser storage.
4. **Real relational queries & aggregations:** Date-range slicing (`WHERE scheduled_departure_utc BETWEEN ? AND ?`), Passport stats (`SUM(distance_miles)`), foreign keys (`PRAGMA foreign_keys = ON`), and atomic multi-table transactions (`airports` + `flights`).
5. **Fast headless unit tests:** `AppDatabase.forTesting(NativeDatabase.memory())` tests real SQLite behavior in milliseconds with zero platform mocking.

---

### 1.2 What are "Soft Delete Tombstones" and "LWW Merge"?

Because `flight_tracker` is **offline-first** and syncs across devices using a flat file in Google Drive (`appDataFolder`) instead of a custom backend server, two classic distributed-systems problems arise:

#### Soft Delete Tombstone (`is_deleted = true`)
- **The problem (Zombie Resurrection):** Suppose your Android phone and Mac browser both hold Flight `A`. You go offline on your phone and **hard-delete** (`DELETE FROM flights WHERE id = 'A'`) Flight `A`. Later, your phone syncs with Google Drive, which still contains Flight `A` from your Mac. Because the phone no longer has *any* record of `A`, it cannot distinguish *"I intentionally deleted `A`"* from *"My Mac added a brand-new flight `A`"*—so `A` comes back from the dead.
- **The fix:** Instead of erasing the row, set `is_deleted = true`, update `updated_at_utc`, and increment its revision counter.
  - All UI queries filter `WHERE is_deleted = 0`, so the flight disappears immediately for the user.
  - Sync queries include tombstones (`getAllFlightRowsForSync()`), so the deletion propagates cleanly to Google Drive and every other device.

#### Last-Write-Wins (LWW) Merge with Vector Timestamps
- **The problem:** You edit a flight offline on Phone A and also edit (or sync) on Browser B. Without a central server, both devices need to merge the two sets of flights and arrive at the **exact same state** regardless of who syncs first.
- **The fix:** Every `Flight` carries a `VectorTimestamp`:
  ```dart
  VectorTimestamp(
    modifiedAtUtc: DateTime, // UTC wall-clock timestamp of last edit
    revision: int,           // Monotonic per-record edit counter (1, 2, 3...)
    deviceId: String,        // Stable UUID per app installation
  )
  ```
  When merging a remote flight against a local flight with the same `id`, `VectorTimestamp.compareTo()` resolves conflicts deterministically in 3 steps:
  1. Newer `modifiedAtUtc` wins.
  2. If clocks tie (e.g., identical second), higher `revision` wins.
  3. If both tie, lexicographically greater `deviceId` wins.
- **Tradeoff:** Record-level LWW is simple, deterministic, and server-free. Its main limitation is that if two offline devices simultaneously edit *different fields* on the exact same flight (e.g., Gate on Phone A and Comment on Web B), the newer whole record wins. For a personal flight logbook, simultaneous offline edits to the same flight are rare, making LWW the right engineering simplicity/reliability tradeoff.

---

### 1.3 Why WebAssembly (WASM) in the browser? Is it the only way to run SQLite, and how does it compare to IndexedDB?

- **Why WASM?** SQLite is a C library (~150k lines of C). Modern browsers removed the legacy WebSQL standard and only expose NoSQL storage APIs natively. Compiling SQLite's C engine to **WebAssembly (`sqlite3.wasm`)** is the standard way to run genuine, full-featured SQLite inside a browser sandbox at near-native speed.
- **Is WASM the only way?** Practically yes for real SQLite (older `asm.js` builds like legacy `sql.js` compiled C to JS, which was slower and larger; modern `sql.js` also uses WASM). The only non-WASM alternative is dropping SQLite on Web and writing directly to the browser's native NoSQL API (**IndexedDB**) via a separate package like `sembast_web` or `idb_shim`.

| Dimension | SQLite WASM (via Drift) | Native IndexedDB (e.g. `sembast_web` / `idb_shim`) |
| --- | --- | --- |
| **Data Model** | Full relational SQL (tables, foreign keys, `JOIN`, `SUM`, `BETWEEN`, compound indexes) | Asynchronous NoSQL key-value / JS object store |
| **Code Parity with Mobile** | **100% shared** — identical Drift tables, queries, and migrations | Requires either a second storage driver on Web or replacing Drift on Mobile |
| **Download Overhead** | One-time cached `~650 KB` `sqlite3.wasm` + `~50 KB` `drift_worker.js` | `0 KB` (built into browser) |
| **Persistence Under the Hood** | Stores SQLite 4 KB pages in OPFS (fastest) or IndexedDB (fallback) | Stores JS objects directly in IndexedDB |
| **SQLite `.sqlite` Dump Interop** | Can directly inspect/import binary `.sqlite` files in-browser via `sqlite3.wasm`! | Cannot open binary `.sqlite` files without adding `sqlite3.wasm` anyway |

---

### 1.4 Why does Drift fall back to IndexedDB on Web, what is the impact, and what is COOP?

SQLite's C engine expects **synchronous** random-access file I/O (`pread`/`pwrite` on 4 KB database pages). Browsers provide two underlying storage backends for `sqlite3.wasm`:

1. **OPFS (Origin Private File System) + `SharedArrayBuffer` *(Preferred by Drift when available)*:**
   - Gives SQLite real synchronous file handles inside a Dedicated Web Worker—virtually native disk speed.
   - **Browser requirement:** Only unlocked in a **Cross-Origin Isolated** secure context (`https://` or `localhost` **plus** `COOP` + `COEP` response headers).
2. **IndexedDB Virtual File System *(Automatic Fallback)*:**
   - Drift persists SQLite's binary 4 KB pages as blobs inside IndexedDB—still running the **real SQLite SQL engine in WASM**, just using IndexedDB as its virtual disk.
   - **Works anywhere:** Works over plain `http://` (e.g., Tailscale `http://100.x.y.z:8080` or `http://my-host.tailnet.ts.net:8080`) and requires zero special HTTP headers.

#### What is COOP (and COEP)?
- **`COOP` (`Cross-Origin-Opener-Policy: same-origin`):** Prevents cross-origin popups/windows from sharing a browsing context group with your page.
- **`COEP` (`Cross-Origin-Embedder-Policy: require-corp` or `credentialless`):** Requires cross-origin subresources (images, scripts, tiles) to explicitly opt in to being embedded.
- **Why browsers enforce them:** After the **Spectre** CPU side-channel vulnerability, browsers disabled `SharedArrayBuffer` by default unless a page opts into process isolation via `COOP` + `COEP`.
- **Important practical caveat for our app:** Enabling strict `COEP: require-corp` can break third-party map tiles (Esri tiles) or Google Identity Services popups if those external endpoints don't send matching CORP headers.

#### Impact of IndexedDB Fallback on `flight_tracker`
- **Negligible for our dataset size.** A frequent flyer with 200–5,000 flights occupies roughly `150 KB – 4 MB` of SQLite pages. Under IndexedDB VFS, typical queries and upserts complete in **< 5–15 ms**, persist reliably across browser restarts, work over plain Tailscale HTTP, and never break Esri map tiles or Google OAuth popups.
- *(Browser origin caveat: Chrome scopes IndexedDB per `scheme + host + port`, so `http://100.x.y.z:8080` and `http://my-host.tailnet.ts.net:8080` have separate local databases until Phase 3 Drive sync connects them.)*

---

## 2. Architecture Decision: Layer Split & UI Preferences

### Chosen Persistence Stack (Option 1 — "All DB" + Secure Storage)

| Data Layer | Storage Engine | Examples |
| --- | --- | --- |
| **Core Domain Data** | **Drift (`AppDatabase`)** — Native SQLite on Mobile/Desktop, SQLite WASM (IndexedDB/OPFS) on Web | Flights, airports, soft-delete tombstones, LWW vector timestamps |
| **Lightweight UI State & Feed Links** | **Drift `app_metadata` / `sync_metadata` table** *(Decision below)* | Active date slice, filter tab (`All`/`Upcoming`/`Logbook`), last selected flight ID, linked Google Doc URL, import switches, local `device_id`, last sync timestamp |
| **Secrets & Credentials** | **`flutter_secure_storage`** (already installed) | Google OAuth2 access/refresh tokens (Keychain on iOS, Keystore on Android, Web Crypto on Web) |

### Comparing `shared_preferences` vs. Drift Metadata Table for Lightweight UI State

| Criterion | `shared_preferences` | Drift `sync_metadata` Table *(Selected)* |
| --- | --- | --- |
| **Underlying Storage** | `NSUserDefaults` (iOS), XML prefs (Android), `window.localStorage` (Web) | Same SQLite DB as `flights` & `airports` |
| **Startup Latency** | Very fast; synchronous cache after `getInstance()` | Fast (~5–15 ms async read alongside initial `flights` load) |
| **Extra Dependencies** | Adds `shared_preferences` (+ platform plugins) | **Zero new dependencies** (table already exists in `tables.dart`!) |
| **Atomicity & Split-Brain** | Separate store from DB — clearing IndexedDB doesn't clear `localStorage` (or vice versa), risking stale `selected_flight_id` or `linked_feed_url` | **Atomic & consistent** — clearing DB or resetting app state clears everything cleanly together |
| **Unit Testing** | Requires `SharedPreferences.setMockInitialValues({})` | Tested directly in `NativeDatabase.memory()` with zero mocks |
| **When to reconsider** | Only needed if we ever add a **Light/Dark theme switcher** that must paint before async DB open to avoid a 1-frame flash | Ideal for everything else (selected flight, date slice, filter, linked feed URL, sync cursors) |

**Decision:** Keep **Option 1 ("All DB")** using Drift's existing `sync_metadata` table for lightweight UI state and feed metadata, plus `flutter_secure_storage` exclusively for OAuth tokens.

---

## 3. SQLite Schema & Canonical JSON Format

### 3.1 SQLite Schema (Version 1 — Hybrid Relational + Lossless JSON)

We use a **hybrid relational + `payload_json`** design:
- **Indexed relational columns** power fast SQL sorting, date-range slicing (`BETWEEN`), Passport stats (`SUM(distance_miles)`), foreign keys, and LWW sync comparisons.
- **`payload_json`** stores the full serialized `Flight` JSON so rich optional nested objects (`Aircraft`, `AirportLogistics`, `Telemetry`, `InboundAircraftInfo`, `ConnectionInfo`, `PassengerInfo`) round-trip with **zero data loss** and without brittle 40-column schema migrations.

#### Table 1: `airports`
```sql
CREATE TABLE airports (
  iata_code          TEXT    NOT NULL PRIMARY KEY CHECK (length(iata_code) = 3),
  icao_code          TEXT,
  name               TEXT    NOT NULL,
  city               TEXT    NOT NULL,
  country_code       TEXT    NOT NULL CHECK (length(country_code) = 2),
  latitude           REAL    NOT NULL,
  longitude          REAL    NOT NULL,
  timezone_id        TEXT    NOT NULL,
  utc_offset_minutes INTEGER
);
```

#### Table 2: `flights`
```sql
CREATE TABLE flights (
  id                      TEXT     NOT NULL PRIMARY KEY,
  airline_code            TEXT     NOT NULL,
  flight_number           TEXT     NOT NULL,
  origin_iata             TEXT     NOT NULL REFERENCES airports(iata_code),
  destination_iata        TEXT     NOT NULL REFERENCES airports(iata_code),
  scheduled_departure_utc INTEGER  NOT NULL, -- Drift UTC epoch timestamp
  scheduled_arrival_utc   INTEGER  NOT NULL,
  phase                   TEXT     NOT NULL, -- FlightPhase enum name (1..15)
  severity                TEXT     NOT NULL, -- onTime | warning | critical
  distance_miles          REAL,
  is_archived             INTEGER  NOT NULL DEFAULT 0,
  is_deleted              INTEGER  NOT NULL DEFAULT 0, -- Soft-delete tombstone
  created_at_utc          INTEGER  NOT NULL,
  updated_at_utc          INTEGER  NOT NULL,
  sync_modified_at_utc    INTEGER  NOT NULL, -- VectorTimestamp.modifiedAtUtc
  sync_device_id          TEXT     NOT NULL, -- VectorTimestamp.deviceId
  sync_revision           INTEGER  NOT NULL DEFAULT 1, -- VectorTimestamp.revision
  payload_json            TEXT     NOT NULL  -- Full lossless Flight JSON
);

CREATE INDEX idx_flights_departure
  ON flights (is_deleted, is_archived, scheduled_departure_utc);

CREATE INDEX idx_flights_sync
  ON flights (sync_modified_at_utc, sync_revision);
```

#### Table 3: `sync_metadata` (Sync Cursors + Lightweight UI Preferences)
```sql
CREATE TABLE sync_metadata (
  key            TEXT    NOT NULL PRIMARY KEY,
  value          TEXT    NOT NULL,
  updated_at_utc INTEGER NOT NULL
);
```

Standard keys stored in `sync_metadata`:
- `device_id` — Stable UUID v4 generated once per installation
- `last_synced_at_utc` — ISO-8601 UTC timestamp of last Drive sync
- `drive_file_id` — Cached Google Drive `appDataFolder` file ID (Phase 3)
- `linked_feed_url` / `linked_feed_title` — User's linked Google Doc feed URL
- `ui_filter` — `all` | `upcoming` | `passport`
- `ui_selected_flight_id` — Last viewed flight UUID
- `ui_date_slice_start_utc` / `ui_date_slice_end_utc` / `ui_date_slice_label` — Persisted date slice

---

### 3.2 Canonical Portable JSON Format (`flighty_backup_v1.json`)

Used identically for manual JSON import/export, clipboard backups, and Phase 3 Google Drive `appDataFolder` sync:

```json
{
  "schemaVersion": 1,
  "exportedAt": "2026-12-27T22:50:00.000Z",
  "deviceId": "f47ac10b-58cc-4372-a567-0e02b2c3d479",
  "flights": [
    {
      "id": "import-2026-11-SFO-PTY-186",
      "airlineCode": "CM",
      "flightNumber": "209",
      "airlineName": "Copa Airlines",
      "origin": {
        "iataCode": "SFO",
        "icaoCode": "KSFO",
        "name": "San Francisco International Airport",
        "city": "San Francisco",
        "countryCode": "US",
        "latitude": 37.6213,
        "longitude": -122.379,
        "timezoneId": "America/Los_Angeles",
        "utcOffsetMinutes": -480
      },
      "destination": {
        "iataCode": "PTY",
        "icaoCode": "MPTO",
        "name": "Tocumen International Airport",
        "city": "Panama City",
        "countryCode": "PA",
        "latitude": 9.0714,
        "longitude": -79.3835,
        "timezoneId": "America/Panama",
        "utcOffsetMinutes": -300
      },
      "aircraft": {
        "model": "Boeing 737 MAX 9",
        "tailNumber": "HP-9901CMP",
        "icaoTypeCode": "B39M",
        "cruiseSpeedMph": 520,
        "cruiseAltitudeFt": 37000
      },
      "schedule": {
        "scheduledDeparture": "2026-11-15T06:15:00.000Z",
        "scheduledArrival": "2026-11-15T13:40:00.000Z"
      },
      "logistics": {
        "departureTerminal": "Intl T A",
        "departureGate": "A12",
        "arrivalTerminal": "Terminal 2",
        "baggageCarousel": "Belt 4"
      },
      "status": {
        "phase": "tripCompleted",
        "severity": "warning",
        "pillLabel": "Arrived",
        "delayMinutes": 0,
        "isCanceled": false,
        "isDiverted": false,
        "disruptionReason": "none",
        "rebookingAvailable": false,
        "updatedAt": "2026-12-27T22:50:00.000Z"
      },
      "passenger": {
        "seatNumber": "12A",
        "confirmationCode": "ABC123",
        "notes": "Window seat"
      },
      "distanceMiles": 3321.4,
      "isArchived": true,
      "isDeleted": false,
      "createdAt": "2026-12-21T22:00:00.000Z",
      "updatedAt": "2026-12-27T22:50:00.000Z",
      "syncVersion": {
        "modifiedAtUtc": "2026-12-27T22:50:00.000Z",
        "deviceId": "f47ac10b-58cc-4372-a567-0e02b2c3d479",
        "revision": 2
      }
    }
  ]
}
```

---

## 4. SQLite Dump Import & Export Design

The **Load Your Flight Data** flow (`Drive / File` picker and `Paste` tab) will support **both** forms of SQLite dumps:

### 4.1 SQLite Text Dump (`.sql` — e.g. `sqlite3 flight_tracker.sqlite .dump`)
- **Works identically on Mobile, Desktop, and Web (pure Dart, zero binary parsing).**
- Detected by `.sql` extension or leading SQL statements (`BEGIN TRANSACTION;`, `CREATE TABLE`, `INSERT INTO`).
- **Parsing strategy (`SqliteDumpImporter`):**
  1. Parses `INSERT [OR REPLACE|OR IGNORE] INTO <table> [(col1, col2, ...)] VALUES (...);` statements with proper SQL single-quote escaping (`''` -> `'`).
  2. **Native `flight_tracker` dump (lossless):** If the `flights` table includes `payload_json`, parses each JSON string directly via `Flight.fromJson(...)` — restoring all nested fields, tombstones, and vector timestamps with 100% fidelity.
  3. **Relational / third-party flight SQL dumps (heuristic fallback):** If `payload_json` is absent, maps standard column names (`origin`/`origin_iata`/`from`, `destination`/`destination_iata`/`to`, `scheduled_departure`/`departure`/`date`, `airline`/`airline_code`, `flight_number`, `notes`/`comment`, `distance_miles`) and resolves airports through `AirportDirectory` + computes missing great-circle distances via `GreatCircleEngine`.

### 4.2 Binary SQLite Database File (`.sqlite`, `.sqlite3`, `.db`)
- Detected by `.sqlite` / `.sqlite3` / `.db` extension **or** the 16-byte SQLite binary magic header (`53 51 4C 69 74 65 20 66 6F 72 6D 61 74 20 33 00` = `"SQLite format 3\0"`).
- **Cross-platform read path:**
  - **Mobile / Desktop (FFI):** Writes picked bytes to a temporary file and opens it read-only via `package:sqlite3`, queries `flights` (preferring `payload_json`, falling back to relational column mapping), and closes/deletes the temp file.
  - **Web (WASM):** Loads picked bytes into an in-memory virtual filesystem in `sqlite3.wasm` (`InMemoryFileSystem`) and runs the exact same SQL `SELECT` query!
- **Merge safety:** Imported records can either replace local data or merge via `FlightLocalRepository.mergeRemoteFlights(...)` using LWW `VectorTimestamp` rules.

### 4.3 Export Options
In the dashboard **Data Options (`⋯`)** menu, users can export in two portable formats:
1. **Copy / Save JSON Backup (`flighty_backup_v1.json`)** — human-readable, diff-friendly, identical to Phase 3 Google Drive sync payload.
2. **Copy / Save SQLite `.sql` Dump (`flight_tracker_dump.sql`)** — standard `BEGIN TRANSACTION; CREATE TABLE ...; INSERT INTO ...; COMMIT;` SQL script runnable directly in any `sqlite3` CLI or re-importable back into the app.

---

## 5. Implementation Roadmap (Next Build Step)

Once you approve this design, implementation takes 4 clean steps:

1. **Web WASM Assets:** Place matching `web/sqlite3.wasm` and `web/drift_worker.js` for `drift 2.36.0` / `sqlite3 3.9.3` into `web/` and verify Drift opens cleanly in headless Chrome over HTTP (IndexedDB fallback) with zero errors.
2. **Wire Drift Persistence into `FlightsController`:**
   - Hydrate flights + UI preferences (`ui_filter`, `ui_selected_flight_id`, `ui_date_slice_*`, `linked_feed_url`) from `FlightLocalRepository` on app startup.
   - Persist every mutation (import, add, edit, delete tombstone, archive, clear, date slice, linked feed) to Drift automatically.
   - Keep **Demo Mode** cleanly separated (in-memory only unless explicitly saved, or flagged so demo flights never silently overwrite real user data!).
3. **Add `SqliteDumpImporter` + `.sql` Exporter:**
   - Support `.sql` text dumps (in both **Drive / File** and **Paste** tabs) and binary `.sqlite` / `.db` files (via **Drive / File** picker on both Mobile and Web).
4. **Tests & Release Rebuild:**
   - Unit tests for Drift persistence hydration, UI preference persistence, `.sql` dump import/export, and binary `.sqlite` dump import.
   - Rebuild single-bundle `--release` web server on `0.0.0.0:8080` and verify persistence across browser page reloads in headless Chrome!
