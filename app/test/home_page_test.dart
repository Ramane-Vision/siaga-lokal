import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siaga_lokal/data/external_repository.dart';
import 'package:siaga_lokal/models/envelope.dart';
import 'package:siaga_lokal/models/external.dart';
import 'package:siaga_lokal/models/geofence.dart';
import 'package:siaga_lokal/ui/external/sparkline.dart';
import 'package:siaga_lokal/ui/external/map_screen.dart';
import 'package:siaga_lokal/data/local_store.dart';
import 'package:siaga_lokal/data/mock_repository.dart';
import 'package:siaga_lokal/data/safe_points_repository.dart';
import 'package:siaga_lokal/main.dart';
import 'package:siaga_lokal/services/location_service.dart';
import 'package:siaga_lokal/state/latest_controller.dart';
import 'package:siaga_lokal/ui/card/card_entry.dart';
import 'package:siaga_lokal/ui/safe_points/safe_points_section.dart';
import 'package:siaga_lokal/ui/volcano/volcano_status_section.dart';
import 'package:siaga_lokal/state/risk_controller.dart';

class _FakeLocation implements LocationService {
  _FakeLocation(this.result);
  final LocationResult result;
  @override
  Future<LocationResult> current() async => result;
}

class _FakeExternal implements ExternalRepository {
  @override
  Future<Envelope<Weather>> fetchWeather(double lat, double lng) async => Envelope(
        data: const Weather(jam: [WeatherHour(waktuLokal: '2026-12-13T10:00', hujanMm: 2, anginKmh: 8)]),
        meta: Meta(source: 'Open-Meteo', fetchedAt: DateTime(2026, 12, 13, 10), stale: false, disclaimer: kDefaultDisclaimer),
      );

  @override
  Future<Envelope<BmkgQuakes>> fetchQuakes() => Future.error('tidak dipakai');

  @override
  Future<Envelope<List<VolcanoZone>>> fetchZones(double lat, double lng) => Future.error('tidak dipakai');
}

Future<void> _pump(WidgetTester tester, LocationResult loc, {MockRiskRepository? repo, bool showMap = false, SafePointsRepository? safePoints, ExternalRepository? external, Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final store = LocalStore();
  await tester.pumpWidget(SiagaApp(
    controller: RiskController(repository: repo ?? MockRiskRepository(delay: Duration.zero), store: store),
    store: store,
    location: _FakeLocation(loc),
    safePoints: safePoints,
    external: external,
    showMap: showMap,
  ));
  await tester.pumpAndSettle();
}

void main() {
  const last = {'last_place': '{"name":"Magelang, Jawa Tengah","lat":-7.4797,"lng":110.2177}'};

  testWidgets('lokasi terakhir dibuka lagi walau GPS gagal', (tester) async {
    await _pump(tester, const LocationResult.fail(LocationFailure.denied), prefs: last);
    expect(find.text('Magelang, Jawa Tengah'), findsWidgets);
    expect(find.text('Belum ada lokasi'), findsNothing);
  });

  testWidgets('lokasi pilihan manual tidak ditimpa GPS saat dibuka lagi', (tester) async {
    await _pump(tester, const LocationResult.ok(-6.9175, 107.6191), prefs: last);
    expect(find.text('Magelang, Jawa Tengah'), findsWidgets);
  });

  testWidgets('grafik hujan dan angin tampil di Beranda', (tester) async {
    // Ikon cuaca beranimasi terus; matikan agar pumpAndSettle bisa selesai.
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _pump(tester, const LocationResult.ok(-7.54, 110.45), external: _FakeExternal());

    expect(find.byType(Sparkline), findsNWidgets(2));
  });

  testWidgets('menampilkan data tiruan dengan atribusi, label mode tiruan, dan disclaimer', (tester) async {
    await _pump(tester, const LocationResult.ok(-7.54, 110.45));

    expect(find.textContaining('MODE DATA TIRUAN'), findsOneWidget);
    expect(find.textContaining('MAGELANG'), findsOneWidget);
    expect(find.textContaining('Diperbarui'), findsWidgets);
    // Disclaimer harus terlihat bersama data, tanpa perlu scroll ke footer.
    expect(find.textContaining('Bukan kanal peringatan resmi PVMBG'), findsWidgets);
  });

  testWidgets('GPS ditolak: pesan jelas dan pilihan lokasi manual tetap ada', (tester) async {
    await _pump(tester, const LocationResult.fail(LocationFailure.denied));

    expect(find.textContaining('Izin lokasi ditolak'), findsOneWidget);
    expect(find.text('Pilih lokasi'), findsOneWidget);

    await tester.tap(find.text('Pilih lokasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Karangasem, Bali'));
    await tester.pumpAndSettle();

    expect(find.text('Karangasem, Bali'), findsOneWidget);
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

  // Tata letak responsif: tidak boleh ada overflow di lebar HP kecil sampai desktop,
  // juga dengan teks diperbesar (pengaturan aksesibilitas).
  for (final size in const [Size(320, 640), Size(390, 844), Size(768, 1024), Size(1280, 900)]) {
    testWidgets('tanpa overflow di ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(tester, const LocationResult.ok(-7.54, 110.45));
      expect(tester.takeException(), isNull);
      expect(find.text('ZONA DI LOKASI ANDA'), findsOneWidget);
      expect(find.textContaining('Bukan kanal peringatan resmi PVMBG'), findsWidgets);
    });
  }

  group('menu mengikuti ukuran dan arah layar', () {
    Future<void> at(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(tester, const LocationResult.ok(-7.54, 110.45));
      expect(tester.takeException(), isNull);
    }

    testWidgets('HP potret: menu bawah, tanpa menu samping', (tester) async {
      await at(tester, const Size(390, 844));
      expect(find.byTooltip('Peta (2)'), findsNothing);
      expect(find.text('Peta'), findsOneWidget);
    });

    testWidgets('laptop dan tablet landscape: menu samping', (tester) async {
      for (final size in const [Size(1280, 800), Size(1024, 768)]) {
        await at(tester, size);
        expect(find.byTooltip('Peta (2)'), findsOneWidget, reason: '$size');
      }
    });

    testWidgets('HP landscape: menu samping dan tanpa overflow', (tester) async {
      await at(tester, const Size(800, 380));
      expect(find.byTooltip('Kejadian (3)'), findsOneWidget);
    });

    for (final size in const [Size(1440, 900), Size(1920, 1080), Size(1180, 800), Size(1179, 800)]) {
      testWidgets('layar $size: Beranda dan Kejadian tanpa overflow', (tester) async {
        await at(tester, size);
        expect(find.text('ZONA DI LOKASI ANDA'), findsOneWidget);
        await tester.tap(find.byTooltip('Kejadian (3)'));
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1)); // timer tiruan repositori selesai
        expect(tester.takeException(), isNull);
        expect(find.text('Kejadian geologi'), findsOneWidget);
      });
    }

    testWidgets('tablet potret: menu bawah, isi dibatasi lebarnya', (tester) async {
      await at(tester, const Size(768, 1024));
      expect(find.byTooltip('Peta (2)'), findsNothing);
    });

    testWidgets('angka 1 sampai 4 berpindah tab (pintasan laptop)', (tester) async {
      await at(tester, const Size(1280, 800));
      await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
      await tester.pumpAndSettle();
      expect(find.text('Kejadian geologi'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      await tester.pumpAndSettle();
      expect(find.text('ZONA DI LOKASI ANDA'), findsOneWidget);
    });
  });

  testWidgets('tanpa overflow dengan teks 160% dan peta aktif di layar lebar', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await _pump(tester, const LocationResult.ok(-7.54, 110.45), showMap: true);
    await tester.tap(find.text('Peta'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(MapScreen), findsOneWidget);
  });

  // Panel info Peta: lembar geser di HP potret; di samping peta di HP landscape dan layar lebar.
  for (final (size, side) in const [(Size(390, 844), false), (Size(800, 380), true), (Size(1280, 900), true), (Size(768, 1024), false)]) {
    testWidgets('peta ${size.width.toInt()}x${size.height.toInt()}: panel ${side ? 'di samping' : 'lembar geser'}, tanpa overflow', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(tester, const LocationResult.ok(-7.54, 110.45), showMap: true);
      await tester.tap(find.text('Peta'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(MapScreen), findsOneWidget);
      expect(find.byType(DraggableScrollableSheet), side ? findsNothing : findsOneWidget);
    });
  }

  testWidgets('jenis bahaya tercatat ditandai di diagram hero', (tester) async {
    await _pump(tester, const LocationResult.ok(-7.54, 110.45)); // Magelang: gunung api + gerakan tanah
    expect(find.text('Tercatat'), findsNWidgets(2));
    expect(find.text('Tidak tercatat'), findsNWidgets(2));
  });

  for (final size in const [Size(390, 844), Size(1280, 900)]) {
    testWidgets('kejadian terbaru tampil tanpa overflow di ${size.width.toInt()} px', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      final repo = MockRiskRepository(delay: Duration.zero);
      await tester.pumpWidget(SiagaApp(
        controller: RiskController(repository: repo, store: store),
        latest: LatestController(repository: repo, store: store),
        store: store,
        location: _FakeLocation(const LocationResult.ok(-7.54, 110.45)),
        showMap: false,
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kejadian'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('KEJADIAN TERBARU'), findsOneWidget);
    });
  }

  testWidgets('titik pasang fitur terpasang', (tester) async {
    await _pump(tester, const LocationResult.ok(-7.54, 110.45));
    await tester.tap(find.text('Kejadian'));
    await tester.pumpAndSettle();
    expect(find.byType(VolcanoStatusSection), findsOneWidget);
    await tester.tap(find.text('Siaga'));
    await tester.pumpAndSettle();
    expect(find.byType(SafePointsSection), findsOneWidget);
    expect(find.byType(CardEntry), findsOneWidget);
  });

  testWidgets('overlay pemodelan diberi label bukan tingkat KRB dan tanpa pil level', (tester) async {
    await _pump(tester, const LocationResult.ok(-8.4, 115.5)); // Karangasem (data tiruan)

    expect(find.text('KRB (CONTOH)'), findsOneWidget); // hanya zona tercatat yang punya level
    expect(find.textContaining('Pemodelan lahar'), findsOneWidget);
    expect(find.text('PEMODELAN, BUKAN TINGKAT KRB'), findsOneWidget);
  });

  testWidgets('titik kumpul tampil di tab Siaga (ponsel) dan di beranda desktop', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester, const LocationResult.ok(-7.54, 110.45), safePoints: MockSafePointsRepository(delay: Duration.zero));
    await tester.tap(find.text('Siaga'));
    await tester.pumpAndSettle();
    expect(find.text('TITIK KUMPUL TERDEKAT'), findsOneWidget);
    expect(find.text('CONTOH titik kumpul A'), findsOneWidget);

    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    expect(find.text('TITIK KUMPUL TERDEKAT'), findsOneWidget);
  });

  testWidgets('Malang tersedia sebagai pilihan lokasi dan tampil dengan namanya sendiri', (tester) async {
    await _pump(tester, const LocationResult.fail(LocationFailure.denied));
    await tester.tap(find.text('Pilih lokasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Malang, Jawa Timur'));
    await tester.pumpAndSettle();

    // Judul memakai nama pilihan pengguna; wilayah dari MAGMA diberi label sumbernya.
    expect(find.text('Malang, Jawa Timur'), findsWidgets);
    // Lokasi pilihan memakai namanya sendiri; wilayah dari MAGMA tidak ditampilkan.
    expect(find.textContaining('Wilayah menurut MAGMA'), findsNothing);
  });

  testWidgets('lokasi GPS menampilkan wilayah MAGMA dengan label sumbernya, bukan sebagai judul', (tester) async {
    await _pump(tester, const LocationResult.ok(-7.54, 110.45));
    expect(find.textContaining('Wilayah menurut MAGMA: MAGELANG'), findsWidgets);
    expect(find.text('MAGELANG'), findsNothing);
  });

  testWidgets('layar 320 px: nama lokasi di pil tidak terpotong', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester, const LocationResult.ok(-7.54, 110.45));

    final text = tester.widget<Text>(find.text('Lokasi saya').first);
    final box = tester.renderObject<RenderBox>(find.text('Lokasi saya').first);
    final painter = TextPainter(text: TextSpan(text: 'Lokasi saya', style: text.style), textDirection: TextDirection.ltr)..layout();
    expect(box.size.width, greaterThanOrEqualTo(painter.width - 1));
  });

  testWidgets('tab Siaga tanpa lokasi punya tombol untuk menentukan lokasi', (tester) async {
    await _pump(tester, const LocationResult.fail(LocationFailure.denied));
    await tester.tap(find.text('Siaga'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tentukan lokasi dulu'), findsOneWidget);
    expect(find.text('Gunakan lokasi saya'), findsOneWidget);
    expect(find.text('Pilih dari daftar'), findsOneWidget);
  });
}
