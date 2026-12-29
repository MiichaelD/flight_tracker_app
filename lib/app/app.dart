import 'package:flutter/material.dart';

import '../features/flights/screens/flights_dashboard_screen.dart';
import 'theme/flighty_theme.dart';

/// Root Flight Tracker Flutter application widget.
class FlightTrackerApp extends StatelessWidget {
  const FlightTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flight Tracker',
      debugShowCheckedModeBanner: false,
      theme: FlightyTheme.dark(),
      home: const FlightsDashboardScreen(),
    );
  }
}
