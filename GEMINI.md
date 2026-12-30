---
description: Architecture, data-separation, map tile, UX, localization, and Flutter 3.52 guardrails for flight_tracker.
---

# Flight Tracker Project Rules

## 1. User Data Separation & Opt-In Privacy
- Never bake or commit personal user data (flight logs, private Google Docs/Notes content, personal itineraries, keystores) into `lib/`, `assets/`, `docs/`, or `test/`.
- The app must launch clean for any user and load personal data only at runtime (notes/JSON/`.pkpass`/BCBP import, manual entry, or cloud sync). Keep only public reference catalogs (e.g., IATA airport coordinates) and strictly opt-in generic demo fixtures in the bundle.
- Keep cloud/background features (Google Drive `appDataFolder` sync, Live Flight Activity) strictly opt-in (disabled by default) with persisted enable, disable, and clear controls.

## 2. Map Tiles (No API Key / No Watermarks)
- Do not use anonymous CartoDB tile URLs (`basemaps.cartocdn.com`), which serve `API KEY REQUIRED` watermarks.
- Use keyless Esri World Gray Canvas tiles matching the active theme (`World_Dark_Gray_Base` + `World_Dark_Gray_Reference` in dark mode; `World_Light_Gray_Base` + `World_Light_Gray_Reference` in light mode) with ArcGIS `{z}/{y}/{x}` tile ordering (`y` before `x`).

## 3. Mobile Spatial Split-Sheet & Scrolling UX
- Keep the map full-bleed (`Positioned.fill`) behind `DraggableScrollableSheet` so collapsing the sheet reveals the full interactive map.
- Attach a `DraggableScrollableController` to the pinned top handle/header via `GestureDetector` so users can drag the sheet down from any scroll position, and keep `PopScope` wired so Android back-swipe collapses an expanded sheet before exiting.
- Preserve app-wide iOS-style inertia scrolling (`FlightyScrollBehavior` with `BouncingScrollPhysics(decelerationRate: ScrollDecelerationRate.normal)`) and lazy `CustomScrollView` + `SliverList.builder` virtualization for smooth flings.
- Keep main-list filters merged in `UnifiedFilterBar` (Time & Airports multi-select dialogs with live counts and Clear All).

## 4. Flutter 3.52 / Dart 3.15 & Localization Guardrails
- Avoid plugins that transitively import deprecated `dart:html`, `dart:js`, or `dart:js_util` (keep `flutter_secure_storage >= 11.x`, `google_sign_in >= 7.x`, `drift >= 2.36.x`, `package:web`).
- Keep Android builds on Gradle >= `9.5.0`, AGP `9.3.1`, Kotlin `2.4.20`, and AGP 9's `kotlin { compilerOptions { ... } }` syntax (without `id("kotlin-android")`).
- **Do not run `dart fix --apply` blindly**: Flutter 3.52 rewrites `package:flutter/material.dart` to missing `package:material_ui/material_ui.dart`. Gate static analysis on `error` and `warning` diagnostics (ignoring benign `deprecated_member_use` info on `material.dart`).
- **Dynamic theme tokens are non-`const`**: `FlightyColors.*` and `FlightyTextStyles.*` read the active light/dark palette at runtime — never place them inside `const` widget constructors. Wrap `SwitchListTile` / `InkWell` surfaces in `Material(color: ..., clipBehavior: Clip.antiAlias)` rather than `Container(decoration: BoxDecoration(color: ...))`.
- **Localization (`l10n.yaml`)**: Keep `lib/l10n/app_en.arb` and `lib/l10n/app_es.arb` in sync, double literal apostrophes (`''`) under `use-escaping: true`, never add `synthetic-package` to `l10n.yaml`, and run `flutter gen-l10n` after `.arb` edits.
- **Widget tests**: Avoid unnecessary `.timeout(...)` timers on `MethodChannel` calls (causes pending `FakeTimer` failures in `testWidgets`), and call `tester.ensureVisible(finder)` before tapping items inside scroll views.
