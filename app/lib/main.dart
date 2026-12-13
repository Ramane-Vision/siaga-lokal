import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'app_info.dart';
import 'config.dart';
import 'data/archive_client.dart';
import 'data/external_repository.dart';
import 'data/local_store.dart';
import 'data/mock_repository.dart';
import 'data/repository.dart';
import 'data/safe_points_repository.dart';
import 'services/location_service.dart';
import 'state/latest_controller.dart';
import 'state/risk_controller.dart';
import 'ui/home_page.dart';
import 'ui/motion/intro.dart';
import 'ui/theme.dart';

void main() {
  // Bila server tidak terjangkau, jatuh ke snapshot arsip bawaan (selalu berlabel "DATA ARSIP").
  final client = ArchiveClient(http.Client(), kApiBase, _arsipSekali);
  final RiskRepository repo = useMockData ? MockRiskRepository() : HttpRiskRepository(kApiBase, client: client);
  final store = LocalStore();
  runApp(SiagaApp(
    controller: RiskController(repository: repo, store: store),
    store: store,
    location: GeolocatorService(),
    latest: LatestController(repository: repo, store: store),
    safePoints: useMockData ? MockSafePointsRepository() : HttpSafePointsRepository(kApiBase, client: client),
    external: useMockData ? null : HttpExternalRepository(kApiBase, client: client),
    intro: true,
  ));
}

Future<ArchiveSnapshot>? _arsip;
Future<ArchiveSnapshot> _arsipSekali() => _arsip ??= ArchiveSnapshot.fromAsset();

class SiagaApp extends StatelessWidget {
  const SiagaApp({
    super.key,
    required this.controller,
    required this.store,
    required this.location,
    this.latest,
    this.safePoints,
    this.external,
    this.showMap = true,
    this.intro = false,
  });

  final RiskController controller;
  final LocalStore store;
  final LocationService location;
  final LatestController? latest;
  final SafePointsRepository? safePoints;
  final ExternalRepository? external;
  final bool showMap;
  final bool intro;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kAppName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      themeMode: ThemeMode.light,
      // Batasi pembesaran teks agar tata letak tidak pecah, tetap menghormati pengaturan aksesibilitas.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: 1, maxScaleFactor: 1.6)),
          child: child!,
        );
      },
      home: intro
          ? Intro(child: HomePage(controller: controller, store: store, location: location, latest: latest, safePoints: safePoints, external: external, showMap: showMap))
          : HomePage(controller: controller, store: store, location: location, latest: latest, safePoints: safePoints, external: external, showMap: showMap),
    );
  }
}
