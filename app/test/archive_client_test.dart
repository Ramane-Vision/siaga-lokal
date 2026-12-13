import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siaga_lokal/data/archive_client.dart';
import 'package:siaga_lokal/data/external_repository.dart';
import 'package:siaga_lokal/data/local_store.dart';
import 'package:siaga_lokal/data/presets.dart';
import 'package:siaga_lokal/data/repository.dart';
import 'package:siaga_lokal/data/safe_points_repository.dart';
import 'package:siaga_lokal/models/envelope.dart';
import 'package:siaga_lokal/state/risk_controller.dart';
import 'package:siaga_lokal/ui/widgets/source_stamp.dart';
import 'package:siaga_lokal/ui/widgets/status_banner.dart';

const base = 'https://contoh.test';

ArchiveSnapshot snapshot() =>
    ArchiveSnapshot(jsonDecode(File('assets/snapshot/snapshot.json').readAsStringSync()) as Map<String, dynamic>);

ArchiveClient clientWith(MockClient inner) => ArchiveClient(inner, base, () async => snapshot());

MockClient mati() => MockClient((_) async => throw const SocketException('tidak ada jaringan'));

void main() {
  final merapi = kPresetPlaces.first;

  group('ArchiveClient', () {
    test('jawaban server diteruskan apa adanya, tanpa label arsip', () async {
      final inner = MockClient((r) async => http.Response(
          jsonEncode({
            'data': {'gunung': <Object>[]},
            'meta': {'fetched_at': DateTime.now().toUtc().toIso8601String(), 'stale': false}
          }),
          200));
      final res = await clientWith(inner).get(Uri.parse('$base/api/volcano/distances?lat=-7.6&lng=110.44'));
      expect(res.headers['x-siaga-arsip'], isNull);
      expect((jsonDecode(res.body) as Map)['meta']['archive'], isNull);
    });

    test('server mati: jawaban arsip bertanda stale dan archive, waktu ambil asli dipertahankan', () async {
      final res = await clientWith(mati()).get(Uri.parse('$base/api/risk?lat=-7.60000&lng=110.44570'));
      expect(res.statusCode, 200);
      expect(res.headers['x-siaga-arsip'], '1');
      final meta = (jsonDecode(res.body) as Map)['meta'] as Map;
      expect(meta['archive'], true);
      expect(meta['stale'], true);
      final asli = snapshot().capturedAt;
      expect(DateTime.parse(meta['fetched_at'] as String).toLocal().isBefore(asli.add(const Duration(hours: 1))), isTrue);
    });

    test('server 503 dan 429 jatuh ke arsip, 400 diteruskan', () async {
      for (final code in [503, 502, 429]) {
        final res = await clientWith(MockClient((_) async => http.Response('x', code)))
            .get(Uri.parse('$base/api/risk?lat=-7.6&lng=110.4457'));
        expect(res.headers['x-siaga-arsip'], '1', reason: 'kode $code');
      }
      final res400 = await clientWith(MockClient((_) async => http.Response('{"error":"x"}', 400)))
          .get(Uri.parse('$base/api/risk?lat=-7.6&lng=110.4457'));
      expect(res400.statusCode, 400);
      expect(res400.headers['x-siaga-arsip'], isNull);
    });

    test('lokasi jauh dari semua lokasi contoh: tidak memakai arsip, galat asli sampai ke pemanggil', () async {
      // Jayapura, ribuan km dari semua lokasi contoh.
      await expectLater(
        clientWith(mati()).get(Uri.parse('$base/api/risk?lat=-2.53&lng=140.71')),
        throwsA(isA<SocketException>()),
      );
    });

    testWidgets('server menggantung: arsip dipakai setelah batas waktu, sebelum pemanggil menyerah', (t) async {
      final macet = MockClient((_) => Completer<http.Response>().future);
      final hasil = clientWith(macet).get(Uri.parse('$base/api/risk?lat=-7.6&lng=110.4457'));
      await t.pump(const Duration(seconds: 13));
      final res = await hasil;
      expect(res.headers['x-siaga-arsip'], '1');
    });

    test('hanya GET ke /api/ yang disentuh', () async {
      var dipanggil = 0;
      final inner = MockClient((r) async {
        dipanggil++;
        return http.Response('ok', 200);
      });
      final c = clientWith(inner);
      await c.get(Uri.parse('https://lain.test/api/risk?lat=1&lng=1'));
      await c.post(Uri.parse('$base/api/risk'));
      expect(dipanggil, 2);
    });

    test('semua jawaban arsip terbaca oleh repositori asli untuk setiap lokasi contoh', () async {
      final c = clientWith(mati());
      final risk = HttpRiskRepository(base, client: c);
      final ext = HttpExternalRepository(base, client: c);
      final sp = HttpSafePointsRepository(base, client: c);

      final latest = await risk.fetchLatest();
      expect(latest.isArchive, isTrue);
      expect(latest.isEmpty, isFalse);
      final status = await risk.fetchVolcanoStatus();
      expect(status.meta.archive, isTrue);
      expect((await ext.fetchQuakes()).meta.archive, isTrue);

      for (final p in kPresetPlaces) {
        final r = await risk.fetchRisk(p.lat, p.lng);
        expect(r.meta.archive, isTrue, reason: p.name);
        expect(r.meta.isStale(DateTime.now()), isTrue);
        expect((await ext.fetchWeather(p.lat, p.lng)).meta.archive, isTrue, reason: p.name);
        expect((await ext.fetchZones(p.lat, p.lng)).meta.archive, isTrue, reason: p.name);
        expect((await risk.fetchVolcanoDistances(p.lat, p.lng)).meta.archive, isTrue, reason: p.name);
        expect((await sp.fetchSafePoints(p.lat, p.lng)).meta.archive, isTrue, reason: p.name);
      }
      final laporan = await risk.fetchVolcanoReport('Merapi');
      expect(laporan.meta.archive, isTrue);
    });

    test('lokasi dekat contoh (dalam 30 km) memakai arsip contoh terdekat', () async {
      final res = await clientWith(mati()).get(Uri.parse('$base/api/risk?lat=-7.55&lng=110.40'));
      expect(res.headers['x-siaga-arsip'], '1');
    });
  });

  group('Pengaman arsip', () {
    test('Meta.archive ikut tersimpan dan terbaca ulang', () {
      final m = Meta(source: 's', fetchedAt: DateTime.utc(2026, 12, 1), stale: true, disclaimer: 'd', archive: true);
      expect(Meta.fromJson(m.toJson()).archive, isTrue);
      expect(Meta.fromJson({'fetched_at': '2026-12-01T00:00:00Z'}).archive, isFalse);
    });

    test('arsip tidak menimpa data tersimpan yang lebih baru', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      final arsip = HttpRiskRepository(base, client: clientWith(mati()));
      final c0 = RiskController(repository: arsip, store: store);
      await c0.load(merapi);
      // Tanpa data tersimpan: arsip tampil, berlabel, dan tidak disimpan.
      expect(c0.envelope!.meta.archive, isTrue);
      expect(await store.loadRisk(merapi.lat, merapi.lng), isNull);

      // Dengan data tersimpan: data tersimpan yang dipakai (ditandai lama), bukan arsip.
      final baru = c0.envelope!;
      final tersimpan = baru.data;
      await store.saveRisk(
          merapi.lat,
          merapi.lng,
          Envelope(
              data: tersimpan,
              meta: Meta(source: 'MAGMA (tersimpan)', fetchedAt: DateTime.now(), stale: false, disclaimer: 'd')));
      final c1 = RiskController(repository: arsip, store: store);
      await c1.load(merapi);
      expect(c1.envelope!.meta.archive, isFalse);
      expect(c1.envelope!.meta.source, 'MAGMA (tersimpan)');
      expect(c1.usingCache, isTrue);
      expect(c1.envelope!.meta.stale, isTrue);
    });
  });

  group('Label arsip di tampilan', () {
    final arsipMeta =
        Meta(source: 'MAGMA Indonesia, PVMBG', fetchedAt: DateTime(2026, 12, 13, 21), stale: true, disclaimer: 'd', archive: true);

    testWidgets('SourceStamp menyebut DATA ARSIP dan bukan data terkini', (t) async {
      await t.pumpWidget(MaterialApp(home: Scaffold(body: SourceStamp(meta: arsipMeta, now: DateTime(2026, 12, 14)))));
      expect(find.textContaining('DATA ARSIP'), findsOneWidget);
      expect(find.textContaining('bukan data terkini'), findsOneWidget);
      expect(find.textContaining('DATA LAMA'), findsNothing);
    });

    test('banner arsip tampil sekali; banner "data lama" dan "offline" tidak ikut menumpuk', () {
      final banners = StatusBanner.forData(isMock: false, usingCache: true, meta: arsipMeta, now: DateTime(2026, 12, 14));
      expect(banners.length, 1);
      expect((banners.single as StatusBanner).kind, BannerKind.archive);
      expect((banners.single as StatusBanner).message, contains('DATA ARSIP, BUKAN DATA TERKINI'));
    });
  });

  test('arsip titik kumpul yang kosong tetap berlabel arsip', () async {
    // Cangkringan: arsip berisi daftar kosong; harus tetap ditandai arsip agar tidak tampak sebagai data terkini.
    final sp = HttpSafePointsRepository(base, client: clientWith(mati()));
    final e = await sp.fetchSafePoints(merapi.lat, merapi.lng);
    expect(e.meta.archive, isTrue);
  });
}
