import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

Future<void> _pump(WidgetTester tester, LocationResult loc, {MockRiskRepository? repo, bool showMap = false, SafePointsRepository? safePoints}) async {
  SharedPreferences.setMockInitialValues({});
  final store = LocalStore();
  await tester.pumpWidget(SiagaApp(
    controller: RiskController(repository: repo ?? MockRiskRepository(delay: Duration.zero), store: store),
    store: store,
    location: _FakeLocation(loc),
    safePoints: safePoints,
    showMap: showMap,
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
    expect(find.text('Peta lokasi'.toUpperCase()), findsOneWidget);
  });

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
    expect(find.textContaining('Wilayah menurut MAGMA: '), findsOneWidget);
  });

  testWidgets('lokasi GPS tetap memakai wilayah dari MAGMA sebagai judul', (tester) async {
    await _pump(tester, const LocationResult.ok(-7.54, 110.45));
    expect(find.textContaining('Wilayah menurut MAGMA'), findsNothing);
    expect(find.text('MAGELANG'), findsWidgets);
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
