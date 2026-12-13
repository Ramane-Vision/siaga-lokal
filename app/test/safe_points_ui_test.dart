import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siaga_lokal/data/local_store.dart';
import 'package:siaga_lokal/data/safe_points_repository.dart';
import 'package:siaga_lokal/models/safe_point.dart';
import 'package:siaga_lokal/ui/safe_points/safe_points_format.dart';
import 'package:siaga_lokal/ui/safe_points/safe_points_section.dart';
import 'package:siaga_lokal/ui/theme.dart';

const _lat = -7.4797, _lng = 110.2177;

/// Teaser di dalam halaman gulir, seperti di beranda.
Future<List<Uri>> _pumpSection(
  WidgetTester tester, {
  SafePointsRepository? repo,
  Size size = const Size(390, 900),
  double textScale = 1,
  bool showMap = false,
  LocalStore? store,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final opened = <Uri>[];
  await tester.pumpWidget(MaterialApp(
    theme: buildTheme(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: Scaffold(
      body: SingleChildScrollView(
        child: SafePointsSection(
          lat: _lat,
          lng: _lng,
          repository: repo ?? MockSafePointsRepository(delay: Duration.zero),
          store: store,
          showMap: showMap,
          opener: (u) async {
            opened.add(u);
            return true;
          },
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  return opened;
}

Future<void> _openPage(WidgetTester tester) async {
  await tester.ensureVisible(find.textContaining('LIHAT SEMUA TITIK'));
  await tester.pump();
  await tester.tap(find.textContaining('LIHAT SEMUA TITIK'));
  await tester.pumpAndSettle();
}

void main() {
  group('format', () {
    test('jarak dan durasi', () {
      expect(distanceLabel(850), '850 m');
      expect(distanceLabel(1400), '1,4 km');
      expect(distanceLabel(2000), '2 km');
      expect(durationLabel(980), '16 mnt');
      expect(durationLabel(20), '1 mnt');
      expect(durationLabel(3900), '1 j 5 mnt');
    });

    test('kata bilangan untuk judul', () {
      expect(countWord(5), 'Lima');
      expect(countWord(1), 'Satu');
      expect(countWord(12), '12');
    });
  });

  group('teaser di beranda', () {
    testWidgets('tanpa repository tidak menampilkan apa pun', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SafePointsSection(lat: _lat, lng: _lng))));
      expect(tester.getSize(find.byType(SafePointsSection)).height, 0);
    });

    testWidgets('menampilkan titik terdekat, jumlah, dan label data tiruan', (tester) async {
      await _pumpSection(tester);
      expect(find.text('TITIK KUMPUL TERDEKAT'), findsOneWidget);
      expect(find.text('DATA TIRUAN'), findsOneWidget);
      expect(find.text('CONTOH titik kumpul A'), findsOneWidget);
      expect(find.textContaining('5 titik dalam radius 3 km'), findsOneWidget);
      expect(find.textContaining('garis lurus'), findsOneWidget);
    });

    testWidgets('layanan belum aktif: pesan jujur dan tombol coba lagi', (tester) async {
      await _pumpSection(tester, repo: MockSafePointsRepository(unavailable: true, delay: Duration.zero));
      expect(find.textContaining('belum tersedia'), findsOneWidget);
      expect(find.text('COBA LAGI  →'), findsOneWidget);
    });

    testWidgets('tanpa titik: dijelaskan, bukan dianggap aman', (tester) async {
      await _pumpSection(tester, repo: _EmptyRepo());
      expect(find.textContaining('Tidak ada titik kumpul tercatat'), findsOneWidget);
      expect(find.textContaining('LIHAT SEMUA'), findsNothing);
    });
  });

  group('mode offline', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    // Pola tiap tes: satu kali online agar cache terisi, lalu tampilan baru dengan jaringan mati.
    testWidgets('beranda: DATA LAMA bertanda peringatan, titik tetap tampil', (tester) async {
      final store = LocalStore();
      await _pumpSection(tester, store: store);
      await tester.pumpWidget(const SizedBox());
      await _pumpSection(tester, repo: MockSafePointsRepository(failing: true, delay: Duration.zero), store: store);
      expect(find.textContaining('DATA LAMA'), findsOneWidget);
      expect(find.text('CONTOH titik kumpul A'), findsOneWidget);
      expect(find.textContaining('LIHAT SEMUA TITIK'), findsOneWidget);
    });

    testWidgets('layar penuh: catatan data lama, peta butuh koneksi, stempel DATA LAMA', (tester) async {
      final store = LocalStore();
      await _pumpSection(tester, store: store);
      await tester.pumpWidget(const SizedBox());
      await _pumpSection(tester, repo: MockSafePointsRepository(failing: true, delay: Duration.zero), store: store);
      await _openPage(tester);
      expect(find.textContaining('DATA LAMA. Tidak ada koneksi'), findsOneWidget);
      expect(find.textContaining('Bisa sudah tidak sesuai'), findsOneWidget);
      expect(find.text('Lima titik dalam radius 3 km.'), findsOneWidget);
      expect(find.textContaining('BUKA NAVIGASI'), findsNWidgets(5));
    });

    testWidgets('online normal: tidak ada label data lama', (tester) async {
      await _pumpSection(tester, store: LocalStore());
      expect(find.textContaining('DATA LAMA'), findsNothing);
      await _openPage(tester);
      expect(find.textContaining('Tidak ada koneksi'), findsNothing);
    });

    testWidgets('tanpa cache dan offline: pesan galat, bukan data kosong', (tester) async {
      await _pumpSection(tester, repo: MockSafePointsRepository(failing: true, delay: Duration.zero), store: LocalStore());
      expect(find.textContaining('Tidak dapat mengambil'), findsOneWidget);
      expect(find.textContaining('DATA LAMA'), findsNothing);
    });

    for (final size in const [Size(320, 700), Size(390, 844), Size(1280, 900)]) {
      testWidgets('offline tanpa overflow di ${size.width.toInt()} px, teks 1.6×', (tester) async {
        final store = LocalStore();
        await _pumpSection(tester, store: store, size: size, textScale: 1.6);
        await tester.pumpWidget(const SizedBox());
        await _pumpSection(tester, repo: MockSafePointsRepository(failing: true, delay: Duration.zero), store: store, size: size, textScale: 1.6, showMap: true);
        expect(tester.takeException(), isNull);
        await _openPage(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('layar titik kumpul', () {
    testWidgets('judul, lima kartu, dan penanda data tiruan', (tester) async {
      await _pumpSection(tester);
      await _openPage(tester);
      expect(find.text('Lima titik dalam radius 3 km.'), findsOneWidget);
      expect(find.text('DATA TIRUAN'), findsOneWidget);
      expect(find.textContaining('BUKA NAVIGASI'), findsNWidgets(5));
      expect(find.textContaining('Bukan kanal peringatan resmi PVMBG'), findsOneWidget);
      expect(find.textContaining('OSRM'), findsWidgets);
    });

    testWidgets('urutan mengikuti layanan: terdekat dulu', (tester) async {
      await _pumpSection(tester);
      await _openPage(tester);
      final a = tester.getTopLeft(find.text('CONTOH titik kumpul A')).dy;
      final b = tester.getTopLeft(find.text('CONTOH lapangan B')).dy;
      expect(a, lessThan(b));
    });

    testWidgets('titik dengan rute: jarak dan durasi rute; tanpa rute: garis lurus', (tester) async {
      await _pumpSection(tester);
      await _openPage(tester);
      expect(find.textContaining('DURASI RUTE'), findsWidgets);
      expect(find.textContaining('RUTE TIDAK TERSEDIA (GARIS LURUS)'), findsOneWidget);
      // "Jalan kaki" hanya untuk rute yang dinyatakan layanan berprofil kaki (satu titik di data tiruan).
      expect(find.textContaining('· JALAN KAKI'), findsOneWidget);
    });

    testWidgets('zona: tidak tercatat bukan "aman"; zona MAGMA ditampilkan apa adanya', (tester) async {
      await _pumpSection(tester);
      await _openPage(tester);
      expect(find.textContaining('tidak tercatat. Bukan jaminan aman'), findsWidgets);
      expect(find.textContaining('CONTOH teks dari MAGMA (Rendah)'), findsWidgets);
      expect(find.textContaining('Teks dari MAGMA'), findsWidgets);
      // Tidak ada klaim aman yang berdiri sendiri.
      expect(find.textContaining(RegExp(r'(?<!Bukan jaminan )\baman\b')), findsNothing);
    });

    testWidgets('titik tanpa nama diberi teks netral', (tester) async {
      await _pumpSection(tester);
      await _openPage(tester);
      expect(find.text('Titik kumpul (OpenStreetMap)'), findsWidgets);
    });

    testWidgets('filter ≤ 1 km dan filter jenis mengubah daftar', (tester) async {
      await _pumpSection(tester);
      await _openPage(tester);
      await tester.tap(find.text('≤ 1 KM'));
      await tester.pumpAndSettle();
      expect(find.textContaining('BUKA NAVIGASI'), findsOneWidget);
      expect(find.text('CONTOH titik kumpul A'), findsOneWidget);

      await tester.tap(find.text('SHELTER'));
      await tester.pumpAndSettle();
      expect(find.textContaining('BUKA NAVIGASI'), findsNWidgets(2));
      expect(find.text('CONTOH balai C'), findsOneWidget);

      await tester.tap(find.text('SEMUA'));
      await tester.pumpAndSettle();
      expect(find.textContaining('BUKA NAVIGASI'), findsNWidgets(5));
    });

    testWidgets('buka navigasi memanggil tautan arah dengan kedua koordinat', (tester) async {
      final opened = await _pumpSection(tester);
      await _openPage(tester);
      await tester.tap(find.textContaining('BUKA NAVIGASI').first);
      await tester.pumpAndSettle();
      expect(opened, hasLength(1));
      expect(opened.single.host, 'www.openstreetmap.org');
      expect(opened.single.queryParameters['route'], startsWith('$_lat,$_lng;'));
    });

    testWidgets('kembali ke beranda', (tester) async {
      await _pumpSection(tester);
      await _openPage(tester);
      await tester.tap(find.textContaining('KEMBALI'));
      await tester.pumpAndSettle();
      expect(find.text('Lima titik dalam radius 3 km.'), findsNothing);
      expect(find.text('TITIK KUMPUL TERDEKAT'), findsOneWidget);
    });

    testWidgets('peta dengan penanda bernomor dan atribusi OSM tampil', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpSection(tester, showMap: true);
      await _openPage(tester);
      expect(find.textContaining('© OpenStreetMap contributors · Rute: OSRM'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Titik 1, ')), findsOneWidget);
      expect(find.bySemanticsLabel('Lokasi Anda'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('garis rute digambar untuk titik terpilih, juga yang tanpa rute (garis lurus)', (tester) async {
      await _pumpSection(tester, showMap: true);
      await _openPage(tester);
      final routeLayer = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_RouteLayer');
      expect(routeLayer, findsOneWidget);

      // Titik 3 tidak punya rute: tetap ada garis, kini putus-putus.
      await tester.ensureVisible(find.text('CONTOH lapangan B'));
      await tester.tap(find.text('CONTOH lapangan B'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(routeLayer, findsOneWidget);
    });

    for (final size in const [Size(320, 700), Size(390, 844), Size(768, 1024), Size(1280, 900)]) {
      for (final scale in const [1.0, 1.6]) {
        testWidgets('tanpa overflow di ${size.width.toInt()} px, teks $scale×', (tester) async {
          await _pumpSection(tester, size: size, textScale: scale, showMap: true);
          expect(tester.takeException(), isNull);
          await _openPage(tester);
          expect(tester.takeException(), isNull);
          await tester.tap(find.text('≤ 1 KM'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}

class _EmptyRepo extends MockSafePointsRepository {
  _EmptyRepo() : super(delay: Duration.zero);

  @override
  Future<SafePointsEnvelope> fetchSafePoints(double lat, double lng, {int radiusM = 3000, int limit = 5}) =>
      super.fetchSafePoints(lat, lng, radiusM: 1, limit: limit);
}
