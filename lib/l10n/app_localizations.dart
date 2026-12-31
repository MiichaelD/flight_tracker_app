import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// Application title shown in header and OS task switcher
  ///
  /// In en, this message translates to:
  /// **'Flight Tracker'**
  String get appTitle;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get languageSystem;

  /// No description provided for @languageSystemSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Follow your device or browser language'**
  String get languageSystemSubtitle;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageSpanish.
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get languageSpanish;

  /// No description provided for @languageUpdated.
  ///
  /// In en, this message translates to:
  /// **'Language set to {language}.'**
  String languageUpdated(String language);

  /// No description provided for @tooltipCloudSyncOff.
  ///
  /// In en, this message translates to:
  /// **'Google Drive Sync (off)'**
  String get tooltipCloudSyncOff;

  /// No description provided for @tooltipCloudSyncStatus.
  ///
  /// In en, this message translates to:
  /// **'Google Drive Sync ({status})'**
  String tooltipCloudSyncStatus(String status);

  /// No description provided for @tooltipRefreshFeed.
  ///
  /// In en, this message translates to:
  /// **'Refresh Linked Google Doc'**
  String get tooltipRefreshFeed;

  /// No description provided for @tooltipToggleMap.
  ///
  /// In en, this message translates to:
  /// **'Show / Hide Map'**
  String get tooltipToggleMap;

  /// No description provided for @tooltipImport.
  ///
  /// In en, this message translates to:
  /// **'Import Notes or JSON'**
  String get tooltipImport;

  /// No description provided for @tooltipAddFlight.
  ///
  /// In en, this message translates to:
  /// **'Add Flight'**
  String get tooltipAddFlight;

  /// No description provided for @tooltipLanguage.
  ///
  /// In en, this message translates to:
  /// **'Change Language'**
  String get tooltipLanguage;

  /// No description provided for @tooltipDataOptions.
  ///
  /// In en, this message translates to:
  /// **'Data Options'**
  String get tooltipDataOptions;

  /// No description provided for @tooltipFlightDetailsEdit.
  ///
  /// In en, this message translates to:
  /// **'Flight Details & Edit'**
  String get tooltipFlightDetailsEdit;

  /// No description provided for @tooltipFocusSelectedRoute.
  ///
  /// In en, this message translates to:
  /// **'Focus Selected Route'**
  String get tooltipFocusSelectedRoute;

  /// No description provided for @tooltipShowAllRoutes.
  ///
  /// In en, this message translates to:
  /// **'Show All Routes'**
  String get tooltipShowAllRoutes;

  /// No description provided for @menuCloudSync.
  ///
  /// In en, this message translates to:
  /// **'Google Drive Sync…'**
  String get menuCloudSync;

  /// No description provided for @menuLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language…'**
  String get menuLanguage;

  /// No description provided for @menuExportJson.
  ///
  /// In en, this message translates to:
  /// **'Copy JSON Backup'**
  String get menuExportJson;

  /// No description provided for @menuExportSql.
  ///
  /// In en, this message translates to:
  /// **'Copy SQLite Dump (.sql)'**
  String get menuExportSql;

  /// No description provided for @menuLoadDemo.
  ///
  /// In en, this message translates to:
  /// **'Load Sample Demo'**
  String get menuLoadDemo;

  /// No description provided for @menuClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear All Flights'**
  String get menuClearAll;

  /// No description provided for @snackFlightUpdated.
  ///
  /// In en, this message translates to:
  /// **'Flight updated.'**
  String get snackFlightUpdated;

  /// No description provided for @snackFlightDeleted.
  ///
  /// In en, this message translates to:
  /// **'Flight deleted.'**
  String get snackFlightDeleted;

  /// No description provided for @snackImportedFlights.
  ///
  /// In en, this message translates to:
  /// **'Imported {count} flights ({miles} mi).'**
  String snackImportedFlights(int count, int miles);

  /// No description provided for @snackSyncedGoogleDoc.
  ///
  /// In en, this message translates to:
  /// **'Synced {count} flights from Google Doc.'**
  String snackSyncedGoogleDoc(int count);

  /// No description provided for @snackSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync failed: {error}'**
  String snackSyncFailed(String error);

  /// No description provided for @snackCopiedJson.
  ///
  /// In en, this message translates to:
  /// **'Copied flighty_backup_v1.json to clipboard.'**
  String get snackCopiedJson;

  /// No description provided for @snackCopiedSql.
  ///
  /// In en, this message translates to:
  /// **'Copied SQLite .sql dump to clipboard.'**
  String get snackCopiedSql;

  /// No description provided for @snackCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Automatic clipboard copy failed — select and copy below.'**
  String get snackCopyFailed;

  /// No description provided for @emptyEyebrow.
  ///
  /// In en, this message translates to:
  /// **'DEPARTURE BOARD READY'**
  String get emptyEyebrow;

  /// No description provided for @emptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Load Your Flights'**
  String get emptyTitle;

  /// No description provided for @emptyBody.
  ///
  /// In en, this message translates to:
  /// **'No personal data is bundled in this app. Paste your flight notes or JSON backup to populate your departure board and global great-circle map.'**
  String get emptyBody;

  /// No description provided for @emptyCtaImport.
  ///
  /// In en, this message translates to:
  /// **'Import from Google Docs / Notes'**
  String get emptyCtaImport;

  /// No description provided for @emptyCtaAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a Flight Manually'**
  String get emptyCtaAdd;

  /// No description provided for @emptyCtaDemo.
  ///
  /// In en, this message translates to:
  /// **'Try Sample Demo Flights (15-State Preview)'**
  String get emptyCtaDemo;

  /// No description provided for @demoBannerText.
  ///
  /// In en, this message translates to:
  /// **'Demo flights loaded. Import your own notes or JSON anytime.'**
  String get demoBannerText;

  /// No description provided for @demoBannerImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get demoBannerImport;

  /// No description provided for @noFlightsInDateRange.
  ///
  /// In en, this message translates to:
  /// **'No flights in this date range.'**
  String get noFlightsInDateRange;

  /// No description provided for @resetToAllTime.
  ///
  /// In en, this message translates to:
  /// **'Reset to All Time'**
  String get resetToAllTime;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get filterUpcoming;

  /// No description provided for @filterLogbook.
  ///
  /// In en, this message translates to:
  /// **'Logbook'**
  String get filterLogbook;

  /// No description provided for @flightsShownCount.
  ///
  /// In en, this message translates to:
  /// **'{count} SHOWN'**
  String flightsShownCount(int count);

  /// No description provided for @noFlightsInFilterView.
  ///
  /// In en, this message translates to:
  /// **'No flights in this filter view.'**
  String get noFlightsInFilterView;

  /// No description provided for @dateSliceTitle.
  ///
  /// In en, this message translates to:
  /// **'DATE SLICE'**
  String get dateSliceTitle;

  /// No description provided for @dateSliceAllTimeUpper.
  ///
  /// In en, this message translates to:
  /// **'ALL TIME'**
  String get dateSliceAllTimeUpper;

  /// No description provided for @dateSliceAllTime.
  ///
  /// In en, this message translates to:
  /// **'All Time'**
  String get dateSliceAllTime;

  /// No description provided for @dateSliceYtd.
  ///
  /// In en, this message translates to:
  /// **'{year} YTD'**
  String dateSliceYtd(int year);

  /// No description provided for @dateSliceLast12M.
  ///
  /// In en, this message translates to:
  /// **'Last 12M'**
  String get dateSliceLast12M;

  /// No description provided for @dateSliceCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom...'**
  String get dateSliceCustom;

  /// No description provided for @dateSliceCustomActive.
  ///
  /// In en, this message translates to:
  /// **'Custom ✓'**
  String get dateSliceCustomActive;

  /// No description provided for @dateSliceReset.
  ///
  /// In en, this message translates to:
  /// **'RESET'**
  String get dateSliceReset;

  /// No description provided for @dateSlicePickerHelp.
  ///
  /// In en, this message translates to:
  /// **'SLICE FLIGHTS BY DATE RANGE'**
  String get dateSlicePickerHelp;

  /// No description provided for @dateSlicePickerSave.
  ///
  /// In en, this message translates to:
  /// **'APPLY'**
  String get dateSlicePickerSave;

  /// No description provided for @dateSliceFrom.
  ///
  /// In en, this message translates to:
  /// **'FROM {date}'**
  String dateSliceFrom(String date);

  /// No description provided for @dateSliceTo.
  ///
  /// In en, this message translates to:
  /// **'TO {date}'**
  String dateSliceTo(String date);

  /// No description provided for @mapReadyHud.
  ///
  /// In en, this message translates to:
  /// **'GREAT-CIRCLE MAP READY'**
  String get mapReadyHud;

  /// No description provided for @mapEmptyPrompt.
  ///
  /// In en, this message translates to:
  /// **'IMPORT NOTES, ADD A FLIGHT, OR LOAD DEMO MODE'**
  String get mapEmptyPrompt;

  /// No description provided for @mapStatsHud.
  ///
  /// In en, this message translates to:
  /// **'{flights} FLIGHTS · {airports} AIRPORTS · {miles} MI'**
  String mapStatsHud(int flights, int airports, String miles);

  /// No description provided for @simulatorTitle.
  ///
  /// In en, this message translates to:
  /// **'15-STATE SMART ENGINE'**
  String get simulatorTitle;

  /// No description provided for @simulatorLiveAuto.
  ///
  /// In en, this message translates to:
  /// **'LIVE AUTO'**
  String get simulatorLiveAuto;

  /// No description provided for @simulatorSimulating.
  ///
  /// In en, this message translates to:
  /// **'SIMULATING'**
  String get simulatorSimulating;

  /// No description provided for @simulatorAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get simulatorAuto;

  /// No description provided for @phaseFarOut.
  ///
  /// In en, this message translates to:
  /// **'Far Out (>24h)'**
  String get phaseFarOut;

  /// No description provided for @phaseCheckInOpen.
  ///
  /// In en, this message translates to:
  /// **'Check-In Window'**
  String get phaseCheckInOpen;

  /// No description provided for @phaseHeadToAirport.
  ///
  /// In en, this message translates to:
  /// **'Head to Airport'**
  String get phaseHeadToAirport;

  /// No description provided for @phaseInboundTracking.
  ///
  /// In en, this message translates to:
  /// **'Inbound Tracking'**
  String get phaseInboundTracking;

  /// No description provided for @phaseAtGate.
  ///
  /// In en, this message translates to:
  /// **'At Gate'**
  String get phaseAtGate;

  /// No description provided for @phaseBoardingActive.
  ///
  /// In en, this message translates to:
  /// **'Boarding Active'**
  String get phaseBoardingActive;

  /// No description provided for @phaseTaxiingDeparture.
  ///
  /// In en, this message translates to:
  /// **'Taxiing & Departure'**
  String get phaseTaxiingDeparture;

  /// No description provided for @phaseAirborneClimb.
  ///
  /// In en, this message translates to:
  /// **'Airborne Climb'**
  String get phaseAirborneClimb;

  /// No description provided for @phaseInFlightCruising.
  ///
  /// In en, this message translates to:
  /// **'In-Flight Cruising'**
  String get phaseInFlightCruising;

  /// No description provided for @phaseDescentApproach.
  ///
  /// In en, this message translates to:
  /// **'Descent & Approach'**
  String get phaseDescentApproach;

  /// No description provided for @phaseLandedTaxiToGate.
  ///
  /// In en, this message translates to:
  /// **'Landed & Taxi'**
  String get phaseLandedTaxiToGate;

  /// No description provided for @phaseConnectionAssistant.
  ///
  /// In en, this message translates to:
  /// **'Connection Assistant'**
  String get phaseConnectionAssistant;

  /// No description provided for @phaseBaggageClaim.
  ///
  /// In en, this message translates to:
  /// **'Baggage Claim'**
  String get phaseBaggageClaim;

  /// No description provided for @phaseTripCompleted.
  ///
  /// In en, this message translates to:
  /// **'Trip Completed'**
  String get phaseTripCompleted;

  /// No description provided for @phaseDisrupted.
  ///
  /// In en, this message translates to:
  /// **'Delay / Cancellation'**
  String get phaseDisrupted;

  /// No description provided for @addFlightTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Trip / Flight'**
  String get addFlightTitle;

  /// No description provided for @addFlightInferFromNumber.
  ///
  /// In en, this message translates to:
  /// **'Infer from #'**
  String get addFlightInferFromNumber;

  /// No description provided for @addFlightAirlineOpt.
  ///
  /// In en, this message translates to:
  /// **'Airline (opt)'**
  String get addFlightAirlineOpt;

  /// No description provided for @addFlightNumberOpt.
  ///
  /// In en, this message translates to:
  /// **'Flight # (opt)'**
  String get addFlightNumberOpt;

  /// No description provided for @addFlightOriginIata.
  ///
  /// In en, this message translates to:
  /// **'Origin IATA'**
  String get addFlightOriginIata;

  /// No description provided for @addFlightDestIata.
  ///
  /// In en, this message translates to:
  /// **'Dest IATA'**
  String get addFlightDestIata;

  /// No description provided for @addFlightDateTimeHeader.
  ///
  /// In en, this message translates to:
  /// **'DATE & OPTIONAL TIME (UTC)'**
  String get addFlightDateTimeHeader;

  /// No description provided for @addFlightTimeOptional.
  ///
  /// In en, this message translates to:
  /// **'Time: Optional'**
  String get addFlightTimeOptional;

  /// No description provided for @addFlightSave.
  ///
  /// In en, this message translates to:
  /// **'Save Flight'**
  String get addFlightSave;

  /// No description provided for @deleteFlightTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Flight?'**
  String get deleteFlightTitle;

  /// No description provided for @deleteFlightPrompt.
  ///
  /// In en, this message translates to:
  /// **'Remove {route} ({date}) from your list?'**
  String deleteFlightPrompt(String route, String date);

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @importTitle.
  ///
  /// In en, this message translates to:
  /// **'Load Your Flight Data'**
  String get importTitle;

  /// No description provided for @importTabFile.
  ///
  /// In en, this message translates to:
  /// **'Drive / File'**
  String get importTabFile;

  /// No description provided for @importTabUrl.
  ///
  /// In en, this message translates to:
  /// **'Docs / Keep URL'**
  String get importTabUrl;

  /// No description provided for @importTabPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get importTabPaste;

  /// No description provided for @cloudSyncTitle.
  ///
  /// In en, this message translates to:
  /// **'Google Drive Sync'**
  String get cloudSyncTitle;

  /// No description provided for @cloudSyncSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Private appDataFolder · Opt-in backup'**
  String get cloudSyncSubtitle;

  /// No description provided for @cloudSyncEnableTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable Google Drive Sync'**
  String get cloudSyncEnableTitle;

  /// No description provided for @cloudSyncEnableSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Off by default. Syncs your flights via Drive\'\'s hidden appDataFolder without accessing your regular Drive files.'**
  String get cloudSyncEnableSubtitle;

  /// No description provided for @cloudSyncAutoTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-Sync Local Changes'**
  String get cloudSyncAutoTitle;

  /// No description provided for @cloudSyncAutoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Automatically merge & back up after adding, editing, importing, or deleting flights.'**
  String get cloudSyncAutoSubtitle;

  /// No description provided for @cloudSyncDemoWarning.
  ///
  /// In en, this message translates to:
  /// **'Demo Mode is active. Sample flights are never uploaded to Google Drive.'**
  String get cloudSyncDemoWarning;

  /// No description provided for @cloudSyncAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'ACCOUNT'**
  String get cloudSyncAccountLabel;

  /// No description provided for @cloudSyncLastSyncedLabel.
  ///
  /// In en, this message translates to:
  /// **'LAST SYNCED'**
  String get cloudSyncLastSyncedLabel;

  /// No description provided for @cloudSyncLocalFlightsLabel.
  ///
  /// In en, this message translates to:
  /// **'LOCAL FLIGHTS'**
  String get cloudSyncLocalFlightsLabel;

  /// No description provided for @cloudSyncConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get cloudSyncConnected;

  /// No description provided for @cloudSyncNotSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get cloudSyncNotSignedIn;

  /// No description provided for @cloudSyncNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get cloudSyncNever;

  /// No description provided for @cloudSyncDemoPaused.
  ///
  /// In en, this message translates to:
  /// **'Demo Mode (paused)'**
  String get cloudSyncDemoPaused;

  /// No description provided for @cloudSyncSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync Now'**
  String get cloudSyncSyncNow;

  /// No description provided for @cloudSyncSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get cloudSyncSyncing;

  /// No description provided for @cloudSyncSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get cloudSyncSignOut;

  /// No description provided for @cloudSyncClearBackup.
  ///
  /// In en, this message translates to:
  /// **'Clear Cloud Backup'**
  String get cloudSyncClearBackup;

  /// No description provided for @cloudSyncClearDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear Google Drive Backup?'**
  String get cloudSyncClearDialogTitle;

  /// No description provided for @cloudSyncClearDialogBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes flighty_backup_v1.json from your hidden Google Drive appDataFolder and disables Drive sync.\n\nYour local flights on this device will NOT be deleted.'**
  String get cloudSyncClearDialogBody;

  /// No description provided for @cloudSyncClearDialogConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete Cloud Backup'**
  String get cloudSyncClearDialogConfirm;

  /// No description provided for @cloudSyncAdvancedWeb.
  ///
  /// In en, this message translates to:
  /// **'Web OAuth Client ID (required for browser sign-in)'**
  String get cloudSyncAdvancedWeb;

  /// No description provided for @cloudSyncAdvancedOther.
  ///
  /// In en, this message translates to:
  /// **'Advanced: Web OAuth Client ID'**
  String get cloudSyncAdvancedOther;

  /// No description provided for @cloudSyncClientIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Google OAuth Web Client ID'**
  String get cloudSyncClientIdLabel;

  /// No description provided for @cloudSyncFooterHint.
  ///
  /// In en, this message translates to:
  /// **'You can also inspect hidden app data size or delete it anytime at drive.google.com → Settings → Manage apps.'**
  String get cloudSyncFooterHint;

  /// No description provided for @cloudSyncDisabledSnack.
  ///
  /// In en, this message translates to:
  /// **'Google Drive sync disabled. Local flights kept on device.'**
  String get cloudSyncDisabledSnack;

  /// No description provided for @cloudSyncSignedOutSnack.
  ///
  /// In en, this message translates to:
  /// **'Signed out of Google Drive and disabled sync.'**
  String get cloudSyncSignedOutSnack;

  /// No description provided for @cloudSyncClientIdCleared.
  ///
  /// In en, this message translates to:
  /// **'Cleared saved Web OAuth Client ID.'**
  String get cloudSyncClientIdCleared;

  /// No description provided for @cloudSyncClientIdSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved Web OAuth Client ID.'**
  String get cloudSyncClientIdSaved;

  /// No description provided for @cloudSyncStatusDisabled.
  ///
  /// In en, this message translates to:
  /// **'DISABLED'**
  String get cloudSyncStatusDisabled;

  /// No description provided for @cloudSyncStatusSigningIn.
  ///
  /// In en, this message translates to:
  /// **'SIGNING IN'**
  String get cloudSyncStatusSigningIn;

  /// No description provided for @cloudSyncStatusSyncing.
  ///
  /// In en, this message translates to:
  /// **'SYNCING'**
  String get cloudSyncStatusSyncing;

  /// No description provided for @cloudSyncStatusSynced.
  ///
  /// In en, this message translates to:
  /// **'SYNCED'**
  String get cloudSyncStatusSynced;

  /// No description provided for @cloudSyncStatusOffline.
  ///
  /// In en, this message translates to:
  /// **'OFFLINE'**
  String get cloudSyncStatusOffline;

  /// No description provided for @cloudSyncStatusConflict.
  ///
  /// In en, this message translates to:
  /// **'CONFLICT'**
  String get cloudSyncStatusConflict;

  /// No description provided for @cloudSyncStatusError.
  ///
  /// In en, this message translates to:
  /// **'ERROR'**
  String get cloudSyncStatusError;

  /// No description provided for @cloudSyncStatusEnabled.
  ///
  /// In en, this message translates to:
  /// **'ENABLED'**
  String get cloudSyncStatusEnabled;

  /// No description provided for @tooltipPassport.
  ///
  /// In en, this message translates to:
  /// **'Passport & Travel Stats'**
  String get tooltipPassport;

  /// No description provided for @tooltipLiveActivity.
  ///
  /// In en, this message translates to:
  /// **'Live Activity & Notifications'**
  String get tooltipLiveActivity;

  /// No description provided for @menuPassport.
  ///
  /// In en, this message translates to:
  /// **'Passport & Travel Stats…'**
  String get menuPassport;

  /// No description provided for @menuLiveActivity.
  ///
  /// In en, this message translates to:
  /// **'Live Activity / Notification…'**
  String get menuLiveActivity;

  /// No description provided for @passportTitle.
  ///
  /// In en, this message translates to:
  /// **'Flight Passport'**
  String get passportTitle;

  /// No description provided for @passportEyebrow.
  ///
  /// In en, this message translates to:
  /// **'FLIGHT LOGBOOK · PASSPORT'**
  String get passportEyebrow;

  /// No description provided for @passportCopySummary.
  ///
  /// In en, this message translates to:
  /// **'Copy Passport Summary'**
  String get passportCopySummary;

  /// No description provided for @passportCopiedSnack.
  ///
  /// In en, this message translates to:
  /// **'Copied Passport summary to clipboard.'**
  String get passportCopiedSnack;

  /// No description provided for @passportEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Flights Logged Yet'**
  String get passportEmptyTitle;

  /// No description provided for @passportEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Import your flight history or add trips to unlock your mileage totals, airport stamp badges, and aircraft stats.'**
  String get passportEmptyBody;

  /// No description provided for @passportFlights.
  ///
  /// In en, this message translates to:
  /// **'Flights'**
  String get passportFlights;

  /// No description provided for @passportDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get passportDistance;

  /// No description provided for @passportAirports.
  ///
  /// In en, this message translates to:
  /// **'Airports'**
  String get passportAirports;

  /// No description provided for @passportCountries.
  ///
  /// In en, this message translates to:
  /// **'Countries'**
  String get passportCountries;

  /// No description provided for @passportFlightTime.
  ///
  /// In en, this message translates to:
  /// **'Air Time'**
  String get passportFlightTime;

  /// No description provided for @passportEarthLaps.
  ///
  /// In en, this message translates to:
  /// **'Earth Laps'**
  String get passportEarthLaps;

  /// No description provided for @passportToMoon.
  ///
  /// In en, this message translates to:
  /// **'Distance to Moon'**
  String get passportToMoon;

  /// No description provided for @passportLongestFlight.
  ///
  /// In en, this message translates to:
  /// **'Longest Flight'**
  String get passportLongestFlight;

  /// No description provided for @passportShortestFlight.
  ///
  /// In en, this message translates to:
  /// **'Shortest Flight'**
  String get passportShortestFlight;

  /// No description provided for @passportTopRoute.
  ///
  /// In en, this message translates to:
  /// **'Top Route'**
  String get passportTopRoute;

  /// No description provided for @passportTopAirport.
  ///
  /// In en, this message translates to:
  /// **'Top Hub'**
  String get passportTopAirport;

  /// No description provided for @passportYearlyMiles.
  ///
  /// In en, this message translates to:
  /// **'Yearly Mileage'**
  String get passportYearlyMiles;

  /// No description provided for @passportAirportStamps.
  ///
  /// In en, this message translates to:
  /// **'Airport Stamps'**
  String get passportAirportStamps;

  /// No description provided for @passportAirlines.
  ///
  /// In en, this message translates to:
  /// **'Airlines'**
  String get passportAirlines;

  /// No description provided for @passportAircraftTypes.
  ///
  /// In en, this message translates to:
  /// **'Aircraft Types'**
  String get passportAircraftTypes;

  /// No description provided for @liveActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'Live Flight Activity'**
  String get liveActivityTitle;

  /// No description provided for @liveActivityPlatformIos.
  ///
  /// In en, this message translates to:
  /// **'iOS Lock Screen Live Activity & Dynamic Island'**
  String get liveActivityPlatformIos;

  /// No description provided for @liveActivityPlatformAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android Ongoing Foreground Notification'**
  String get liveActivityPlatformAndroid;

  /// No description provided for @liveActivityPlatformMobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile Lock Screen Telemetry'**
  String get liveActivityPlatformMobile;

  /// No description provided for @liveActivityPlatformWeb.
  ///
  /// In en, this message translates to:
  /// **'Live Telemetry Preview (active natively on Android & iOS)'**
  String get liveActivityPlatformWeb;

  /// No description provided for @liveActivityBadgeLive.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get liveActivityBadgeLive;

  /// No description provided for @liveActivityBadgeOff.
  ///
  /// In en, this message translates to:
  /// **'OFF'**
  String get liveActivityBadgeOff;

  /// No description provided for @liveActivityEnableTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable Live Flight Tracking'**
  String get liveActivityEnableTitle;

  /// No description provided for @liveActivityEnableSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Opt-in preference. Keeps your selected flight\'\'s countdown, gate, and dead-reckoning progress on your lock screen.'**
  String get liveActivityEnableSubtitle;

  /// No description provided for @liveActivityPreviewHeader.
  ///
  /// In en, this message translates to:
  /// **'Lock Screen Telemetry Preview'**
  String get liveActivityPreviewHeader;

  /// No description provided for @liveActivityNoFlightSelected.
  ///
  /// In en, this message translates to:
  /// **'Select or add a flight to preview and pin live telemetry.'**
  String get liveActivityNoFlightSelected;

  /// No description provided for @liveActivityPinSelected.
  ///
  /// In en, this message translates to:
  /// **'Pin Selected Flight'**
  String get liveActivityPinSelected;

  /// No description provided for @liveActivityStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get liveActivityStop;

  /// No description provided for @liveActivityPinnedSnack.
  ///
  /// In en, this message translates to:
  /// **'Pinned {route} to live telemetry.'**
  String liveActivityPinnedSnack(String route);

  /// No description provided for @liveActivityStoppedSnack.
  ///
  /// In en, this message translates to:
  /// **'Stopped live flight telemetry.'**
  String get liveActivityStoppedSnack;

  /// No description provided for @actionClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get actionClear;

  /// No description provided for @actionCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get actionCopy;

  /// No description provided for @actionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get actionDone;

  /// No description provided for @passportManualCopyHint.
  ///
  /// In en, this message translates to:
  /// **'Select and copy the summary above if your browser restricts automatic clipboard access over HTTP.'**
  String get passportManualCopyHint;

  /// No description provided for @passportTapToFilterHint.
  ///
  /// In en, this message translates to:
  /// **'Tap any airport stamp, route, hub, or year to stack filters.'**
  String get passportTapToFilterHint;

  /// No description provided for @passportSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} SELECTED'**
  String passportSelectedCount(int count);

  /// No description provided for @passportViewMatchingFlights.
  ///
  /// In en, this message translates to:
  /// **'View {count} Matching Flights'**
  String passportViewMatchingFlights(int count);

  /// No description provided for @activeFiltersLabel.
  ///
  /// In en, this message translates to:
  /// **'ACTIVE FILTERS'**
  String get activeFiltersLabel;

  /// No description provided for @noFlightsMatchingFilters.
  ///
  /// In en, this message translates to:
  /// **'No flights match the active filters.'**
  String get noFlightsMatchingFilters;

  /// No description provided for @resetAllFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset All Filters'**
  String get resetAllFilters;

  /// No description provided for @themeTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeTitle;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get themeSystem;

  /// No description provided for @themeSystemSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Follow your device or browser appearance'**
  String get themeSystemSubtitle;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeLightSubtitle.
  ///
  /// In en, this message translates to:
  /// **'High-contrast daytime departure board'**
  String get themeLightSubtitle;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeDarkSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Signature dark-mode cockpit display'**
  String get themeDarkSubtitle;

  /// No description provided for @tooltipTheme.
  ///
  /// In en, this message translates to:
  /// **'Change Theme'**
  String get tooltipTheme;

  /// No description provided for @menuTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme…'**
  String get menuTheme;

  /// No description provided for @menuFlightIntel.
  ///
  /// In en, this message translates to:
  /// **'Live Weather & Lookup…'**
  String get menuFlightIntel;

  /// No description provided for @intelTitle.
  ///
  /// In en, this message translates to:
  /// **'Flight Intelligence'**
  String get intelTitle;

  /// No description provided for @intelSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keyless Open-Meteo weather · OpenSky ADS-B · Optional API'**
  String get intelSubtitle;

  /// No description provided for @intelWeatherToggleTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable Aviation Weather'**
  String get intelWeatherToggleTitle;

  /// No description provided for @intelWeatherToggleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Fetches keyless origin/destination temps, winds, and VFR/IFR delay risk.'**
  String get intelWeatherToggleSubtitle;

  /// No description provided for @intelWeatherHeader.
  ///
  /// In en, this message translates to:
  /// **'ROUTE WEATHER'**
  String get intelWeatherHeader;

  /// No description provided for @intelRefresh.
  ///
  /// In en, this message translates to:
  /// **'REFRESH'**
  String get intelRefresh;

  /// No description provided for @intelWeatherDisabledNote.
  ///
  /// In en, this message translates to:
  /// **'Aviation weather is turned off. Enable above to load live conditions.'**
  String get intelWeatherDisabledNote;

  /// No description provided for @intelLoadingWeather.
  ///
  /// In en, this message translates to:
  /// **'Loading airport weather…'**
  String get intelLoadingWeather;

  /// No description provided for @intelNoWeatherYet.
  ///
  /// In en, this message translates to:
  /// **'Tap REFRESH to fetch origin & destination weather.'**
  String get intelNoWeatherYet;

  /// No description provided for @intelDelayRisk.
  ///
  /// In en, this message translates to:
  /// **'DELAY RISK'**
  String get intelDelayRisk;

  /// No description provided for @intelEnrichCta.
  ///
  /// In en, this message translates to:
  /// **'Enrich {designator} Live Details'**
  String intelEnrichCta(String designator);

  /// No description provided for @intelEnriching.
  ///
  /// In en, this message translates to:
  /// **'Looking up flight…'**
  String get intelEnriching;

  /// No description provided for @intelAdvancedApiTitle.
  ///
  /// In en, this message translates to:
  /// **'Optional: AviationStack API key (gates, terminals, tail #)'**
  String get intelAdvancedApiTitle;

  /// No description provided for @intelApiKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'AviationStack Access Key'**
  String get intelApiKeyLabel;

  /// No description provided for @airportFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'AIRPORTS'**
  String get airportFilterTitle;

  /// No description provided for @filterTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get filterTime;

  /// No description provided for @filterAirports.
  ///
  /// In en, this message translates to:
  /// **'Airports'**
  String get filterAirports;

  /// No description provided for @filterAirportsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Airports'**
  String filterAirportsCount(int count);

  /// No description provided for @actionClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear All'**
  String get actionClearAll;

  /// No description provided for @timeFilterDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter by Time'**
  String get timeFilterDialogTitle;

  /// No description provided for @timeFilterPresetsHeader.
  ///
  /// In en, this message translates to:
  /// **'QUICK PRESETS & CUSTOM RANGE'**
  String get timeFilterPresetsHeader;

  /// No description provided for @timeFilterYearsHeader.
  ///
  /// In en, this message translates to:
  /// **'YEARS (MULTI-SELECT)'**
  String get timeFilterYearsHeader;

  /// No description provided for @timeFilterCustomRangeButton.
  ///
  /// In en, this message translates to:
  /// **'Custom Range…'**
  String get timeFilterCustomRangeButton;

  /// No description provided for @timeFilterYearFlightsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} flights'**
  String timeFilterYearFlightsCount(int count);

  /// No description provided for @airportFilterDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter by Airports'**
  String get airportFilterDialogTitle;

  /// No description provided for @airportFilterSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search IATA, city, or country…'**
  String get airportFilterSearchHint;

  /// No description provided for @airportFilterNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching airports.'**
  String get airportFilterNoMatches;

  /// No description provided for @airportFilterCountAll.
  ///
  /// In en, this message translates to:
  /// **'{total} AIRPORTS'**
  String airportFilterCountAll(int total);

  /// No description provided for @airportFilterCountFiltered.
  ///
  /// In en, this message translates to:
  /// **'{shown} OF {total} AIRPORTS'**
  String airportFilterCountFiltered(int shown, int total);

  /// No description provided for @actionOpenWallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get actionOpenWallet;

  /// No description provided for @tooltipOpenWallet.
  ///
  /// In en, this message translates to:
  /// **'Open Google Wallet'**
  String get tooltipOpenWallet;

  /// No description provided for @snackWalletOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open Wallet on this device.'**
  String get snackWalletOpenFailed;

  /// No description provided for @tooltipBoardingPass.
  ///
  /// In en, this message translates to:
  /// **'Scan / Import Boarding Pass'**
  String get tooltipBoardingPass;

  /// No description provided for @menuBoardingPass.
  ///
  /// In en, this message translates to:
  /// **'Boarding Pass (.pkpass / BCBP)…'**
  String get menuBoardingPass;

  /// No description provided for @boardingPassTitle.
  ///
  /// In en, this message translates to:
  /// **'Import Boarding Pass'**
  String get boardingPassTitle;

  /// No description provided for @boardingPassSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Offline IATA BCBP barcode · .pkpass · Screenshot scan'**
  String get boardingPassSubtitle;

  /// No description provided for @boardingPassPickFileCta.
  ///
  /// In en, this message translates to:
  /// **'Pick Screenshot or .pkpass File'**
  String get boardingPassPickFileCta;

  /// No description provided for @boardingPassPasteLabel.
  ///
  /// In en, this message translates to:
  /// **'Or paste IATA BCBP barcode text (starts with M1…)'**
  String get boardingPassPasteLabel;

  /// No description provided for @boardingPassPasteHint.
  ///
  /// In en, this message translates to:
  /// **'M1DOE/JANE            EABC123 SFOPTYCM 0209 …'**
  String get boardingPassPasteHint;

  /// No description provided for @boardingPassTrySample.
  ///
  /// In en, this message translates to:
  /// **'Try Sample Pass'**
  String get boardingPassTrySample;

  /// No description provided for @boardingPassParsedHeader.
  ///
  /// In en, this message translates to:
  /// **'CONFIRM FLIGHT TO LOG'**
  String get boardingPassParsedHeader;

  /// No description provided for @boardingPassDateHint.
  ///
  /// In en, this message translates to:
  /// **'Tap date to adjust year if needed'**
  String get boardingPassDateHint;

  /// No description provided for @boardingPassConfirmOne.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Log Flight'**
  String get boardingPassConfirmOne;

  /// No description provided for @boardingPassConfirmMany.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Log {count} Flights'**
  String boardingPassConfirmMany(int count);

  /// No description provided for @boardingPassInvalidError.
  ///
  /// In en, this message translates to:
  /// **'No valid IATA BCBP boarding pass barcode found.'**
  String get boardingPassInvalidError;

  /// No description provided for @boardingPassNoBarcodeInImage.
  ///
  /// In en, this message translates to:
  /// **'No Aztec/QR/PDF417 barcode detected in that image. Try a sharper screenshot or a .pkpass file.'**
  String get boardingPassNoBarcodeInImage;

  /// No description provided for @boardingPassImageUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Direct image barcode scanning requires Chrome/Edge on Android or Desktop. Upload a .pkpass file or paste the barcode text from Google Lens below.'**
  String get boardingPassImageUnsupported;

  /// No description provided for @snackLoggedBoardingPass.
  ///
  /// In en, this message translates to:
  /// **'Logged {count} flight(s) from boarding pass.'**
  String snackLoggedBoardingPass(int count);

  /// No description provided for @tooltipMapStyle.
  ///
  /// In en, this message translates to:
  /// **'Map Style'**
  String get tooltipMapStyle;

  /// No description provided for @tooltipWeatherLayers.
  ///
  /// In en, this message translates to:
  /// **'Weather Radar Layers'**
  String get tooltipWeatherLayers;

  /// No description provided for @tooltipDayNightTerminator.
  ///
  /// In en, this message translates to:
  /// **'Day / Night Terminator'**
  String get tooltipDayNightTerminator;

  /// No description provided for @mapStyleSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Map Style'**
  String get mapStyleSheetTitle;

  /// No description provided for @mapStyleSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keyless Esri basemaps'**
  String get mapStyleSheetSubtitle;

  /// No description provided for @mapStyleAdaptive.
  ///
  /// In en, this message translates to:
  /// **'Adaptive Canvas'**
  String get mapStyleAdaptive;

  /// No description provided for @mapStyleAdaptiveDesc.
  ///
  /// In en, this message translates to:
  /// **'Auto-matches Dark & Light departure board themes'**
  String get mapStyleAdaptiveDesc;

  /// No description provided for @mapStyleSatellite.
  ///
  /// In en, this message translates to:
  /// **'Satellite Imagery'**
  String get mapStyleSatellite;

  /// No description provided for @mapStyleSatelliteDesc.
  ///
  /// In en, this message translates to:
  /// **'High-resolution keyless Esri World Imagery'**
  String get mapStyleSatelliteDesc;

  /// No description provided for @mapStyleTerrain.
  ///
  /// In en, this message translates to:
  /// **'Terrain & Physical'**
  String get mapStyleTerrain;

  /// No description provided for @mapStyleTerrainDesc.
  ///
  /// In en, this message translates to:
  /// **'Topographic relief and physical elevation shading'**
  String get mapStyleTerrainDesc;

  /// No description provided for @weatherLayersTitle.
  ///
  /// In en, this message translates to:
  /// **'Weather Layers'**
  String get weatherLayersTitle;

  /// No description provided for @weatherLayersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keyless live precipitation radar overlays'**
  String get weatherLayersSubtitle;

  /// No description provided for @weatherLayerOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get weatherLayerOff;

  /// No description provided for @weatherLayerOffDesc.
  ///
  /// In en, this message translates to:
  /// **'Clean vector flight map without radar overlay'**
  String get weatherLayerOffDesc;

  /// No description provided for @weatherLayerRainViewer.
  ///
  /// In en, this message translates to:
  /// **'RainViewer Global Radar'**
  String get weatherLayerRainViewer;

  /// No description provided for @weatherLayerRainViewerDesc.
  ///
  /// In en, this message translates to:
  /// **'Worldwide precipitation radar composite (keyless)'**
  String get weatherLayerRainViewerDesc;

  /// No description provided for @weatherLayerNoaaNexrad.
  ///
  /// In en, this message translates to:
  /// **'NOAA / IEM US NEXRAD'**
  String get weatherLayerNoaaNexrad;

  /// No description provided for @weatherLayerNoaaNexradDesc.
  ///
  /// In en, this message translates to:
  /// **'High-res US Doppler reflectivity composite (keyless)'**
  String get weatherLayerNoaaNexradDesc;

  /// No description provided for @weatherLegendRain.
  ///
  /// In en, this message translates to:
  /// **'Rain'**
  String get weatherLegendRain;

  /// No description provided for @weatherLegendSnow.
  ///
  /// In en, this message translates to:
  /// **'Snow'**
  String get weatherLegendSnow;

  /// No description provided for @weatherLegendLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get weatherLegendLight;

  /// No description provided for @weatherLegendHeavy.
  ///
  /// In en, this message translates to:
  /// **'Heavy'**
  String get weatherLegendHeavy;

  /// No description provided for @weatherRadarLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading live radar…'**
  String get weatherRadarLoading;

  /// No description provided for @weatherRadarUpdated.
  ///
  /// In en, this message translates to:
  /// **'Radar frame ready'**
  String get weatherRadarUpdated;

  /// No description provided for @tooltipControlTower.
  ///
  /// In en, this message translates to:
  /// **'Control Tower · Airport Status'**
  String get tooltipControlTower;

  /// No description provided for @airportsSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Airport Status'**
  String get airportsSheetTitle;

  /// No description provided for @airportsSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keyless FAA NAS delays & Open-Meteo aviation risk'**
  String get airportsSheetSubtitle;

  /// No description provided for @airportsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search IATA, city, or airport…'**
  String get airportsSearchHint;

  /// No description provided for @airportsRegionAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get airportsRegionAll;

  /// No description provided for @airportsRegionFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get airportsRegionFavorites;

  /// No description provided for @airportsRegionNorthAmerica.
  ///
  /// In en, this message translates to:
  /// **'North America'**
  String get airportsRegionNorthAmerica;

  /// No description provided for @airportsRegionLatinAmerica.
  ///
  /// In en, this message translates to:
  /// **'Latin America'**
  String get airportsRegionLatinAmerica;

  /// No description provided for @airportsRegionEurope.
  ///
  /// In en, this message translates to:
  /// **'Europe'**
  String get airportsRegionEurope;

  /// No description provided for @airportsRegionAsiaPacific.
  ///
  /// In en, this message translates to:
  /// **'Asia-Pacific'**
  String get airportsRegionAsiaPacific;

  /// No description provided for @airportStatusNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get airportStatusNormal;

  /// No description provided for @airportStatusDelays.
  ///
  /// In en, this message translates to:
  /// **'Delays'**
  String get airportStatusDelays;

  /// No description provided for @airportStatusDisrupted.
  ///
  /// In en, this message translates to:
  /// **'Disrupted'**
  String get airportStatusDisrupted;

  /// No description provided for @airportStatusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Tap refresh'**
  String get airportStatusUnknown;

  /// No description provided for @airportStatusMapDots.
  ///
  /// In en, this message translates to:
  /// **'Map Dots'**
  String get airportStatusMapDots;

  /// No description provided for @airportStatusRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get airportStatusRefresh;

  /// No description provided for @airportStatusEmptyFavorites.
  ///
  /// In en, this message translates to:
  /// **'Tap ☆ on any airport to pin your favorite hubs here.'**
  String get airportStatusEmptyFavorites;

  /// No description provided for @airportStatusSourceFaa.
  ///
  /// In en, this message translates to:
  /// **'FAA NAS'**
  String get airportStatusSourceFaa;

  /// No description provided for @airportStatusSourceOpenMeteo.
  ///
  /// In en, this message translates to:
  /// **'Open-Meteo'**
  String get airportStatusSourceOpenMeteo;

  /// No description provided for @airportStatusFilterFlights.
  ///
  /// In en, this message translates to:
  /// **'Filter Flights'**
  String get airportStatusFilterFlights;

  /// No description provided for @airportStatusFavoriteAdded.
  ///
  /// In en, this message translates to:
  /// **'Added {iata} to Favorite Airports.'**
  String airportStatusFavoriteAdded(String iata);

  /// No description provided for @airportStatusFavoriteRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed {iata} from Favorite Airports.'**
  String airportStatusFavoriteRemoved(String iata);

  /// No description provided for @airportStatusNormalOps.
  ///
  /// In en, this message translates to:
  /// **'Normal operations'**
  String get airportStatusNormalOps;

  /// No description provided for @yearInReviewBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Your {year} Passport'**
  String yearInReviewBannerTitle(int year);

  /// No description provided for @yearInReviewBannerAction.
  ///
  /// In en, this message translates to:
  /// **'View Year in Review'**
  String get yearInReviewBannerAction;

  /// No description provided for @yearInReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'{year} Year in Review'**
  String yearInReviewTitle(int year);

  /// No description provided for @yearInReviewAllTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'All-Time Passport Card'**
  String get yearInReviewAllTimeTitle;

  /// No description provided for @yearInReviewPassportEyebrow.
  ///
  /// In en, this message translates to:
  /// **'FLIGHT PASSPORT · YEAR IN REVIEW'**
  String get yearInReviewPassportEyebrow;

  /// No description provided for @yearInReviewExportPng.
  ///
  /// In en, this message translates to:
  /// **'Share / Save PNG'**
  String get yearInReviewExportPng;

  /// No description provided for @yearInReviewExporting.
  ///
  /// In en, this message translates to:
  /// **'Rendering PNG…'**
  String get yearInReviewExporting;

  /// No description provided for @yearInReviewExportedWeb.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {filename}.'**
  String yearInReviewExportedWeb(String filename);

  /// No description provided for @yearInReviewExportedFile.
  ///
  /// In en, this message translates to:
  /// **'Saved Passport PNG to {path}'**
  String yearInReviewExportedFile(String path);

  /// No description provided for @yearInReviewExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not export Passport image.'**
  String get yearInReviewExportFailed;

  /// No description provided for @yearInReviewTopAirline.
  ///
  /// In en, this message translates to:
  /// **'Top Airline'**
  String get yearInReviewTopAirline;

  /// No description provided for @yearInReviewCollapseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Collapse banner'**
  String get yearInReviewCollapseTooltip;

  /// No description provided for @yearInReviewExpandTooltip.
  ///
  /// In en, this message translates to:
  /// **'Expand Year in Review'**
  String get yearInReviewExpandTooltip;

  /// No description provided for @navMyFlights.
  ///
  /// In en, this message translates to:
  /// **'My Flights'**
  String get navMyFlights;

  /// No description provided for @navPassport.
  ///
  /// In en, this message translates to:
  /// **'Passport'**
  String get navPassport;

  /// No description provided for @navAirports.
  ///
  /// In en, this message translates to:
  /// **'Airports'**
  String get navAirports;

  /// No description provided for @tooltipQuickSearch.
  ///
  /// In en, this message translates to:
  /// **'Quick Search & Jump'**
  String get tooltipQuickSearch;

  /// No description provided for @quickSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Search'**
  String get quickSearchTitle;

  /// No description provided for @quickSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search flights, airports, cities, or notes…'**
  String get quickSearchHint;

  /// No description provided for @quickSearchJumpHeader.
  ///
  /// In en, this message translates to:
  /// **'QUICK JUMP'**
  String get quickSearchJumpHeader;

  /// No description provided for @quickSearchFlightsHeader.
  ///
  /// In en, this message translates to:
  /// **'FLIGHTS'**
  String get quickSearchFlightsHeader;

  /// No description provided for @quickSearchAirportsHeader.
  ///
  /// In en, this message translates to:
  /// **'AIRPORTS'**
  String get quickSearchAirportsHeader;

  /// No description provided for @quickSearchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching flights, airports, or notes.'**
  String get quickSearchNoResults;

  /// No description provided for @quickJumpAddFlight.
  ///
  /// In en, this message translates to:
  /// **'Add Flight'**
  String get quickJumpAddFlight;

  /// No description provided for @quickJumpScanPass.
  ///
  /// In en, this message translates to:
  /// **'Scan Boarding Pass'**
  String get quickJumpScanPass;

  /// No description provided for @quickJumpImportNotes.
  ///
  /// In en, this message translates to:
  /// **'Import Notes / JSON'**
  String get quickJumpImportNotes;

  /// No description provided for @quickJumpYearInReview.
  ///
  /// In en, this message translates to:
  /// **'Year in Review'**
  String get quickJumpYearInReview;

  /// No description provided for @quickJumpAirportStatus.
  ///
  /// In en, this message translates to:
  /// **'Live Airport Status'**
  String get quickJumpAirportStatus;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
