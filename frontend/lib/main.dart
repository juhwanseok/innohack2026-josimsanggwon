import 'package:flutter/material.dart';
import 'design.dart';
import 'screen.dart';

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
      final route = (settings.name ?? '/').split('/').last;
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => FishingScreen(
          route: route.isEmpty ? 'home' : route,
          catalog: catalog,
          trip: trip,
        ),
      );
    },
  );
}
