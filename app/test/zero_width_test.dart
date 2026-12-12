import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siaga_lokal/data/local_store.dart';
import 'package:siaga_lokal/data/mock_repository.dart';
import 'package:siaga_lokal/main.dart';
import 'package:siaga_lokal/state/risk_controller.dart';
import 'package:siaga_lokal/services/location_service.dart';

class _NoLocation implements LocationService {
  @override
  Future<LocationResult> current() async => const LocationResult.fail(LocationFailure.denied);
}

void main() {
  // Saat pindah dari tab Peta di Android, satu layout berjalan dengan lebar 0.
  testWidgets('beranda tetap bisa dilayout saat lebarnya nol', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore();
    final controller = RiskController(repository: MockRiskRepository(delay: Duration.zero), store: store);
    controller.load(const SavedPlace('Malang', -7.97, 112.63));
    await tester.pump(const Duration(seconds: 1));
    tester.view.physicalSize = const Size(0, 2400);
    addTearDown(tester.view.reset);

    final errors = <String>[];
    final old = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d.exceptionAsString());
    await tester.pumpWidget(SiagaApp(controller: controller, store: store, location: _NoLocation(), showMap: false));
    await tester.pump(const Duration(seconds: 2));
    FlutterError.onError = old;

    expect(errors.where((e) => e.contains('negative')), isEmpty);
  });
}
