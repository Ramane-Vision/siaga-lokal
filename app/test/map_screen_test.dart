import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_lokal/data/external_repository.dart';
import 'package:siaga_lokal/data/safe_points_repository.dart';
import 'package:siaga_lokal/models/envelope.dart';
import 'package:siaga_lokal/models/external.dart';
import 'package:siaga_lokal/models/geofence.dart';
import 'package:siaga_lokal/ui/external/map_screen.dart';
import 'package:siaga_lokal/ui/theme.dart';

class _Zones implements ExternalRepository {
  @override
  Future<Envelope<List<VolcanoZone>>> fetchZones(double lat, double lng) async => Envelope(
        data: const [
          VolcanoZone(kode: 'MER', nama: 'Merapi', level: 3, lat: -7.5407, lng: 110.4457, radiusKm: 7, rekomendasi: 'CONTOH teks', tanggal: '2026-12-12'),
        ],
        meta: Meta(source: 'MAGMA Indonesia, PVMBG', fetchedAt: DateTime(2026, 12, 13, 3), stale: false, disclaimer: kDefaultDisclaimer),
      );

  @override
  Future<Envelope<BmkgQuakes>> fetchQuakes() async => Envelope(
        data: const BmkgQuakes(
          terbaru: BmkgQuake(
            waktu: '2026-12-12T10:00:00Z',
            tanggal: '12 Des 2026',
            jam: '17:00 WIB',
            lat: -7.5,
            lng: 112.3,
            magnitude: '5.4',
            wilayah: 'Laut Jawa',
            potensi: 'Berpotensi tsunami',
          ),
        ),
        meta: Meta(source: 'BMKG', fetchedAt: DateTime(2026, 12, 13), stale: false, disclaimer: kDefaultDisclaimer),
      );

  @override
  Future<Envelope<Weather>> fetchWeather(double lat, double lng) => Future.error('tidak dipakai');
}

Future<void> _pump(WidgetTester tester, {double textScale = 1, Size size = const Size(390, 844)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: buildTheme(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: true),
      child: child!,
    ),
    home: Scaffold(
      body: MapScreen(
        lat: -7.4797,
        lng: 110.2177,
        placeName: 'Magelang',
        repository: _Zones(),
        safePoints: MockSafePointsRepository(delay: Duration.zero),
        clock: () => DateTime(2026, 12, 13, 3, 5),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('pil puncak gunung bisa diketuk dan menampilkan level serta rekomendasi', (tester) async {
    await _pump(tester);
    expect(find.text('Puncak Merapi'), findsOneWidget);

    await tester.tap(find.text('Puncak Merapi'));
    await tester.pumpAndSettle();
    // Panel bawah tertutup rendah (bar tarik ke atas); buka dulu lewat pegangannya.
    await tester.tap(find.bySemanticsLabel('Buka atau tutup daftar di bawah peta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Merapi · Level III'));
    await tester.pumpAndSettle();

    expect(find.text('Level III (Siaga)'), findsOneWidget);
    expect(find.text('Rekomendasi MAGMA (12 Des 2026)'), findsOneWidget);
  });

  testWidgets('panel ringkas memuat gunung dan titik kumpul terdekat dengan label bukan rekomendasi resmi', (tester) async {
    await _pump(tester);
    expect(find.text('Merapi · Level III'), findsOneWidget);
    expect(find.text('Data OpenStreetMap, bukan rekomendasi evakuasi resmi.'), findsOneWidget);
    expect(find.text('CONTOH titik kumpul A'), findsOneWidget);
    expect(find.textContaining('1 gempa bertitik pada peta · 1 laporan menyebut potensi tsunami'), findsOneWidget);
    expect(find.byTooltip('Potensi tsunami · Gempa M 5.4'), findsOneWidget);
    // Daftar lengkap ada di tab Siaga, bukan di panel peta.
    expect(find.byType(Switch), findsNothing);
  });

  testWidgets('tanpa overflow dengan teks 160% di ponsel kecil', (tester) async {
    await _pump(tester, textScale: 1.6, size: const Size(320, 640));
    expect(tester.takeException(), isNull);
  });
}
