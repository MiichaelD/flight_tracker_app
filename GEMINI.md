---
description: Architecture, data-separation, map tile, UX, and Flutter 3.52 guardrails for flight_tracker.
---

# Flight Tracker Project Rules

## 1. User Data Separation
- Never bake or commit personal user data (flight logs, private Google Docs/Notes content, personal itineraries) into `lib/`, `assets/`, or tests.
- The app must launch clean for any user and load personal data only at runtime (notes/JSON import, manual entry, or cloud sync). Keep only public reference catalogs (e.g., IATA airport coordinates) and strictly opt-in generic demo fixtures in the bundle.

## 2. Map Tiles (No API Key / No Watermarks)
- Do not use anonymous CartoDB tile URLs (`basemaps.cartocdn.com`), which serve `API KEY REQUIRED` watermarks.
- Use keyless Esri World Dark Gray Canvas (`World_Dark_Gray_Base` + `World_Dark_Gray_Reference`) with ArcGIS `{z}/{y}/{x}` tile ordering (`y` before `x`).

## 3. Mobile Spatial Split-Sheet UX
- Keep the map full-bleed (`Positioned.fill`) behind `DraggableScrollableSheet` so collapsing the sheet reveals the full interactive map.
- Attach a `DraggableScrollableController` to the pinned top handle/header via `GestureDetector` so users can drag the sheet down from any scroll position without scrolling the inner list back to the top.

## 4. Flutter 3.52 / Dart 3.15 Compatibility
- Avoid plugins that transitively import deprecated `dart:html`, `dart:js`, or `dart:js_util` (keep `flutter_secure_storage >= 11.x`, `google_sign_in >= 7.x`, `drift >= 2.36.x`).
- Keep Android builds on Gradle >= `9.5.0`, AGP `9.3.1`, Kotlin `2.4.20`, and AGP 9's `kotlin { compilerOptions { ... } }` syntax (without `id("kotlin-android")`).
