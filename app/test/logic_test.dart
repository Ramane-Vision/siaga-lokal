import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siaga_lokal/data/local_store.dart';
import 'package:siaga_lokal/data/mock_repository.dart';
import 'package:siaga_lokal/models/envelope.dart';
import 'package:siaga_lokal/models/risk.dart';
import 'package:siaga_lokal/state/risk_controller.dart';
import 'package:siaga_lokal/util/time_format.dart';

void main() {
  group('Meta.isStale', () {
    final t0 = DateTime(2026, 12, 11, 12, 0);
    Meta meta({bool stale = false, DateTime? at}) =>
        Meta(source: 's', fetchedAt: at ?? t0, stale: stale, disclaimer: 'd');

    test('segar dalam ambang', () {
      expect(meta().isStale(t0.add(const Duration(minutes: 29))), isFalse);
    });
    test('lama setelah melewati 30 menit', () {
      expect(meta().isStale(t0.add(const Duration(minutes: 31))), isTrue);
    });
    test('ditandai stale oleh server selalu lama', () {
      expect(meta(stale: true).isStale(t0), isTrue);
    });
  });

  group('RiskData.fromUpstream', () {
    test('memetakan contoh respons my-location dari dokumentasi', () {
      final r = RiskData.fromUpstream({
        'success': true,
        'data': {
          'provinsi': 'JAWA TENGAH',
          'kab_kota': 'MAGELANG',
          'volcano': {'namobj': 'MERAPI', 'remark': 'contoh', 'indga': 3},
          'volcano_advisory': null,
          'ground_movement': {'unsur': 'Tinggi', 'keterangan': 'contoh'},
          'earthquake': {'kelas': 'Rendah', 'namobj': 'contoh'},
        },
      });
      expect(r.kabKota, 'MAGELANG');
      expect(r.zones.length, 3);
      expect(r.zones.first.title, contains('MERAPI'));
      expect(r.zones.first.level, 'KRB 3');
    });

    test('memetakan respons nyata Boyolali (tsunami null)', () {
      final r = RiskData.fromUpstream({
        'success': true,
        'data': {
          'provinsi': 'JAWA TENGAH',
          'kab_kota': 'BOYOLALI',
          'volcano': {'id': 254, 'namobj': 'MERAPI', 'remark': 'sering terlanda aliran awan panas', 'indga': 3},
          'volcano_advisory': null,
          'ground_movement': {'unsur': 'Tinggi', 'keterangan': 'Daerah yang mempunyai tingkat kerentanan tinggi', 'zona': '004'},
          'earthquake': {
            'kelas': 'Kawasan Rawan Bencana Gempabumi Rendah',
            'namobj': 'Kawasan berpotensi terlanda goncangan gempabumi',
          },
          'tsunami': null,
        },
      });
      expect(r.kabKota, 'BOYOLALI');
      expect(r.zones.length, 3);
      expect(r.zones.last.level, 'Kawasan Rawan Bencana Gempabumi Rendah');
    });

    test('volcano_advisory tampil sebagai overlay pemodelan, bukan zona KRB', () {
      final r = RiskData.fromUpstream({
        'data': {
          'provinsi': 'JAWA TENGAH',
          'kab_kota': 'MAGELANG',
          'volcano': null,
          'volcano_advisory': {'namobj': 'Pemodelan Lahar', 'remark': 'Survei deliniasi akurat masih berlangsung.', 'indga': 0},
        },
      });
      expect(r.hasZones, isFalse); // overlay tidak dihitung sebagai zona tercatat
      expect(r.overlays.length, 1);
      expect(r.overlays.first.level, isNull);
      expect(r.overlays.first.detail, contains('Survei deliniasi'));
      final back = RiskData.fromJson(r.toJson());
      expect(back.overlays.length, 1);
    });

    test('toleran terhadap field kosong', () {
      final r = RiskData.fromUpstream({'data': {}});
      expect(r.hasZones, isFalse);
      expect(r.provinsi, '-');
    });
  });

  group('RiskController', () {
    const place = SavedPlace('Uji', -7.4, 110.2);

    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('sukses menyimpan snapshot', () async {
      final store = LocalStore();
      final c = RiskController(repository: MockRiskRepository(delay: Duration.zero), store: store);
      await c.load(place);
      expect(c.status, LoadStatus.ready);
      expect(c.usingCache, isFalse);
      expect(await store.loadRisk(place.lat, place.lng), isNotNull);
    });

    test('gagal tetapi ada snapshot: tampil sebagai data lama', () async {
      final store = LocalStore();
      final repo = MockRiskRepository(delay: Duration.zero);
      final c = RiskController(repository: repo, store: store);
      await c.load(place);
      repo.failing = true;
      await c.load(place);
      expect(c.status, LoadStatus.ready);
      expect(c.usingCache, isTrue);
      expect(c.envelope!.meta.stale, isTrue);
    });

    test('gagal tanpa snapshot: error', () async {
      final repo = MockRiskRepository(failing: true, delay: Duration.zero);
      final c = RiskController(repository: repo, store: LocalStore());
      await c.load(place);
      expect(c.status, LoadStatus.error);
      expect(c.envelope, isNull);
    });
  });

  group('LocalStore lokasi tersimpan', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('maksimal 3 lokasi', () async {
      final s = LocalStore();
      for (var i = 0; i < 3; i++) {
        expect(await s.addPlace(SavedPlace('p$i', -7.0 - i, 110.0)), isTrue);
      }
      expect(await s.addPlace(const SavedPlace('p4', -9, 110)), isFalse);
      await s.removePlace(0);
      expect((await s.loadPlaces()).length, 2);
    });
  });

  group('relativeAge', () {
    final now = DateTime(2026, 12, 11, 12, 0);
    test('format', () {
      expect(relativeAge(now, now), 'baru saja');
      expect(relativeAge(now, now.subtract(const Duration(minutes: 5))), '5 menit lalu');
      expect(relativeAge(now, now.subtract(const Duration(hours: 3))), '3 jam lalu');
      expect(relativeAge(now, now.subtract(const Duration(days: 2))), '2 hari lalu');
    });
  });
}
