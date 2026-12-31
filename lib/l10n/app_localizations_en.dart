// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Flight Tracker';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System Default';

  @override
  String get languageSystemSubtitle => 'Follow your device or browser language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Español';

  @override
  String languageUpdated(String language) {
    return 'Language set to $language.';
  }

  @override
  String get tooltipCloudSyncOff => 'Google Drive Sync (off)';

  @override
  String tooltipCloudSyncStatus(String status) {
    return 'Google Drive Sync ($status)';
  }

  @override
  String get tooltipRefreshFeed => 'Refresh Linked Google Doc';

  @override
  String get tooltipToggleMap => 'Show / Hide Map';

  @override
  String get tooltipImport => 'Import Notes or JSON';

  @override
  String get tooltipAddFlight => 'Add Flight';

  @override
  String get tooltipLanguage => 'Change Language';

  @override
  String get tooltipDataOptions => 'Data Options';

  @override
  String get tooltipFlightDetailsEdit => 'Flight Details & Edit';

  @override
  String get tooltipFocusSelectedRoute => 'Focus Selected Route';

  @override
  String get tooltipShowAllRoutes => 'Show All Routes';

  @override
  String get menuCloudSync => 'Google Drive Sync…';

  @override
  String get menuLanguage => 'Language…';

  @override
  String get menuExportJson => 'Copy JSON Backup';

  @override
  String get menuExportSql => 'Copy SQLite Dump (.sql)';

  @override
  String get menuLoadDemo => 'Load Sample Demo';

  @override
  String get menuClearAll => 'Clear All Flights';

  @override
  String get snackFlightUpdated => 'Flight updated.';

  @override
  String get snackFlightDeleted => 'Flight deleted.';

  @override
  String snackImportedFlights(int count, int miles) {
    return 'Imported $count flights ($miles mi).';
  }

  @override
  String snackSyncedGoogleDoc(int count) {
    return 'Synced $count flights from Google Doc.';
  }

  @override
  String snackSyncFailed(String error) {
    return 'Sync failed: $error';
  }

  @override
  String get snackCopiedJson => 'Copied flighty_backup_v1.json to clipboard.';

  @override
  String get snackCopiedSql => 'Copied SQLite .sql dump to clipboard.';

  @override
  String get snackCopyFailed =>
      'Automatic clipboard copy failed — select and copy below.';

  @override
  String get emptyEyebrow => 'DEPARTURE BOARD READY';

  @override
  String get emptyTitle => 'Load Your Flights';

  @override
  String get emptyBody =>
      'No personal data is bundled in this app. Paste your flight notes or JSON backup to populate your departure board and global great-circle map.';

  @override
  String get emptyCtaImport => 'Import from Google Docs / Notes';

  @override
  String get emptyCtaAdd => 'Add a Flight Manually';

  @override
  String get emptyCtaDemo => 'Try Sample Demo Flights (15-State Preview)';

  @override
  String get demoBannerText =>
      'Demo flights loaded. Import your own notes or JSON anytime.';

  @override
  String get demoBannerImport => 'Import';

  @override
  String get noFlightsInDateRange => 'No flights in this date range.';

  @override
  String get resetToAllTime => 'Reset to All Time';

  @override
  String get filterAll => 'All';

  @override
  String get filterUpcoming => 'Upcoming';

  @override
  String get filterLogbook => 'Logbook';

  @override
  String flightsShownCount(int count) {
    return '$count SHOWN';
  }

  @override
  String get noFlightsInFilterView => 'No flights in this filter view.';

  @override
  String get dateSliceTitle => 'DATE SLICE';

  @override
  String get dateSliceAllTimeUpper => 'ALL TIME';

  @override
  String get dateSliceAllTime => 'All Time';

  @override
  String dateSliceYtd(int year) {
    return '$year YTD';
  }

  @override
  String get dateSliceLast12M => 'Last 12M';

  @override
  String get dateSliceCustom => 'Custom...';

  @override
  String get dateSliceCustomActive => 'Custom ✓';

  @override
  String get dateSliceReset => 'RESET';

  @override
  String get dateSlicePickerHelp => 'SLICE FLIGHTS BY DATE RANGE';

  @override
  String get dateSlicePickerSave => 'APPLY';

  @override
  String dateSliceFrom(String date) {
    return 'FROM $date';
  }

  @override
  String dateSliceTo(String date) {
    return 'TO $date';
  }

  @override
  String get mapReadyHud => 'GREAT-CIRCLE MAP READY';

  @override
  String get mapEmptyPrompt => 'IMPORT NOTES, ADD A FLIGHT, OR LOAD DEMO MODE';

  @override
  String mapStatsHud(int flights, int airports, String miles) {
    return '$flights FLIGHTS · $airports AIRPORTS · $miles MI';
  }

  @override
  String get simulatorTitle => '15-STATE SMART ENGINE';

  @override
  String get simulatorLiveAuto => 'LIVE AUTO';

  @override
  String get simulatorSimulating => 'SIMULATING';

  @override
  String get simulatorAuto => 'Auto';

  @override
  String get phaseFarOut => 'Far Out (>24h)';

  @override
  String get phaseCheckInOpen => 'Check-In Window';

  @override
  String get phaseHeadToAirport => 'Head to Airport';

  @override
  String get phaseInboundTracking => 'Inbound Tracking';

  @override
  String get phaseAtGate => 'At Gate';

  @override
  String get phaseBoardingActive => 'Boarding Active';

  @override
  String get phaseTaxiingDeparture => 'Taxiing & Departure';

  @override
  String get phaseAirborneClimb => 'Airborne Climb';

  @override
  String get phaseInFlightCruising => 'In-Flight Cruising';

  @override
  String get phaseDescentApproach => 'Descent & Approach';

  @override
  String get phaseLandedTaxiToGate => 'Landed & Taxi';

  @override
  String get phaseConnectionAssistant => 'Connection Assistant';

  @override
  String get phaseBaggageClaim => 'Baggage Claim';

  @override
  String get phaseTripCompleted => 'Trip Completed';

  @override
  String get phaseDisrupted => 'Delay / Cancellation';

  @override
  String get addFlightTitle => 'Add Trip / Flight';

  @override
  String get addFlightInferFromNumber => 'Infer from #';

  @override
  String get addFlightAirlineOpt => 'Airline (opt)';

  @override
  String get addFlightNumberOpt => 'Flight # (opt)';

  @override
  String get addFlightOriginIata => 'Origin IATA';

  @override
  String get addFlightDestIata => 'Dest IATA';

  @override
  String get addFlightDateTimeHeader => 'DATE & OPTIONAL TIME (UTC)';

  @override
  String get addFlightTimeOptional => 'Time: Optional';

  @override
  String get addFlightSave => 'Save Flight';

  @override
  String get deleteFlightTitle => 'Delete Flight?';

  @override
  String deleteFlightPrompt(String route, String date) {
    return 'Remove $route ($date) from your list?';
  }

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionSave => 'Save';

  @override
  String get importTitle => 'Load Your Flight Data';

  @override
  String get importTabFile => 'Drive / File';

  @override
  String get importTabUrl => 'Docs / Keep URL';

  @override
  String get importTabPaste => 'Paste';

  @override
  String get cloudSyncTitle => 'Google Drive Sync';

  @override
  String get cloudSyncSubtitle => 'Private appDataFolder · Opt-in backup';

  @override
  String get cloudSyncEnableTitle => 'Enable Google Drive Sync';

  @override
  String get cloudSyncEnableSubtitle =>
      'Off by default. Syncs your flights via Drive\'s hidden appDataFolder without accessing your regular Drive files.';

  @override
  String get cloudSyncAutoTitle => 'Auto-Sync Local Changes';

  @override
  String get cloudSyncAutoSubtitle =>
      'Automatically merge & back up after adding, editing, importing, or deleting flights.';

  @override
  String get cloudSyncDemoWarning =>
      'Demo Mode is active. Sample flights are never uploaded to Google Drive.';

  @override
  String get cloudSyncAccountLabel => 'ACCOUNT';

  @override
  String get cloudSyncLastSyncedLabel => 'LAST SYNCED';

  @override
  String get cloudSyncLocalFlightsLabel => 'LOCAL FLIGHTS';

  @override
  String get cloudSyncConnected => 'Connected';

  @override
  String get cloudSyncNotSignedIn => 'Not signed in';

  @override
  String get cloudSyncNever => 'Never';

  @override
  String get cloudSyncDemoPaused => 'Demo Mode (paused)';

  @override
  String get cloudSyncSyncNow => 'Sync Now';

  @override
  String get cloudSyncSyncing => 'Syncing…';

  @override
  String get cloudSyncSignOut => 'Sign Out';

  @override
  String get cloudSyncClearBackup => 'Clear Cloud Backup';

  @override
  String get cloudSyncClearDialogTitle => 'Clear Google Drive Backup?';

  @override
  String get cloudSyncClearDialogBody =>
      'This permanently deletes flighty_backup_v1.json from your hidden Google Drive appDataFolder and disables Drive sync.\n\nYour local flights on this device will NOT be deleted.';

  @override
  String get cloudSyncClearDialogConfirm => 'Delete Cloud Backup';

  @override
  String get cloudSyncAdvancedWeb =>
      'Web OAuth Client ID (required for browser sign-in)';

  @override
  String get cloudSyncAdvancedOther => 'Advanced: Web OAuth Client ID';

  @override
  String get cloudSyncClientIdLabel => 'Google OAuth Web Client ID';

  @override
  String get cloudSyncFooterHint =>
      'You can also inspect hidden app data size or delete it anytime at drive.google.com → Settings → Manage apps.';

  @override
  String get cloudSyncDisabledSnack =>
      'Google Drive sync disabled. Local flights kept on device.';

  @override
  String get cloudSyncSignedOutSnack =>
      'Signed out of Google Drive and disabled sync.';

  @override
  String get cloudSyncClientIdCleared => 'Cleared saved Web OAuth Client ID.';

  @override
  String get cloudSyncClientIdSaved => 'Saved Web OAuth Client ID.';

  @override
  String get cloudSyncStatusDisabled => 'DISABLED';

  @override
  String get cloudSyncStatusSigningIn => 'SIGNING IN';

  @override
  String get cloudSyncStatusSyncing => 'SYNCING';

  @override
  String get cloudSyncStatusSynced => 'SYNCED';

  @override
  String get cloudSyncStatusOffline => 'OFFLINE';

  @override
  String get cloudSyncStatusConflict => 'CONFLICT';

  @override
  String get cloudSyncStatusError => 'ERROR';

  @override
  String get cloudSyncStatusEnabled => 'ENABLED';

  @override
  String get tooltipPassport => 'Passport & Travel Stats';

  @override
  String get tooltipLiveActivity => 'Live Activity & Notifications';

  @override
  String get menuPassport => 'Passport & Travel Stats…';

  @override
  String get menuLiveActivity => 'Live Activity / Notification…';

  @override
  String get passportTitle => 'Flight Passport';

  @override
  String get passportEyebrow => 'FLIGHT LOGBOOK · PASSPORT';

  @override
  String get passportCopySummary => 'Copy Passport Summary';

  @override
  String get passportCopiedSnack => 'Copied Passport summary to clipboard.';

  @override
  String get passportEmptyTitle => 'No Flights Logged Yet';

  @override
  String get passportEmptyBody =>
      'Import your flight history or add trips to unlock your mileage totals, airport stamp badges, and aircraft stats.';

  @override
  String get passportFlights => 'Flights';

  @override
  String get passportDistance => 'Distance';

  @override
  String get passportAirports => 'Airports';

  @override
  String get passportCountries => 'Countries';

  @override
  String get passportFlightTime => 'Air Time';

  @override
  String get passportEarthLaps => 'Earth Laps';

  @override
  String get passportToMoon => 'Distance to Moon';

  @override
  String get passportLongestFlight => 'Longest Flight';

  @override
  String get passportShortestFlight => 'Shortest Flight';

  @override
  String get passportTopRoute => 'Top Route';

  @override
  String get passportTopAirport => 'Top Hub';

  @override
  String get passportYearlyMiles => 'Yearly Mileage';

  @override
  String get passportAirportStamps => 'Airport Stamps';

  @override
  String get passportAirlines => 'Airlines';

  @override
  String get passportAircraftTypes => 'Aircraft Types';

  @override
  String get liveActivityTitle => 'Live Flight Activity';

  @override
  String get liveActivityPlatformIos =>
      'iOS Lock Screen Live Activity & Dynamic Island';

  @override
  String get liveActivityPlatformAndroid =>
      'Android Ongoing Foreground Notification';

  @override
  String get liveActivityPlatformMobile => 'Mobile Lock Screen Telemetry';

  @override
  String get liveActivityPlatformWeb =>
      'Live Telemetry Preview (active natively on Android & iOS)';

  @override
  String get liveActivityBadgeLive => 'LIVE';

  @override
  String get liveActivityBadgeOff => 'OFF';

  @override
  String get liveActivityEnableTitle => 'Enable Live Flight Tracking';

  @override
  String get liveActivityEnableSubtitle =>
      'Opt-in preference. Keeps your selected flight\'s countdown, gate, and dead-reckoning progress on your lock screen.';

  @override
  String get liveActivityPreviewHeader => 'Lock Screen Telemetry Preview';

  @override
  String get liveActivityNoFlightSelected =>
      'Select or add a flight to preview and pin live telemetry.';

  @override
  String get liveActivityPinSelected => 'Pin Selected Flight';

  @override
  String get liveActivityStop => 'Stop';

  @override
  String liveActivityPinnedSnack(String route) {
    return 'Pinned $route to live telemetry.';
  }

  @override
  String get liveActivityStoppedSnack => 'Stopped live flight telemetry.';

  @override
  String get actionClear => 'Clear';

  @override
  String get actionCopy => 'Copy';

  @override
  String get actionDone => 'Done';

  @override
  String get passportManualCopyHint =>
      'Select and copy the summary above if your browser restricts automatic clipboard access over HTTP.';

  @override
  String get passportTapToFilterHint =>
      'Tap any airport stamp, route, hub, or year to stack filters.';

  @override
  String passportSelectedCount(int count) {
    return '$count SELECTED';
  }

  @override
  String passportViewMatchingFlights(int count) {
    return 'View $count Matching Flights';
  }

  @override
  String get activeFiltersLabel => 'ACTIVE FILTERS';

  @override
  String get noFlightsMatchingFilters => 'No flights match the active filters.';

  @override
  String get resetAllFilters => 'Reset All Filters';

  @override
  String get themeTitle => 'Theme';

  @override
  String get themeSystem => 'System Default';

  @override
  String get themeSystemSubtitle => 'Follow your device or browser appearance';

  @override
  String get themeLight => 'Light';

  @override
  String get themeLightSubtitle => 'High-contrast daytime departure board';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeDarkSubtitle => 'Signature dark-mode cockpit display';

  @override
  String get tooltipTheme => 'Change Theme';

  @override
  String get menuTheme => 'Theme…';

  @override
  String get menuFlightIntel => 'Live Weather & Lookup…';

  @override
  String get intelTitle => 'Flight Intelligence';

  @override
  String get intelSubtitle =>
      'Keyless Open-Meteo weather · OpenSky ADS-B · Optional API';

  @override
  String get intelWeatherToggleTitle => 'Enable Aviation Weather';

  @override
  String get intelWeatherToggleSubtitle =>
      'Fetches keyless origin/destination temps, winds, and VFR/IFR delay risk.';

  @override
  String get intelWeatherHeader => 'ROUTE WEATHER';

  @override
  String get intelRefresh => 'REFRESH';

  @override
  String get intelWeatherDisabledNote =>
      'Aviation weather is turned off. Enable above to load live conditions.';

  @override
  String get intelLoadingWeather => 'Loading airport weather…';

  @override
  String get intelNoWeatherYet =>
      'Tap REFRESH to fetch origin & destination weather.';

  @override
  String get intelDelayRisk => 'DELAY RISK';

  @override
  String intelEnrichCta(String designator) {
    return 'Enrich $designator Live Details';
  }

  @override
  String get intelEnriching => 'Looking up flight…';

  @override
  String get intelAdvancedApiTitle =>
      'Optional: AviationStack API key (gates, terminals, tail #)';

  @override
  String get intelApiKeyLabel => 'AviationStack Access Key';

  @override
  String get airportFilterTitle => 'AIRPORTS';

  @override
  String get filterTime => 'Time';

  @override
  String get filterAirports => 'Airports';

  @override
  String filterAirportsCount(int count) {
    return '$count Airports';
  }

  @override
  String get actionClearAll => 'Clear All';

  @override
  String get timeFilterDialogTitle => 'Filter by Time';

  @override
  String get timeFilterPresetsHeader => 'QUICK PRESETS & CUSTOM RANGE';

  @override
  String get timeFilterYearsHeader => 'YEARS (MULTI-SELECT)';

  @override
  String get timeFilterCustomRangeButton => 'Custom Range…';

  @override
  String timeFilterYearFlightsCount(int count) {
    return '$count flights';
  }

  @override
  String get airportFilterDialogTitle => 'Filter by Airports';

  @override
  String get airportFilterSearchHint => 'Search IATA, city, or country…';

  @override
  String get airportFilterNoMatches => 'No matching airports.';

  @override
  String airportFilterCountAll(int total) {
    return '$total AIRPORTS';
  }

  @override
  String airportFilterCountFiltered(int shown, int total) {
    return '$shown OF $total AIRPORTS';
  }

  @override
  String get actionOpenWallet => 'Wallet';

  @override
  String get tooltipOpenWallet => 'Open Google Wallet';

  @override
  String get snackWalletOpenFailed => 'Could not open Wallet on this device.';

  @override
  String get tooltipBoardingPass => 'Scan / Import Boarding Pass';

  @override
  String get menuBoardingPass => 'Boarding Pass (.pkpass / BCBP)…';

  @override
  String get boardingPassTitle => 'Import Boarding Pass';

  @override
  String get boardingPassSubtitle =>
      'Offline IATA BCBP barcode · .pkpass · Screenshot scan';

  @override
  String get boardingPassPickFileCta => 'Pick Screenshot or .pkpass File';

  @override
  String get boardingPassPasteLabel =>
      'Or paste IATA BCBP barcode text (starts with M1…)';

  @override
  String get boardingPassPasteHint =>
      'M1DOE/JANE            EABC123 SFOPTYCM 0209 …';

  @override
  String get boardingPassTrySample => 'Try Sample Pass';

  @override
  String get boardingPassParsedHeader => 'CONFIRM FLIGHT TO LOG';

  @override
  String get boardingPassDateHint => 'Tap date to adjust year if needed';

  @override
  String get boardingPassConfirmOne => 'Confirm & Log Flight';

  @override
  String boardingPassConfirmMany(int count) {
    return 'Confirm & Log $count Flights';
  }

  @override
  String get boardingPassInvalidError =>
      'No valid IATA BCBP boarding pass barcode found.';

  @override
  String get boardingPassNoBarcodeInImage =>
      'No Aztec/QR/PDF417 barcode detected in that image. Try a sharper screenshot or a .pkpass file.';

  @override
  String get boardingPassImageUnsupported =>
      'Direct image barcode scanning requires Chrome/Edge on Android or Desktop. Upload a .pkpass file or paste the barcode text from Google Lens below.';

  @override
  String snackLoggedBoardingPass(int count) {
    return 'Logged $count flight(s) from boarding pass.';
  }

  @override
  String get tooltipMapStyle => 'Map Style';

  @override
  String get tooltipWeatherLayers => 'Weather Radar Layers';

  @override
  String get tooltipDayNightTerminator => 'Day / Night Terminator';

  @override
  String get mapStyleSheetTitle => 'Map Style';

  @override
  String get mapStyleSheetSubtitle => 'Keyless Esri basemaps';

  @override
  String get mapStyleAdaptive => 'Adaptive Canvas';

  @override
  String get mapStyleAdaptiveDesc =>
      'Auto-matches Dark & Light departure board themes';

  @override
  String get mapStyleSatellite => 'Satellite Imagery';

  @override
  String get mapStyleSatelliteDesc =>
      'High-resolution keyless Esri World Imagery';

  @override
  String get mapStyleTerrain => 'Terrain & Physical';

  @override
  String get mapStyleTerrainDesc =>
      'Topographic relief and physical elevation shading';

  @override
  String get weatherLayersTitle => 'Weather Layers';

  @override
  String get weatherLayersSubtitle =>
      'Keyless live precipitation radar overlays';

  @override
  String get weatherLayerOff => 'Off';

  @override
  String get weatherLayerOffDesc =>
      'Clean vector flight map without radar overlay';

  @override
  String get weatherLayerRainViewer => 'RainViewer Global Radar';

  @override
  String get weatherLayerRainViewerDesc =>
      'Worldwide precipitation radar composite (keyless)';

  @override
  String get weatherLayerNoaaNexrad => 'NOAA / IEM US NEXRAD';

  @override
  String get weatherLayerNoaaNexradDesc =>
      'High-res US Doppler reflectivity composite (keyless)';

  @override
  String get weatherLegendRain => 'Rain';

  @override
  String get weatherLegendSnow => 'Snow';

  @override
  String get weatherLegendLight => 'Light';

  @override
  String get weatherLegendHeavy => 'Heavy';

  @override
  String get weatherRadarLoading => 'Loading live radar…';

  @override
  String get weatherRadarUpdated => 'Radar frame ready';

  @override
  String get tooltipControlTower => 'Control Tower · Airport Status';

  @override
  String get airportsSheetTitle => 'Airport Status';

  @override
  String get airportsSheetSubtitle =>
      'Keyless FAA NAS delays & Open-Meteo aviation risk';

  @override
  String get airportsSearchHint => 'Search IATA, city, or airport…';

  @override
  String get airportsRegionAll => 'All';

  @override
  String get airportsRegionFavorites => 'Favorites';

  @override
  String get airportsRegionNorthAmerica => 'North America';

  @override
  String get airportsRegionLatinAmerica => 'Latin America';

  @override
  String get airportsRegionEurope => 'Europe';

  @override
  String get airportsRegionAsiaPacific => 'Asia-Pacific';

  @override
  String get airportStatusNormal => 'Normal';

  @override
  String get airportStatusDelays => 'Delays';

  @override
  String get airportStatusDisrupted => 'Disrupted';

  @override
  String get airportStatusUnknown => 'Tap refresh';

  @override
  String get airportStatusMapDots => 'Map Dots';

  @override
  String get airportStatusRefresh => 'Refresh';

  @override
  String get airportStatusEmptyFavorites =>
      'Tap ☆ on any airport to pin your favorite hubs here.';

  @override
  String get airportStatusSourceFaa => 'FAA NAS';

  @override
  String get airportStatusSourceOpenMeteo => 'Open-Meteo';

  @override
  String get airportStatusFilterFlights => 'Filter Flights';

  @override
  String airportStatusFavoriteAdded(String iata) {
    return 'Added $iata to Favorite Airports.';
  }

  @override
  String airportStatusFavoriteRemoved(String iata) {
    return 'Removed $iata from Favorite Airports.';
  }

  @override
  String get airportStatusNormalOps => 'Normal operations';

  @override
  String yearInReviewBannerTitle(int year) {
    return 'Your $year Passport';
  }

  @override
  String get yearInReviewBannerAction => 'View Year in Review';

  @override
  String yearInReviewTitle(int year) {
    return '$year Year in Review';
  }

  @override
  String get yearInReviewAllTimeTitle => 'All-Time Passport Card';

  @override
  String get yearInReviewPassportEyebrow => 'FLIGHT PASSPORT · YEAR IN REVIEW';

  @override
  String get yearInReviewExportPng => 'Share / Save PNG';

  @override
  String get yearInReviewExporting => 'Rendering PNG…';

  @override
  String yearInReviewExportedWeb(String filename) {
    return 'Downloaded $filename.';
  }

  @override
  String yearInReviewExportedFile(String path) {
    return 'Saved Passport PNG to $path';
  }

  @override
  String get yearInReviewExportFailed => 'Could not export Passport image.';

  @override
  String get yearInReviewTopAirline => 'Top Airline';

  @override
  String get yearInReviewCollapseTooltip => 'Collapse banner';

  @override
  String get yearInReviewExpandTooltip => 'Expand Year in Review';

  @override
  String get navMyFlights => 'My Flights';

  @override
  String get navPassport => 'Passport';

  @override
  String get navAirports => 'Airports';

  @override
  String get tooltipQuickSearch => 'Quick Search & Jump';

  @override
  String get quickSearchTitle => 'Quick Search';

  @override
  String get quickSearchHint => 'Search flights, airports, cities, or notes…';

  @override
  String get quickSearchJumpHeader => 'QUICK JUMP';

  @override
  String get quickSearchFlightsHeader => 'FLIGHTS';

  @override
  String get quickSearchAirportsHeader => 'AIRPORTS';

  @override
  String get quickSearchNoResults => 'No matching flights, airports, or notes.';

  @override
  String get quickJumpAddFlight => 'Add Flight';

  @override
  String get quickJumpScanPass => 'Scan Boarding Pass';

  @override
  String get quickJumpImportNotes => 'Import Notes / JSON';

  @override
  String get quickJumpYearInReview => 'Year in Review';

  @override
  String get quickJumpAirportStatus => 'Live Airport Status';
}
