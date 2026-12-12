import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siaga_lokal/data/local_store.dart';
import 'package:siaga_lokal/data/mock_repository.dart';
import 'package:siaga_lokal/main.dart';
import 'package:siaga_lokal/models/latest.dart';
import 'package:siaga_lokal/services/location_service.dart';
import 'package:siaga_lokal/state/latest_controller.dart';
import 'package:siaga_lokal/state/risk_controller.dart';
import 'package:siaga_lokal/util/time_format.dart';

class _FakeLocation implements LocationService {
  @override
  Future<LocationResult> current() async => const LocationResult.ok(-7.54, 110.45);
}

Map<String, dynamic> _meta() => {
      'source': 'MAGMA Indonesia, PVMBG',
      'fetched_at': DateTime.now().toUtc().toIso8601String(),
      'stale': false,
      'disclaimer': 'x',
    };

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('LatestEvents', () {
    test('memetakan bentuk proyeksi backend', () {
      final e = LatestEvents.fromJson({
        'earthquake': {
          'data': {'magnitude': 5.4, 'kedalaman_km': 10, 'lokasi': 'MELONGUANE-SULUT', 'berpotensi_tsunami': false, 'waktu_lokal': '2026-11-22 14:54:39', 'zona_waktu': 'WIB'},
          'meta': _meta(),
        },
        'ground_movement': null,
        'vona': {
          'data': {'gunung': 'Semeru', 'kode_warna': 'ORANGE', 'kode_sebelumnya': 'ORANGE'},
          'meta': _meta(),
        },
      });
      expect(e.quake!.data.magnitude, 5.4);
      expect(e.ground, isNull);
      expect(e.vona!.data.kodeWarna, 'ORANGE');
      expect(e.isEmpty, isFalse);
    });

    test('satu sumber rusak tidak menjatuhkan yang lain', () {
      final e = LatestEvents.fromJson({
        'earthquake': {'data': {'magnitude': 'bukan angka'}, 'meta': _meta()},
        'vona': {'data': {'gunung': 'Semeru'}, 'meta': _meta()},
      });
      expect(e.quake, isNull);
      expect(e.vona, isNotNull);
    });

    test('cache ditandai lama', () {
      final e = LatestEvents.fromJson({
        'vona': {'data': {'gunung': 'Semeru'}, 'meta': _meta()},
      }).markStale();
      expect(e.vona!.meta.stale, isTrue);
    });
  });

  group('LatestController', () {
    test('sukses menyimpan cache', () async {
      final store = LocalStore();
      final c = LatestController(repository: MockRiskRepository(delay: Duration.zero), store: store);
      await c.load();
      expect(c.status, LoadStatus.ready);
      expect(c.usingCache, isFalse);
      expect(await store.loadLatest(), isNotNull);
    });

    test('gagal dengan cache: data tampil sebagai data lama', () async {
      final store = LocalStore();
      final repo = MockRiskRepository(delay: Duration.zero);
      final c = LatestController(repository: repo, store: store);
      await c.load();
      repo.failing = true;
      await c.load();
      expect(c.status, LoadStatus.ready);
      expect(c.usingCache, isTrue);
      expect(c.events!.quake!.meta.stale, isTrue);
    });

    test('cache tampil lebih dulu sebelum data baru tiba', () async {
      final store = LocalStore();
      final repo = MockRiskRepository(delay: Duration.zero);
      await LatestController(repository: repo, store: store).load();

      final c = LatestController(repository: MockRiskRepository(delay: const Duration(milliseconds: 50)), store: store);
      final seen = <bool>[];
      c.addListener(() => seen.add(c.events != null && c.refreshing));
      await c.load();
      expect(seen.first, isTrue); // data tersimpan sudah tampil saat penyegaran berjalan
      expect(c.refreshing, isFalse);
    });

    test('gagal tanpa cache: galat', () async {
      final c = LatestController(repository: MockRiskRepository(failing: true, delay: Duration.zero), store: LocalStore());
      await c.load();
      expect(c.status, LoadStatus.error);
      expect(c.events, isNull);
    });
  });

  group('format waktu sumber', () {
    test('waktu MAGMA tidak dikonversi zona', () {
      expect(sourceLocalTime('2026-11-22 14:54:39', 'WIB'), '22 Nov 2026, 14.54 WIB');
      expect(sourceLocalTime(null, 'WIB'), '');
    });
    test('angka desimal gaya Indonesia', () {
      expect(decimalId(5.4), '5,4');
      expect(decimalId(10.0), '10');
      expect(magnitudeId(5), '5,0');
      expect(magnitudeId(5.4), '5,4');
    });
  });

  testWidgets('beranda menampilkan kejadian terbaru dengan stempel sumber', (tester) async {
    final store = LocalStore();
    final repo = MockRiskRepository(delay: Duration.zero);
    await tester.pumpWidget(SiagaApp(
      controller: RiskController(repository: repo, store: store),
      store: store,
      location: _FakeLocation(),
      latest: LatestController(repository: repo, store: store),
      showMap: false,
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kejadian'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.textContaining('Gempa bumi terbaru'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('Gempa bumi terbaru'), findsOneWidget);
    expect(find.textContaining('M 5,0'), findsWidgets); // juga muncul di kartu panduan
  });
}
