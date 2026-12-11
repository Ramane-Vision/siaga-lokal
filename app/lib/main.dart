import 'package:flutter/material.dart';

import 'app_info.dart';
import 'config.dart';
import 'data/local_store.dart';
import 'data/mock_repository.dart';
import 'data/repository.dart';
import 'services/location_service.dart';
import 'state/risk_controller.dart';
import 'ui/home_page.dart';

void main() {
  final RiskRepository repo = useMockData ? MockRiskRepository() : HttpRiskRepository(kApiBase);
  final store = LocalStore();
  runApp(SiagaApp(
    controller: RiskController(repository: repo, store: store),
    store: store,
    location: GeolocatorService(),
  ));
}

class SiagaApp extends StatelessWidget {
  const SiagaApp({
    super.key,
    required this.controller,
    required this.store,
    required this.location,
    this.showMap = true,
  });

  final RiskController controller;
  final LocalStore store;
  final LocationService location;
  final bool showMap;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kAppName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B5D4B)),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B5D4B), brightness: Brightness.dark),
        useMaterial3: true,
      ),
      home: HomePage(controller: controller, store: store, location: location, showMap: showMap),
    );
  }
}
