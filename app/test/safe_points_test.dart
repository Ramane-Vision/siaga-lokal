import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siaga_lokal/data/local_store.dart';
import 'package:siaga_lokal/data/repository.dart' show RepositoryException;
import 'package:siaga_lokal/data/safe_points_repository.dart';
import 'package:siaga_lokal/models/risk.dart' show HazardKind;
import 'package:siaga_lokal/models/safe_point.dart';
import 'package:siaga_lokal/state/risk_controller.dart' show LoadStatus;
import 'package:siaga_lokal/state/safe_points_controller.dart';

/// Contoh resmi dari kontrak layanan (docs/fixtures/safe-points.sample.json).
Map<String, dynamic> _fixture() =>
    jsonDecode(File('../docs/fixtures/safe-points.sample.json').readAsStringSync()) as Map<String, dynamic>;

Map<String, dynamic> _envelopeJson() => {
      'data': _fixture(),
      'meta': {
        'source': 'Titik kumpul: OpenStreetMap contributors. Zona bahaya: MAGMA Indonesia, PVMBG',
        'fetched_at': '2026-12-12T03:00:00Z',
        'stale': false,
        'disclaimer': 'x',
      },
    };

void main() {
  group('SafePointsData.fromJson (kontrak)', () {
    final data = SafePointsData.fromJson(_fixture());

    test('membaca titik, atribusi, dan waktu', () {
      expect(data.points.length, 2);
      expect(data.origin, const LatLng(-7.5, 110.4));
      expect(data.attribution, contains('© OpenStreetMap contributors (ODbL)'));
      expect(data.generatedAt, DateTime.utc(2026, 12, 12, 3));
    });

    test('profil rute: hanya "foot" berarti jalan kaki; tanpa profil tidak', () {
      expect(SafeRoute.fromJson({'distance_m': 1, 'duration_s': 1, 'profile': 'foot', 'geometry': []}).isWalking, isTrue);
      expect(SafeRoute.fromJson({'distance_m': 1, 'duration_s': 1, 'profile': 'unverified', 'geometry': []}).isWalking, isFalse);
      expect(SafeRoute.fromJson({'distance_m': 1, 'duration_s': 1, 'geometry': []}).isWalking, isFalse);
      // Contoh resmi tidak memuat profil: tidak boleh dianggap jalan kaki.
      expect(data.points.first.route!.isWalking, isFalse);
    });

    test('profil rute ikut tersimpan di cache (toJson lalu fromJson)', () {
      final r = SafeRoute.fromJson({'distance_m': 5, 'duration_s': 4, 'profile': 'foot', 'geometry': [[1, 2], [3, 4]]});
      expect(SafeRoute.fromJson(r.toJson()).profile, 'foot');
    });

    test('geometri rute berurutan [lat, lng], bukan GeoJSON', () {
      final g = data.points.first.route!.geometry;
      expect(g.first, const LatLng(-7.5, 110.4));
      expect(g.last, const LatLng(-7.508, 110.405));
      expect(data.points.first.route!.distanceM, 1350);
      expect(data.points.first.route!.durationS, 980);
    });

    test('titik tanpa zona: daftar kosong (tercatat tidak ada, bukan "aman")', () {
      expect(data.points.first.zones, isEmpty);
    });

    test('route null, nama null, dan zona dari MAGMA apa adanya', () {
      final p = data.points[1];
      expect(p.name, isNull);
      expect(p.route, isNull);
      expect(p.hasRoute, isFalse);
      expect(p.zones.single.kind, HazardKind.earthquake);
      expect(p.zones.single.label, 'CONTOH teks dari MAGMA');
      expect(p.zones.single.level, 'Rendah');
    });

    test('urutan dari layanan dipertahankan', () {
      expect(data.points.map((p) => p.id), ['node/0000001', 'node/0000002']);
    });
  });

  group('SafePointsData.fromJson (toleran)', () {
    test('satu titik rusak dilewati, yang lain tetap ada', () {
      final j = _fixture();
      (j['points'] as List).add({'id': 'rusak'}); // tanpa lat/lng
      expect(SafePointsData.fromJson(j).points.length, 2);
    });

    test('tipe zona tak dikenal tidak membuat gagal', () {
      final z = SafePointZone.fromJson({'type': 'meteor', 'label': 'x'});
      expect(z.kind, isNull);
      expect(z.label, 'x');
    });

    test('tanpa points: daftar kosong', () {
      final d = SafePointsData.fromJson({'origin': {'lat': 1, 'lng': 2}});
      expect(d.isEmpty, isTrue);
    });

    test('toJson lalu fromJson menghasilkan data yang sama (untuk cache)', () {
      final a = SafePointsData.fromJson(_fixture());
      final b = SafePointsData.fromJson(jsonDecode(jsonEncode(a.toJson())) as Map<String, dynamic>);
      expect(jsonEncode(b.toJson()), jsonEncode(a.toJson()));
    });
  });

  group('HttpSafePointsRepository', () {
    test('memanggil /api/safe-points dengan parameter dan membaca amplop', () async {
      late Uri seen;
      final repo = HttpSafePointsRepository('http://x', client: MockClient((req) async {
        seen = req.url;
        // Backend mengirim UTF-8 (atribusi memuat tanda hak cipta).
        return http.Response.bytes(utf8.encode(jsonEncode(_envelopeJson())), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }));
      final e = await repo.fetchSafePoints(-7.5, 110.4);
      expect(seen.path, '/api/safe-points');
      expect(seen.queryParameters, {'lat': '-7.50000', 'lng': '110.40000', 'radius_m': '3000', 'limit': '5'});
      expect(e.data.points.length, 2);
      expect(e.meta.source, contains('OpenStreetMap'));
      expect(repo.isMock, isFalse);
    });

    test('503 menjadi SafePointsUnavailable dengan pesan yang bisa ditampilkan', () async {
      final repo = HttpSafePointsRepository('http://x', client: MockClient((_) async => http.Response('{}', 503)));
      expect(
        repo.fetchSafePoints(0, 0),
        throwsA(isA<SafePointsUnavailable>().having((e) => e.message, 'message', contains('belum tersedia'))),
      );
    });

    test('status lain menjadi RepositoryException', () async {
      final repo = HttpSafePointsRepository('http://x', client: MockClient((_) async => http.Response('{}', 500)));
      expect(repo.fetchSafePoints(0, 0), throwsA(isA<RepositoryException>()));
    });
  });

  group('MockSafePointsRepository', () {
    test('titik dibangkitkan di sekitar lokasi yang diminta dan terurut jarak', () async {
      final repo = MockSafePointsRepository(delay: Duration.zero);
      final e = await repo.fetchSafePoints(-8.45, 115.61); // Karangasem
      const dist = Distance();
      final d = [for (final p in e.data.points) dist.as(LengthUnit.Meter, const LatLng(-8.45, 115.61), p.position)];
      expect(e.data.points, isNotEmpty);
      expect(d, orderedEquals([...d]..sort()));
      expect(d.every((m) => m < 4000), isTrue);
      // jarak tersimpan sama dengan jarak sebenarnya (pembulatan dibolehkan)
      for (var i = 0; i < d.length; i++) {
        expect(e.data.points[i].distanceM, closeTo(d[i], 1));
      }
      expect(repo.isMock, isTrue);
      expect(e.meta.source, contains('TIRUAN'));
    });

    test('menghormati limit dan radius', () async {
      final repo = MockSafePointsRepository(delay: Duration.zero);
      expect((await repo.fetchSafePoints(-7.5, 110.4, limit: 2)).data.points.length, 2);
      expect((await repo.fetchSafePoints(-7.5, 110.4, radiusM: 200)).data.points, isEmpty);
    });

    test('mencakup keadaan uji: tanpa nama, tanpa rute, dengan zona, tanpa zona', () async {
      final pts = (await MockSafePointsRepository(delay: Duration.zero).fetchSafePoints(-7.5, 110.4)).data.points;
      expect(pts.any((p) => p.name == null), isTrue);
      expect(pts.any((p) => !p.hasRoute), isTrue);
      expect(pts.any((p) => p.zones.isNotEmpty), isTrue);
      expect(pts.any((p) => p.zones.isEmpty), isTrue);
    });

    test('simulasi gagal dan layanan belum aktif', () async {
      expect(MockSafePointsRepository(failing: true, delay: Duration.zero).fetchSafePoints(0, 0), throwsA(isA<RepositoryException>()));
      expect(MockSafePointsRepository(unavailable: true, delay: Duration.zero).fetchSafePoints(0, 0), throwsA(isA<SafePointsUnavailable>()));
    });
  });

  group('SafePointsController', () {
    test('idle, loading, lalu ready', () async {
      final c = SafePointsController(repository: MockSafePointsRepository(delay: Duration.zero));
      final seen = <LoadStatus>[];
      c.addListener(() => seen.add(c.status));
      expect(c.status, LoadStatus.idle);
      await c.load(-7.5, 110.4);
      expect(seen, [LoadStatus.loading, LoadStatus.ready]);
      expect(c.points, isNotEmpty);
      expect(c.error, isNull);
    });

    test('gagal: error dengan pesan, tanpa titik', () async {
      final c = SafePointsController(repository: MockSafePointsRepository(failing: true, delay: Duration.zero));
      await c.load(-7.5, 110.4);
      expect(c.status, LoadStatus.error);
      expect(c.error, contains('Tidak dapat mengambil'));
      expect(c.points, isEmpty);
    });

    test('layanan belum aktif: pesan layanan ditampilkan', () async {
      final c = SafePointsController(repository: MockSafePointsRepository(unavailable: true, delay: Duration.zero));
      await c.load(-7.5, 110.4);
      expect(c.error, contains('belum tersedia'));
    });

    test('hasil lama diabaikan bila pengguna sudah pindah lokasi', () async {
      final c = SafePointsController(repository: MockSafePointsRepository(delay: const Duration(milliseconds: 30)));
      final first = c.load(-7.5, 110.4);
      final second = c.load(-8.45, 115.61); // pindah sebelum yang pertama selesai
      await Future.wait([first, second]);
      expect(c.lat, -8.45);
      expect(c.envelope!.data.origin, const LatLng(-8.45, 115.61));
    });
  });

  group('cache offline (LocalStore + SafePointsController)', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    SafePointsController ctrl(MockSafePointsRepository repo, LocalStore store) => SafePointsController(repository: repo, store: store);

    test('hasil yang berhasil disimpan dan bisa dibaca kembali', () async {
      final store = LocalStore();
      final online = ctrl(MockSafePointsRepository(delay: Duration.zero), store);
      await online.load(-7.5, 110.4);
      final back = await store.loadSafePoints(-7.5, 110.4);
      expect(back, isNotNull);
      expect(back!.data.points.length, online.points.length);
      expect(back.data.points.first.route, isNotNull);
    });

    test('offline dengan cache: titik tetap tampil dan ditandai data lama', () async {
      final store = LocalStore();
      await ctrl(MockSafePointsRepository(delay: Duration.zero), store).load(-7.5, 110.4);

      final offline = ctrl(MockSafePointsRepository(failing: true, delay: Duration.zero), store);
      await offline.load(-7.5, 110.4);
      expect(offline.status, LoadStatus.ready);
      expect(offline.usingCache, isTrue);
      expect(offline.points, isNotEmpty);
      expect(offline.envelope!.meta.stale, isTrue);
      expect(offline.envelope!.meta.isStale(DateTime.now()), isTrue);
      expect(offline.refreshing, isFalse);
      expect(offline.error, isNull);
    });

    test('snapshot tampil lebih dulu lalu disegarkan (refreshing)', () async {
      final store = LocalStore();
      await ctrl(MockSafePointsRepository(delay: Duration.zero), store).load(-7.5, 110.4);

      final c = ctrl(MockSafePointsRepository(delay: const Duration(milliseconds: 20)), store);
      final seen = <(LoadStatus, bool)>[];
      c.addListener(() => seen.add((c.status, c.refreshing)));
      await c.load(-7.5, 110.4);
      expect(seen, [(LoadStatus.ready, true), (LoadStatus.ready, false)]);
      expect(c.usingCache, isFalse);
      expect(c.envelope!.meta.stale, isFalse);
    });

    test('offline tanpa cache: error, bukan daftar kosong', () async {
      final c = ctrl(MockSafePointsRepository(failing: true, delay: Duration.zero), LocalStore());
      await c.load(-7.5, 110.4);
      expect(c.status, LoadStatus.error);
      expect(c.usingCache, isFalse);
    });

    test('cache dipisah per lokasi; lokasi yang berdekatan (3 desimal) berbagi cache', () async {
      final store = LocalStore();
      await ctrl(MockSafePointsRepository(delay: Duration.zero), store).load(-7.5, 110.4);

      final far = ctrl(MockSafePointsRepository(failing: true, delay: Duration.zero), store);
      await far.load(-8.45, 115.61);
      expect(far.status, LoadStatus.error);

      final near = ctrl(MockSafePointsRepository(failing: true, delay: Duration.zero), store);
      await near.load(-7.50004, 110.40004);
      expect(near.usingCache, isTrue);
    });

    test('snapshot rusak diabaikan', () async {
      SharedPreferences.setMockInitialValues({'safe:-7.500,110.400': '{bukan json'});
      final store = LocalStore();
      expect(await store.loadSafePoints(-7.5, 110.4), isNull);
      final c = ctrl(MockSafePointsRepository(failing: true, delay: Duration.zero), store);
      await c.load(-7.5, 110.4);
      expect(c.status, LoadStatus.error);
    });

    test('hasil kosong tidak menimpa cadangan yang berguna', () async {
      final store = LocalStore();
      await ctrl(MockSafePointsRepository(delay: Duration.zero), store).load(-7.5, 110.4);
      final empty = _EmptyRepo();
      await ctrl(empty, store).load(-7.5, 110.4);
      expect(await store.loadSafePoints(-7.5, 110.4), isNotNull);
    });

    test('tanpa store perilaku lama tetap (tidak ada cache)', () async {
      final c = SafePointsController(repository: MockSafePointsRepository(failing: true, delay: Duration.zero));
      await c.load(-7.5, 110.4);
      expect(c.status, LoadStatus.error);
    });
  });
}

class _EmptyRepo extends MockSafePointsRepository {
  _EmptyRepo() : super(delay: Duration.zero);

  @override
  Future<SafePointsEnvelope> fetchSafePoints(double lat, double lng, {int radiusM = 3000, int limit = 5}) =>
      super.fetchSafePoints(lat, lng, radiusM: 1, limit: limit);
}
