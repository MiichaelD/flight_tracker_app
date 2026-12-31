// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Rastreador de Vuelos';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Predeterminado del sistema';

  @override
  String get languageSystemSubtitle =>
      'Usar el idioma del dispositivo o navegador';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Español';

  @override
  String languageUpdated(String language) {
    return 'Idioma cambiado a $language.';
  }

  @override
  String get tooltipCloudSyncOff =>
      'Sincronización con Google Drive (desactivada)';

  @override
  String tooltipCloudSyncStatus(String status) {
    return 'Sincronización con Google Drive ($status)';
  }

  @override
  String get tooltipRefreshFeed => 'Actualizar Google Doc vinculado';

  @override
  String get tooltipToggleMap => 'Mostrar / Ocultar mapa';

  @override
  String get tooltipImport => 'Importar notas o JSON';

  @override
  String get tooltipAddFlight => 'Agregar vuelo';

  @override
  String get tooltipLanguage => 'Cambiar idioma';

  @override
  String get tooltipDataOptions => 'Opciones de datos';

  @override
  String get tooltipFlightDetailsEdit => 'Detalles y edición del vuelo';

  @override
  String get tooltipFocusSelectedRoute => 'Centrar ruta seleccionada';

  @override
  String get tooltipShowAllRoutes => 'Mostrar todas las rutas';

  @override
  String get menuCloudSync => 'Sincronización con Google Drive…';

  @override
  String get menuLanguage => 'Idioma…';

  @override
  String get menuExportJson => 'Copiar respaldo JSON';

  @override
  String get menuExportSql => 'Copiar volcado SQLite (.sql)';

  @override
  String get menuLoadDemo => 'Cargar demo de ejemplo';

  @override
  String get menuClearAll => 'Borrar todos los vuelos';

  @override
  String get snackFlightUpdated => 'Vuelo actualizado.';

  @override
  String get snackFlightDeleted => 'Vuelo eliminado.';

  @override
  String snackImportedFlights(int count, int miles) {
    return 'Se importaron $count vuelos ($miles mi).';
  }

  @override
  String snackSyncedGoogleDoc(int count) {
    return 'Se sincronizaron $count vuelos desde Google Doc.';
  }

  @override
  String snackSyncFailed(String error) {
    return 'Error de sincronización: $error';
  }

  @override
  String get snackCopiedJson =>
      'flighty_backup_v1.json copiado al portapapeles.';

  @override
  String get snackCopiedSql => 'Volcado SQLite (.sql) copiado al portapapeles.';

  @override
  String get snackCopyFailed =>
      'No se pudo copiar automáticamente — selecciona y copia abajo.';

  @override
  String get emptyEyebrow => 'TABLERO DE SALIDAS LISTO';

  @override
  String get emptyTitle => 'Carga tus vuelos';

  @override
  String get emptyBody =>
      'Esta app no incluye datos personales. Pega tus notas de vuelos o un respaldo JSON para llenar tu tablero de salidas y tu mapa global de gran círculo.';

  @override
  String get emptyCtaImport => 'Importar desde Google Docs / Notas';

  @override
  String get emptyCtaAdd => 'Agregar un vuelo manualmente';

  @override
  String get emptyCtaDemo => 'Probar vuelos de demo (Vista de 15 estados)';

  @override
  String get demoBannerText =>
      'Vuelos de demo cargados. Importa tus propias notas o JSON cuando quieras.';

  @override
  String get demoBannerImport => 'Importar';

  @override
  String get noFlightsInDateRange => 'No hay vuelos en este rango de fechas.';

  @override
  String get resetToAllTime => 'Ver todo el historial';

  @override
  String get filterAll => 'Todos';

  @override
  String get filterUpcoming => 'Próximos';

  @override
  String get filterLogbook => 'Bitácora';

  @override
  String flightsShownCount(int count) {
    return '$count MOSTRADOS';
  }

  @override
  String get noFlightsInFilterView => 'No hay vuelos en esta vista.';

  @override
  String get dateSliceTitle => 'FILTRO DE FECHAS';

  @override
  String get dateSliceAllTimeUpper => 'TODO';

  @override
  String get dateSliceAllTime => 'Todo';

  @override
  String dateSliceYtd(int year) {
    return '$year YTD';
  }

  @override
  String get dateSliceLast12M => 'Últimos 12M';

  @override
  String get dateSliceCustom => 'Rango...';

  @override
  String get dateSliceCustomActive => 'Rango ✓';

  @override
  String get dateSliceReset => 'RESTABLECER';

  @override
  String get dateSlicePickerHelp => 'FILTRAR VUELOS POR RANGO DE FECHAS';

  @override
  String get dateSlicePickerSave => 'APLICAR';

  @override
  String dateSliceFrom(String date) {
    return 'DESDE $date';
  }

  @override
  String dateSliceTo(String date) {
    return 'HASTA $date';
  }

  @override
  String get mapReadyHud => 'MAPA DE GRAN CÍRCULO LISTO';

  @override
  String get mapEmptyPrompt =>
      'IMPORTA NOTAS, AGREGA UN VUELO O CARGA EL MODO DEMO';

  @override
  String mapStatsHud(int flights, int airports, String miles) {
    return '$flights VUELOS · $airports AEROPUERTOS · $miles MI';
  }

  @override
  String get simulatorTitle => 'MOTOR INTELIGENTE DE 15 ESTADOS';

  @override
  String get simulatorLiveAuto => 'AUTO EN VIVO';

  @override
  String get simulatorSimulating => 'SIMULANDO';

  @override
  String get simulatorAuto => 'Auto';

  @override
  String get phaseFarOut => 'Anticipado (>24h)';

  @override
  String get phaseCheckInOpen => 'Ventana de Check-In';

  @override
  String get phaseHeadToAirport => 'Rumbo al aeropuerto';

  @override
  String get phaseInboundTracking => 'Avión entrante';

  @override
  String get phaseAtGate => 'En puerta';

  @override
  String get phaseBoardingActive => 'Abordaje activo';

  @override
  String get phaseTaxiingDeparture => 'Rodaje y despegue';

  @override
  String get phaseAirborneClimb => 'Ascenso en vuelo';

  @override
  String get phaseInFlightCruising => 'En crucero';

  @override
  String get phaseDescentApproach => 'Descenso y aprox.';

  @override
  String get phaseLandedTaxiToGate => 'Aterrizado y rodaje';

  @override
  String get phaseConnectionAssistant => 'Asistente de conexión';

  @override
  String get phaseBaggageClaim => 'Reclamo de equipaje';

  @override
  String get phaseTripCompleted => 'Viaje completado';

  @override
  String get phaseDisrupted => 'Retraso / Cancelación';

  @override
  String get addFlightTitle => 'Agregar viaje / vuelo';

  @override
  String get addFlightInferFromNumber => 'Inferir por #';

  @override
  String get addFlightAirlineOpt => 'Aerolínea (opc.)';

  @override
  String get addFlightNumberOpt => 'Vuelo # (opc.)';

  @override
  String get addFlightOriginIata => 'IATA origen';

  @override
  String get addFlightDestIata => 'IATA destino';

  @override
  String get addFlightDateTimeHeader => 'FECHA Y HORA OPCIONAL (UTC)';

  @override
  String get addFlightTimeOptional => 'Hora: Opcional';

  @override
  String get addFlightSave => 'Guardar vuelo';

  @override
  String get deleteFlightTitle => '¿Eliminar vuelo?';

  @override
  String deleteFlightPrompt(String route, String date) {
    return '¿Quitar $route ($date) de tu lista?';
  }

  @override
  String get actionCancel => 'Cancelar';

  @override
  String get actionDelete => 'Eliminar';

  @override
  String get actionSave => 'Guardar';

  @override
  String get importTitle => 'Cargar datos de vuelos';

  @override
  String get importTabFile => 'Drive / Archivo';

  @override
  String get importTabUrl => 'URL Docs / Keep';

  @override
  String get importTabPaste => 'Pegar';

  @override
  String get cloudSyncTitle => 'Sincronización con Google Drive';

  @override
  String get cloudSyncSubtitle => 'appDataFolder privado · Respaldo opcional';

  @override
  String get cloudSyncEnableTitle => 'Activar sincronización con Google Drive';

  @override
  String get cloudSyncEnableSubtitle =>
      'Desactivada por defecto. Sincroniza tus vuelos en la carpeta oculta appDataFolder sin acceder a tus archivos normales de Drive.';

  @override
  String get cloudSyncAutoTitle =>
      'Sincronizar cambios locales automáticamente';

  @override
  String get cloudSyncAutoSubtitle =>
      'Combina y respalda automáticamente al agregar, editar, importar o eliminar vuelos.';

  @override
  String get cloudSyncDemoWarning =>
      'El modo demo está activo. Los vuelos de ejemplo nunca se suben a Google Drive.';

  @override
  String get cloudSyncAccountLabel => 'CUENTA';

  @override
  String get cloudSyncLastSyncedLabel => 'ÚLTIMA SINCRONIZACIÓN';

  @override
  String get cloudSyncLocalFlightsLabel => 'VUELOS LOCALES';

  @override
  String get cloudSyncConnected => 'Conectada';

  @override
  String get cloudSyncNotSignedIn => 'Sin iniciar sesión';

  @override
  String get cloudSyncNever => 'Nunca';

  @override
  String get cloudSyncDemoPaused => 'Modo demo (en pausa)';

  @override
  String get cloudSyncSyncNow => 'Sincronizar ahora';

  @override
  String get cloudSyncSyncing => 'Sincronizando…';

  @override
  String get cloudSyncSignOut => 'Cerrar sesión';

  @override
  String get cloudSyncClearBackup => 'Borrar respaldo en la nube';

  @override
  String get cloudSyncClearDialogTitle => '¿Borrar respaldo de Google Drive?';

  @override
  String get cloudSyncClearDialogBody =>
      'Esto elimina permanentemente flighty_backup_v1.json de tu carpeta oculta appDataFolder en Google Drive y desactiva la sincronización.\n\nTus vuelos locales en este dispositivo NO se eliminarán.';

  @override
  String get cloudSyncClearDialogConfirm => 'Eliminar respaldo';

  @override
  String get cloudSyncAdvancedWeb =>
      'ID de cliente OAuth Web (requerido en navegador)';

  @override
  String get cloudSyncAdvancedOther => 'Avanzado: ID de cliente OAuth Web';

  @override
  String get cloudSyncClientIdLabel => 'ID de cliente OAuth Web de Google';

  @override
  String get cloudSyncFooterHint =>
      'También puedes consultar el tamaño de los datos ocultos o borrarlos en cualquier momento en drive.google.com → Configuración → Administrar aplicaciones.';

  @override
  String get cloudSyncDisabledSnack =>
      'Sincronización con Google Drive desactivada. Los vuelos locales siguen en este dispositivo.';

  @override
  String get cloudSyncSignedOutSnack =>
      'Se cerró la sesión de Google Drive y se desactivó la sincronización.';

  @override
  String get cloudSyncClientIdCleared => 'ID de cliente OAuth Web borrado.';

  @override
  String get cloudSyncClientIdSaved => 'ID de cliente OAuth Web guardado.';

  @override
  String get cloudSyncStatusDisabled => 'DESACTIVADA';

  @override
  String get cloudSyncStatusSigningIn => 'INICIANDO SESIÓN';

  @override
  String get cloudSyncStatusSyncing => 'SINCRONIZANDO';

  @override
  String get cloudSyncStatusSynced => 'SINCRONIZADA';

  @override
  String get cloudSyncStatusOffline => 'SIN CONEXIÓN';

  @override
  String get cloudSyncStatusConflict => 'CONFLICTO';

  @override
  String get cloudSyncStatusError => 'ERROR';

  @override
  String get cloudSyncStatusEnabled => 'ACTIVADA';

  @override
  String get tooltipPassport => 'Pasaporte y estadísticas';

  @override
  String get tooltipLiveActivity => 'Actividad en vivo y notificaciones';

  @override
  String get menuPassport => 'Pasaporte y estadísticas…';

  @override
  String get menuLiveActivity => 'Actividad en vivo / Notificación…';

  @override
  String get passportTitle => 'Pasaporte de Vuelos';

  @override
  String get passportEyebrow => 'BITÁCORA DE VUELOS · PASAPORTE';

  @override
  String get passportCopySummary => 'Copiar resumen del pasaporte';

  @override
  String get passportCopiedSnack =>
      'Resumen del pasaporte copiado al portapapeles.';

  @override
  String get passportEmptyTitle => 'Aún no hay vuelos registrados';

  @override
  String get passportEmptyBody =>
      'Importa tu historial de vuelos o agrega viajes para desbloquear tus millas acumuladas, sellos de aeropuertos y estadísticas de aeronaves.';

  @override
  String get passportFlights => 'Vuelos';

  @override
  String get passportDistance => 'Distancia';

  @override
  String get passportAirports => 'Aeropuertos';

  @override
  String get passportCountries => 'Países';

  @override
  String get passportFlightTime => 'Tiempo de vuelo';

  @override
  String get passportEarthLaps => 'Vueltas a la Tierra';

  @override
  String get passportToMoon => 'Distancia a la Luna';

  @override
  String get passportLongestFlight => 'Vuelo más largo';

  @override
  String get passportShortestFlight => 'Vuelo más corto';

  @override
  String get passportTopRoute => 'Ruta frecuente';

  @override
  String get passportTopAirport => 'Aeropuerto principal';

  @override
  String get passportYearlyMiles => 'Millas por año';

  @override
  String get passportAirportStamps => 'Sellos de aeropuertos';

  @override
  String get passportAirlines => 'Aerolíneas';

  @override
  String get passportAircraftTypes => 'Tipos de aeronaves';

  @override
  String get liveActivityTitle => 'Actividad de vuelo en vivo';

  @override
  String get liveActivityPlatformIos =>
      'Live Activity en pantalla de bloqueo y Dynamic Island (iOS)';

  @override
  String get liveActivityPlatformAndroid =>
      'Notificación persistente en primer plano (Android)';

  @override
  String get liveActivityPlatformMobile => 'Telemetría en pantalla de bloqueo';

  @override
  String get liveActivityPlatformWeb =>
      'Vista previa en vivo (activo nativamente en Android e iOS)';

  @override
  String get liveActivityBadgeLive => 'EN VIVO';

  @override
  String get liveActivityBadgeOff => 'INACTIVO';

  @override
  String get liveActivityEnableTitle => 'Activar seguimiento en vivo';

  @override
  String get liveActivityEnableSubtitle =>
      'Preferencia opcional. Mantiene la cuenta regresiva, puerta y progreso del vuelo seleccionado en tu pantalla de bloqueo.';

  @override
  String get liveActivityPreviewHeader => 'Vista previa de pantalla de bloqueo';

  @override
  String get liveActivityNoFlightSelected =>
      'Selecciona o agrega un vuelo para previsualizar y fijar la telemetría en vivo.';

  @override
  String get liveActivityPinSelected => 'Fijar vuelo seleccionado';

  @override
  String get liveActivityStop => 'Detener';

  @override
  String liveActivityPinnedSnack(String route) {
    return 'Se fijó $route a la telemetría en vivo.';
  }

  @override
  String get liveActivityStoppedSnack => 'Se detuvo la telemetría en vivo.';

  @override
  String get actionClear => 'Limpiar';

  @override
  String get actionCopy => 'Copiar';

  @override
  String get actionDone => 'Listo';

  @override
  String get passportManualCopyHint =>
      'Selecciona y copia el resumen arriba si tu navegador restringe el portapapeles automático por HTTP.';

  @override
  String get passportTapToFilterHint =>
      'Toca cualquier sello de aeropuerto, ruta, hub o año para apilar filtros.';

  @override
  String passportSelectedCount(int count) {
    return '$count SELECCIONADOS';
  }

  @override
  String passportViewMatchingFlights(int count) {
    return 'Ver $count vuelos coincidentes';
  }

  @override
  String get activeFiltersLabel => 'FILTROS ACTIVOS';

  @override
  String get noFlightsMatchingFilters =>
      'No hay vuelos que coincidan con los filtros activos.';

  @override
  String get resetAllFilters => 'Restablecer filtros';

  @override
  String get themeTitle => 'Tema';

  @override
  String get themeSystem => 'Predeterminado del sistema';

  @override
  String get themeSystemSubtitle =>
      'Usar la apariencia del dispositivo o navegador';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeLightSubtitle =>
      'Tablero de salidas de alto contraste para día';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get themeDarkSubtitle => 'Modo oscuro clásico de cabina';

  @override
  String get tooltipTheme => 'Cambiar tema';

  @override
  String get menuTheme => 'Tema…';

  @override
  String get menuFlightIntel => 'Clima y datos en vivo…';

  @override
  String get intelTitle => 'Inteligencia de vuelo';

  @override
  String get intelSubtitle =>
      'Clima Open-Meteo sin clave · OpenSky ADS-B · API opcional';

  @override
  String get intelWeatherToggleTitle => 'Activar clima aeronáutico';

  @override
  String get intelWeatherToggleSubtitle =>
      'Obtiene temperaturas, vientos y riesgo de retraso VFR/IFR sin clave API.';

  @override
  String get intelWeatherHeader => 'CLIMA DE RUTA';

  @override
  String get intelRefresh => 'ACTUALIZAR';

  @override
  String get intelWeatherDisabledNote =>
      'El clima aeronáutico está desactivado. Actívalo arriba para consultar condiciones en vivo.';

  @override
  String get intelLoadingWeather => 'Cargando clima de aeropuertos…';

  @override
  String get intelNoWeatherYet =>
      'Toca ACTUALIZAR para consultar el clima de origen y destino.';

  @override
  String get intelDelayRisk => 'RIESGO DE RETRASO';

  @override
  String intelEnrichCta(String designator) {
    return 'Enriquecer datos de $designator';
  }

  @override
  String get intelEnriching => 'Buscando vuelo…';

  @override
  String get intelAdvancedApiTitle =>
      'Opcional: clave API de AviationStack (puertas, terminales, matrícula)';

  @override
  String get intelApiKeyLabel => 'Clave de acceso AviationStack';

  @override
  String get airportFilterTitle => 'AEROPUERTOS';

  @override
  String get filterTime => 'Tiempo';

  @override
  String get filterAirports => 'Aeropuertos';

  @override
  String filterAirportsCount(int count) {
    return '$count aeropuertos';
  }

  @override
  String get actionClearAll => 'Limpiar todo';

  @override
  String get timeFilterDialogTitle => 'Filtrar por tiempo';

  @override
  String get timeFilterPresetsHeader => 'ATAJOS Y RANGO PERSONALIZADO';

  @override
  String get timeFilterYearsHeader => 'AÑOS (SELECCIÓN MÚLTIPLE)';

  @override
  String get timeFilterCustomRangeButton => 'Rango personalizado…';

  @override
  String timeFilterYearFlightsCount(int count) {
    return '$count vuelos';
  }

  @override
  String get airportFilterDialogTitle => 'Filtrar por aeropuertos';

  @override
  String get airportFilterSearchHint => 'Buscar IATA, ciudad o país…';

  @override
  String get airportFilterNoMatches => 'No se encontraron aeropuertos.';

  @override
  String airportFilterCountAll(int total) {
    return '$total AEROPUERTOS';
  }

  @override
  String airportFilterCountFiltered(int shown, int total) {
    return '$shown DE $total AEROPUERTOS';
  }

  @override
  String get actionOpenWallet => 'Wallet';

  @override
  String get tooltipOpenWallet => 'Abrir Google Wallet';

  @override
  String get snackWalletOpenFailed =>
      'No se pudo abrir Wallet en este dispositivo.';

  @override
  String get tooltipBoardingPass => 'Escanear / Importar pase de abordar';

  @override
  String get menuBoardingPass => 'Pase de abordar (.pkpass / BCBP)…';

  @override
  String get boardingPassTitle => 'Importar pase de abordar';

  @override
  String get boardingPassSubtitle =>
      'Código IATA BCBP sin conexión · .pkpass · Captura de pantalla';

  @override
  String get boardingPassPickFileCta => 'Elegir captura o archivo .pkpass';

  @override
  String get boardingPassPasteLabel =>
      'O pega el texto del código IATA BCBP (inicia con M1…)';

  @override
  String get boardingPassPasteHint =>
      'M1DOE/JANE            EABC123 SFOPTYCM 0209 …';

  @override
  String get boardingPassTrySample => 'Probar pase de ejemplo';

  @override
  String get boardingPassParsedHeader => 'CONFIRMAR VUELO A REGISTRAR';

  @override
  String get boardingPassDateHint =>
      'Toca la fecha para ajustar el año si es necesario';

  @override
  String get boardingPassConfirmOne => 'Confirmar y registrar vuelo';

  @override
  String boardingPassConfirmMany(int count) {
    return 'Confirmar y registrar $count vuelos';
  }

  @override
  String get boardingPassInvalidError =>
      'No se encontró un código de barras IATA BCBP válido.';

  @override
  String get boardingPassNoBarcodeInImage =>
      'No se detectó un código Aztec/QR/PDF417 en esa imagen. Prueba con una captura más nítida o un archivo .pkpass.';

  @override
  String get boardingPassImageUnsupported =>
      'El escaneo directo de imágenes requiere Chrome/Edge en Android o escritorio. Sube un archivo .pkpass o pega el texto escaneado con Google Lens abajo.';

  @override
  String snackLoggedBoardingPass(int count) {
    return 'Se registraron $count vuelo(s) desde el pase de abordar.';
  }

  @override
  String get tooltipMapStyle => 'Estilo de mapa';

  @override
  String get tooltipWeatherLayers => 'Capas de radar meteorológico';

  @override
  String get tooltipDayNightTerminator => 'Terminador día / noche';

  @override
  String get mapStyleSheetTitle => 'Estilo de mapa';

  @override
  String get mapStyleSheetSubtitle => 'Mapas base Esri sin clave';

  @override
  String get mapStyleAdaptive => 'Lienzo adaptable';

  @override
  String get mapStyleAdaptiveDesc =>
      'Se adapta automáticamente a los temas oscuro y claro';

  @override
  String get mapStyleSatellite => 'Satélite';

  @override
  String get mapStyleSatelliteDesc =>
      'Imágenes satelitales Esri World sin clave';

  @override
  String get mapStyleTerrain => 'Terreno y relieve';

  @override
  String get mapStyleTerrainDesc => 'Relieve topográfico y sombreado físico';

  @override
  String get weatherLayersTitle => 'Capas meteorológicas';

  @override
  String get weatherLayersSubtitle =>
      'Capas de radar de precipitación en vivo sin clave';

  @override
  String get weatherLayerOff => 'Desactivado';

  @override
  String get weatherLayerOffDesc => 'Mapa de vuelos limpio sin radar';

  @override
  String get weatherLayerRainViewer => 'Radar global RainViewer';

  @override
  String get weatherLayerRainViewerDesc =>
      'Compuesto global de radar de precipitación (sin clave)';

  @override
  String get weatherLayerNoaaNexrad => 'NOAA / IEM NEXRAD EE. UU.';

  @override
  String get weatherLayerNoaaNexradDesc =>
      'Radar Doppler de alta resolución en EE. UU. (sin clave)';

  @override
  String get weatherLegendRain => 'Lluvia';

  @override
  String get weatherLegendSnow => 'Nieve';

  @override
  String get weatherLegendLight => 'Ligera';

  @override
  String get weatherLegendHeavy => 'Fuerte';

  @override
  String get weatherRadarLoading => 'Cargando radar en vivo…';

  @override
  String get weatherRadarUpdated => 'Radar en vivo activo';

  @override
  String get tooltipControlTower => 'Torre de control · Estado de aeropuertos';

  @override
  String get airportsSheetTitle => 'Estado de aeropuertos';

  @override
  String get airportsSheetSubtitle =>
      'Retrasos FAA NAS y riesgo meteorológico Open-Meteo sin clave';

  @override
  String get airportsSearchHint => 'Buscar IATA, ciudad o aeropuerto…';

  @override
  String get airportsRegionAll => 'Todos';

  @override
  String get airportsRegionFavorites => 'Favoritos';

  @override
  String get airportsRegionNorthAmerica => 'Norteamérica';

  @override
  String get airportsRegionLatinAmerica => 'Latinoamérica';

  @override
  String get airportsRegionEurope => 'Europa';

  @override
  String get airportsRegionAsiaPacific => 'Asia-Pacífico';

  @override
  String get airportStatusNormal => 'Normal';

  @override
  String get airportStatusDelays => 'Retrasos';

  @override
  String get airportStatusDisrupted => 'Interrupciones';

  @override
  String get airportStatusUnknown => 'Toca actualizar';

  @override
  String get airportStatusMapDots => 'Puntos en mapa';

  @override
  String get airportStatusRefresh => 'Actualizar';

  @override
  String get airportStatusEmptyFavorites =>
      'Toca ☆ en cualquier aeropuerto para fijar tus favoritos aquí.';

  @override
  String get airportStatusSourceFaa => 'FAA NAS';

  @override
  String get airportStatusSourceOpenMeteo => 'Open-Meteo';

  @override
  String get airportStatusFilterFlights => 'Filtrar vuelos';

  @override
  String airportStatusFavoriteAdded(String iata) {
    return 'Se agregó $iata a aeropuertos favoritos.';
  }

  @override
  String airportStatusFavoriteRemoved(String iata) {
    return 'Se quitó $iata de aeropuertos favoritos.';
  }

  @override
  String get airportStatusNormalOps => 'Operaciones normales';

  @override
  String yearInReviewBannerTitle(int year) {
    return 'Tu Pasaporte $year';
  }

  @override
  String get yearInReviewBannerAction => 'Ver Resumen del Año';

  @override
  String yearInReviewTitle(int year) {
    return 'Resumen del Año $year';
  }

  @override
  String get yearInReviewAllTimeTitle => 'Tarjeta de Pasaporte Histórica';

  @override
  String get yearInReviewPassportEyebrow =>
      'PASAPORTE DE VUELOS · RESUMEN ANUAL';

  @override
  String get yearInReviewExportPng => 'Compartir / Guardar PNG';

  @override
  String get yearInReviewExporting => 'Generando PNG…';

  @override
  String yearInReviewExportedWeb(String filename) {
    return 'Se descargó $filename.';
  }

  @override
  String yearInReviewExportedFile(String path) {
    return 'PNG del pasaporte guardado en $path';
  }

  @override
  String get yearInReviewExportFailed =>
      'No se pudo exportar la imagen del pasaporte.';

  @override
  String get yearInReviewTopAirline => 'Aerolínea principal';

  @override
  String get yearInReviewCollapseTooltip => 'Contraer aviso';

  @override
  String get yearInReviewExpandTooltip => 'Expandir Resumen del Año';

  @override
  String get navMyFlights => 'Mis Vuelos';

  @override
  String get navPassport => 'Pasaporte';

  @override
  String get navAirports => 'Aeropuertos';

  @override
  String get tooltipQuickSearch => 'Búsqueda rápida y accesos';

  @override
  String get quickSearchTitle => 'Búsqueda rápida';

  @override
  String get quickSearchHint => 'Buscar vuelos, aeropuertos, ciudades o notas…';

  @override
  String get quickSearchJumpHeader => 'ACCESO RÁPIDO';

  @override
  String get quickSearchFlightsHeader => 'VUELOS';

  @override
  String get quickSearchAirportsHeader => 'AEROPUERTOS';

  @override
  String get quickSearchNoResults =>
      'No se encontraron vuelos, aeropuertos ni notas.';

  @override
  String get quickJumpAddFlight => 'Agregar vuelo';

  @override
  String get quickJumpScanPass => 'Escanear pase de abordar';

  @override
  String get quickJumpImportNotes => 'Importar notas / JSON';

  @override
  String get quickJumpYearInReview => 'Resumen del año';

  @override
  String get quickJumpAirportStatus => 'Estado de aeropuertos';
}
