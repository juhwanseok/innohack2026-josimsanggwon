import 'package:flutter/material.dart';
import 'aquarium.dart';
import 'booking.dart';
import 'design.dart';
import 'screen.dart';
import 'setup_guide.dart';
import 'trip.dart';

void main() => runApp(const FishingApp());

class FishingApp extends StatefulWidget {
  const FishingApp({super.key});
  @override
  State<FishingApp> createState() => _FishingAppState();
}

class _FishingAppState extends State<FishingApp> {
  final catalog = DesignCatalog();
  final trip = FishingTrip();

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '첫낚시',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'Noto Sans KR',
      colorSchemeSeed: const Color(0xff1f6fd0),
    ),
    onGenerateRoute: (settings) {
      final name = (settings.name ?? '/').split('/').last;
      final route = name.isEmpty ? 'home' : name;
      final step = route.startsWith('setup-step-')
          ? int.tryParse(route.substring('setup-step-'.length))
          : null;
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => switch (route) {
          // Screens built in code; every other route is a Figma JSON screen.
          'booking' => BookingScreen(trip: trip),
          'aquarium' => const AquariumScreen(),
          _ when step != null => SetupStepScreen(index: step, trip: trip),
          _ => FishingScreen(route: route, catalog: catalog, trip: trip),
        },
      );
    },
  );
}
