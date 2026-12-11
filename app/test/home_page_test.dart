import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siaga_lokal/data/local_store.dart';
import 'package:siaga_lokal/data/mock_repository.dart';
import 'package:siaga_lokal/main.dart';
import 'package:siaga_lokal/services/location_service.dart';
import 'package:siaga_lokal/state/risk_controller.dart';

class _FakeLocation implements LocationService {
  _FakeLocation(this.result);
  final LocationResult result;
  @override
  Future<LocationResult> current() async => result;
}

Future<void> _pump(WidgetTester tester, LocationResult loc, {MockRiskRepository? repo}) async {
  SharedPreferences.setMockInitialValues({});
  final store = LocalStore();
  await tester.pumpWidget(SiagaApp(
    controller: RiskController(repository: repo ?? MockRiskRepository(delay: Duration.zero), store: store),
    store: store,
    location: _FakeLocation(loc),
    showMap: false,
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menampilkan data tiruan dengan atribusi, label mode tiruan, dan disclaimer', (tester) async {
    await _pump(tester, const LocationResult.ok(-7.54, 110.45));

    expect(find.textContaining('MODE DATA TIRUAN'), findsOneWidget);
    expect(find.textContaining('MAGELANG'), findsOneWidget);
    expect(find.textContaining('Diperbarui'), findsWidgets);
    // Disclaimer harus terlihat bersama data, tanpa perlu scroll ke footer.
    expect(find.textContaining('Bukan kanal peringatan resmi PVMBG'), findsOneWidget);
  });

  testWidgets('GPS ditolak: pesan jelas dan pilihan lokasi manual tetap ada', (tester) async {
    await _pump(tester, const LocationResult.fail(LocationFailure.denied));

    expect(find.textContaining('Izin lokasi ditolak'), findsOneWidget);
    expect(find.text('Pilih lokasi'), findsOneWidget);

    await tester.tap(find.text('Pilih lokasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Karangasem, Bali'));
    await tester.pumpAndSettle();

    expect(find.textContaining('KARANGASEM'), findsOneWidget);
  });

  testWidgets('titik tanpa zona rawan tidak diklaim aman', (tester) async {
    await _pump(tester, const LocationResult.ok(-6.9, 107.6)); // Bandung (data tiruan: tanpa zona)

    expect(find.textContaining('bukan jaminan keamanan'), findsOneWidget);
  });

  testWidgets('API mati tanpa snapshot: tampil galat dan tombol coba lagi', (tester) async {
    await _pump(
      tester,
      const LocationResult.ok(-7.54, 110.45),
      repo: MockRiskRepository(failing: true, delay: Duration.zero),
    );

    expect(find.textContaining('belum ada data tersimpan'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });
}
