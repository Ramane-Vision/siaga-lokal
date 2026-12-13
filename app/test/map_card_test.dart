import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_lokal/data/map_layers.dart';
import 'package:siaga_lokal/models/geofence.dart';
import 'package:siaga_lokal/ui/theme.dart';
import 'package:siaga_lokal/ui/widgets/disclaimer_footer.dart';
import 'package:siaga_lokal/ui/widgets/map_card.dart';

Future<void> _pump(WidgetTester tester, {Size size = const Size(390, 844), double textScale = 1, bool tall = true, Future<DateTime?> Function(String)? savedLayerStatus}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: buildTheme(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: Scaffold(
      body: SingleChildScrollView(
        child: Column(children: [
          MapCard(
            lat: -7.4797,
            lng: 110.2177,
            clock: () => DateTime(2026, 12, 13, 8),
            tall: tall,
            showLayers: true,
            savedLayerStatus: savedLayerStatus ?? (_) async => null,
          ),
          const DisclaimerFooter(),
        ]),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.byIcon(LucideIcons.layers));
  await tester.pumpAndSettle();
}

Future<void> _tapSheetOption(WidgetTester tester, Finder option) async {
  await tester.ensureVisible(option);
  await tester.tap(option);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('satu tombol Lapisan menggantikan deretan kapsul', (tester) async {
    await _pump(tester);
    expect(find.text('Tanpa lapisan'), findsOneWidget);
    expect(find.byType(FilterChip), findsNothing);
    expect(find.text('Rawan gunung api'), findsNothing); // belum dibuka, tidak ada yang terpotong
  });

  testWidgets('lembar lapisan memuat semua lapisan resmi dan keterangan sumbernya', (tester) async {
    await _pump(tester);
    await _openSheet(tester);
    expect(find.text('LAPISAN PETA'), findsOneWidget);
    expect(find.textContaining('Gempa BMKG tampil sebagai penanda'), findsOneWidget);
    expect(find.textContaining('Lapisan operasional MAGMA Indonesia, PVMBG'), findsOneWidget);
    for (final l in kStaticLayers) {
      expect(find.text(l.label), findsOneWidget, reason: l.id);
    }
    expect(find.textContaining('Prakiraan gerakan tanah'), findsWidgets);
    expect(find.textContaining('Alternatif InaRISK BNPB'), findsOneWidget);
    for (final l in kInaRiskLayers) {
      expect(find.text(l.label), findsOneWidget, reason: l.id);
    }
    expect(find.text('Tanpa lapisan'), findsNWidgets(2)); // tombol dan pilihan
  });

  testWidgets('memilih lapisan menampilkan sumber, waktu muat, bukan kanal resmi, dan legenda', (tester) async {
    await _pump(tester);
    await _openSheet(tester);
    await _tapSheetOption(tester, find.text('Rawan gunung api').last);
    expect(find.text('Rawan gunung api'), findsWidgets);
    expect(find.textContaining('Sumber: MAGMA Indonesia, PVMBG'), findsOneWidget);
    expect(find.textContaining('Bukan kanal peringatan resmi PVMBG'), findsWidgets);
    expect(find.text('Lihat legenda'), findsOneWidget);
  });

  testWidgets('menu lapisan tanpa catatan MAGMA saat belum ada yang gagal', (tester) async {
    await _pump(tester);
    await _openSheet(tester);
    expect(find.byKey(const ValueKey('catatan-magma-tak-menjawab')), findsNothing);
  });

  testWidgets('lapisan MAGMA dilayani dari ubin tersimpan: legenda memberi label "Lapisan tersimpan, diambil ..."', (tester) async {
    final diminta = <String>[];
    await _pump(tester, savedLayerStatus: (layer) async {
      diminta.add(layer);
      return DateTime(2026, 12, 13, 20, 45);
    });
    await _openSheet(tester);
    await _tapSheetOption(tester, find.text(kStaticLayers.first.label).last);
    expect(find.byKey(const ValueKey('catatan-lapisan-tersimpan')), findsNothing);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
    expect(diminta, [kStaticLayers.first.wmsName]);
    final note = find.byKey(const ValueKey('catatan-lapisan-tersimpan'));
    expect(note, findsOneWidget);
    expect(tester.widget<Text>(note).data, contains('Lapisan tersimpan, diambil 13 Des 2026, 20.45'));
    expect(tester.widget<Text>(note).data, contains('bukan data terkini'));
  });

  testWidgets('lapisan segar atau InaRISK: tanpa label tersimpan dan server tidak ditanya untuk InaRISK', (tester) async {
    var dipanggil = 0;
    await _pump(tester, savedLayerStatus: (layer) async {
      dipanggil++;
      return null;
    });
    await _openSheet(tester);
    await _tapSheetOption(tester, find.text(kInaRiskLayers.first.label).last);
    await tester.pump(const Duration(seconds: 5));
    expect(dipanggil, 0);
    expect(find.byKey(const ValueKey('catatan-lapisan-tersimpan')), findsNothing);
    await _openSheet(tester);
    await _tapSheetOption(tester, find.text(kStaticLayers.first.label).last);
    await tester.pump(const Duration(seconds: 4));
    expect(dipanggil, 1);
    expect(find.byKey(const ValueKey('catatan-lapisan-tersimpan')), findsNothing);
  });

  testWidgets('lapisan MAGMA tak termuat dalam batas waktu: menu memberi catatan dan InaRISK tetap bisa dipilih', (tester) async {
    await _pump(tester);
    await _openSheet(tester);
    await _tapSheetOption(tester, find.text(kStaticLayers.first.label).last);
    await tester.pump(kLayerTimeout + const Duration(seconds: 1));
    await _openSheet(tester);
    expect(find.byKey(const ValueKey('catatan-magma-tak-menjawab')), findsOneWidget);
    expect(find.textContaining('InaRISK di atas tetap bisa dipakai'), findsOneWidget);
    for (final l in kInaRiskLayers) {
      expect(find.text(l.label), findsOneWidget, reason: l.id);
    }
  });

  testWidgets('lapisan alternatif memberi atribusi BNPB dan menjelaskan bahwa data bukan real-time', (tester) async {
    await _pump(tester);
    await _openSheet(tester);
    final option = find.text(kInaRiskLayers.first.label);
    await _tapSheetOption(tester, option);
    expect(find.textContaining('Sumber: InaRISK, BNPB'), findsOneWidget);
    expect(find.textContaining('bukan peringatan real-time'), findsOneWidget);
    expect(find.textContaining('Sumber: MAGMA Indonesia, PVMBG'), findsNothing);
  });

  testWidgets('ganti lapisan memakai penyedia ubin baru, bukan yang koneksinya sudah ditutup', (tester) async {
    await _pump(tester);
    TileProvider aktif() => tester.widgetList<TileLayer>(find.byType(TileLayer)).last.tileProvider;
    final terpakai = <TileProvider>[];
    for (final label in [kStaticLayers.first.label, kStaticLayers.last.label, kInaRiskLayers.first.label]) {
      await _openSheet(tester);
      await _tapSheetOption(tester, find.text(label).last);
      terpakai.add(aktif());
    }
    expect(terpakai.toSet(), hasLength(3));
  });

  testWidgets('memilih Tanpa lapisan menghapus lapisan dan keterangannya', (tester) async {
    await _pump(tester);
    await _openSheet(tester);
    await _tapSheetOption(tester, find.text('Zona rekomendasi gunung api').last);
    expect(find.textContaining('Sumber: MAGMA Indonesia, PVMBG'), findsOneWidget);

    await _openSheet(tester);
    await _tapSheetOption(tester, find.text('Tanpa lapisan').last);
    expect(find.textContaining('Sumber: MAGMA Indonesia, PVMBG'), findsNothing);
    expect(find.text('Lihat legenda'), findsNothing);
  });

  testWidgets('menutup lembar tanpa memilih tidak mengubah lapisan', (tester) async {
    await _pump(tester);
    await _openSheet(tester);
    await _tapSheetOption(tester, find.text('Zona rekomendasi gunung api').last);
    await _openSheet(tester);
    await tester.tapAt(const Offset(200, 40)); // area gelap di luar lembar
    await tester.pumpAndSettle();
    expect(find.textContaining('Sumber: MAGMA Indonesia, PVMBG'), findsOneWidget);
  });

  testWidgets('footer ringkas: satu blok bersumber, tanpa teks panjang', (tester) async {
    await _pump(tester);
    expect(find.textContaining('Bukan kanal peringatan resmi PVMBG. Data: '), findsOneWidget);
    expect(find.textContaining('Untuk keputusan keselamatan'), findsNothing);
    expect(find.text('Ketentuan & sumber data'), findsOneWidget);
  });

  for (final size in const [Size(320, 700), Size(390, 844), Size(768, 1024), Size(1280, 900)]) {
    for (final scale in const [1.0, 1.6]) {
      testWidgets('tanpa overflow di ${size.width.toInt()} px, teks $scale×', (tester) async {
        await _pump(tester, size: size, textScale: scale);
        expect(tester.takeException(), isNull);
        await _openSheet(tester);
        expect(tester.takeException(), isNull);
        await _tapSheetOption(tester, find.text('Zona rekomendasi gunung api').last);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('lingkaran gunung api digambar tanpa CircleLayer (rusak di web) dan tanpa galat', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: Scaffold(
        body: SingleChildScrollView(
          child: MapCard(
            showLayers: true,
            lat: -7.60,
            lng: 110.45,
            tall: true,
            clock: () => DateTime(2026, 12, 13, 8),
            zones: const [
              VolcanoZone(kode: 'MER', nama: 'Merapi', level: 3, lat: -7.5407, lng: 110.4457, radiusKm: 7),
              VolcanoZone(kode: 'XXX', nama: 'Tanpa jarak', level: 2, lat: -7.0, lng: 110.0),
            ],
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(CircleLayer), findsNothing);
    expect(find.byIcon(LucideIcons.mountain), findsOneWidget); // Tanpa jarak: di luar layar, tidak dilukis
  });
}
