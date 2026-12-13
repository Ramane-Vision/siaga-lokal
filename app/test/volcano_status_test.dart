import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siaga_lokal/data/local_store.dart';
import 'package:siaga_lokal/data/mock_repository.dart';
import 'package:siaga_lokal/data/repository.dart' show VolcanoDistance;
import 'package:siaga_lokal/main.dart';
import 'package:siaga_lokal/models/volcano_status.dart';
import 'package:siaga_lokal/services/location_service.dart';
import 'package:siaga_lokal/state/risk_controller.dart';
import 'package:siaga_lokal/ui/volcano/volcano_controller.dart';
import 'package:siaga_lokal/ui/volcano/volcano_status_card.dart';
import 'package:siaga_lokal/util/time_format.dart';

class _FakeLocation implements LocationService {
  @override
  Future<LocationResult> current() async => const LocationResult.ok(-7.54, 110.45);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('VolcanoStatusData', () {
    test('memetakan bentuk respons nyata (status-date)', () {
      final d = VolcanoStatusData.fromJson({
        'url': 'https://vsi.esdm.go.id',
        'latest': [
          {'level': 3, 'status': 'Level III (Siaga)', 'jumlah': 3, 'daftar_gunungapi': [
            {'name': 'Awu', 'date': '2026-12-11'},
            {'name': 'Merapi', 'date': '2026-12-11'},
            {'name': 'Semeru', 'date': '2026-12-11'},
          ]},
          {'level': 4, 'status': 'Level IV (Awas)', 'jumlah': 0, 'daftar_gunungapi': []},
        ],
      });
      expect(d.levels.length, 2);
      expect(d.levels.first.gunung.map((g) => g.name), ['Awu', 'Merapi', 'Semeru']);
      expect(d.levels.last.jumlah, 0);
    });

    test('toleran terhadap data rusak atau kosong', () {
      expect(VolcanoStatusData.fromJson({}).isEmpty, isTrue);
      final d = VolcanoStatusData.fromJson({
        'latest': [
          'bukan map',
          {'status': 'tanpa level'},
          {'level': 1, 'daftar_gunungapi': [{'name': 'A'}, 5, {'date': 'x'}]},
        ],
      });
      expect(d.levels.length, 1);
      expect(d.levels.first.jumlah, 1); // jumlah dihitung dari daftar bila tidak ada
      expect(d.levels.first.status, 'Level 1');
    });

    test('toJson dan fromJson konsisten untuk cache', () {
      final d = VolcanoStatusData.fromJson({
        'latest': [
          {'level': 2, 'status': 'Level II (Waspada)', 'jumlah': 1, 'daftar_gunungapi': [{'name': 'Ibu', 'date': '2026-07-03'}]},
        ],
      });
      final back = VolcanoStatusData.fromJson(d.toJson());
      expect(back.levels.single.gunung.single.date, '2026-07-03');
    });
  });

  group('VolcanoController', () {
    test('sukses menyimpan cache; gagal memakai cache sebagai data lama', () async {
      final store = LocalStore();
      final repo = MockRiskRepository(delay: Duration.zero);
      final c = VolcanoController(repository: repo, store: store);
      await c.load();
      expect(c.status, LoadStatus.ready);
      expect(await store.loadVolcanoStatus(), isNotNull);

      repo.failing = true;
      await c.load();
      expect(c.usingCache, isTrue);
      expect(c.envelope!.meta.stale, isTrue);
    });

    test('gagal tanpa cache: galat', () async {
      final c = VolcanoController(repository: MockRiskRepository(failing: true, delay: Duration.zero), store: LocalStore());
      await c.load();
      expect(c.status, LoadStatus.error);
    });
  });

  test('format tanggal sumber', () {
    expect(dateIdFromIso('2026-12-10'), '10 Des 2026');
    expect(dateIdFromIso('bukan tanggal'), 'bukan tanggal');
    expect(dateIdFromIso(null), '');
  });

  testWidgets('beranda menampilkan jumlah gunung api per level dengan stempel sumber', (tester) async {
    final store = LocalStore();
    final repo = MockRiskRepository(delay: Duration.zero);
    await tester.pumpWidget(SiagaApp(
      controller: RiskController(repository: repo, store: store),
      store: store,
      location: _FakeLocation(),
      showMap: false,
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kejadian'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Status gunung api'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Level III (contoh)'), findsWidgets);
    expect(find.text('Gunung contoh A'), findsOneWidget); // level III terbuka secara bawaan
    expect(find.text('Gunung contoh D'), findsNothing); // level I tertutup
  });

  testWidgets('daftar gunung menampilkan jarak dan arah dari lokasi pengguna', (tester) async {
    final env = (await tester.runAsync(() => MockRiskRepository(delay: Duration.zero).fetchVolcanoStatus()))!;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: VolcanoStatusCard(
            envelope: env,
            now: DateTime.now(),
            distances: const {'gunung contoh a': VolcanoDistance(34.9, 'timur laut')},
            placeName: 'Malang',
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('34,9 km ke arah timur laut'), findsOneWidget);
    expect(find.textContaining('Jarak garis lurus ke puncak dari Malang'), findsOneWidget);
  });
}
