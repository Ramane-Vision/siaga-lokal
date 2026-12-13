import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_lokal/data/external_repository.dart';
import 'package:siaga_lokal/models/envelope.dart';
import 'package:siaga_lokal/models/external.dart';
import 'package:siaga_lokal/models/geofence.dart';
import 'package:siaga_lokal/models/latest.dart';
import 'package:siaga_lokal/ui/external/bmkg_section.dart';
import 'package:siaga_lokal/ui/external/charts.dart';
import 'package:siaga_lokal/ui/theme.dart';
import 'package:siaga_lokal/ui/widgets/latest_card.dart';

class _FakeExternal implements ExternalRepository {
  @override
  Future<Envelope<BmkgQuakes>> fetchQuakes() async => Envelope(
        data: const BmkgQuakes(
          terbaru: BmkgQuake(tanggal: '13 Des 2026', jam: '01:00 WIB', magnitude: '5.0', kedalaman: '10 km', wilayah: 'Wilayah terbaru contoh', potensi: 'Tidak berpotensi tsunami'),
          dirasakan: [
            BmkgQuake(tanggal: '12 Des 2026', jam: '20:00 WIB', magnitude: '4.1', kedalaman: '8 km', wilayah: 'Wilayah dirasakan contoh', dirasakan: 'II Contoh'),
          ],
        ),
        meta: Meta(source: 'BMKG (contoh)', fetchedAt: DateTime(2026, 12, 13, 1), stale: false, disclaimer: 'x'),
      );

  @override
  Future<Envelope<Weather>> fetchWeather(double lat, double lng) => throw UnimplementedError();

  @override
  Future<Envelope<List<VolcanoZone>>> fetchZones(double lat, double lng) => throw UnimplementedError();
}

Future<void> _show(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: Scaffold(body: SingleChildScrollView(child: child))));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Kejadian terbaru: ringkasan dilipat, dibuka tampil utuh', (tester) async {
    final events = LatestEvents.fromJson({
      'earthquake': {
        'data': {'judul': 'Judul laporan gempa contoh yang cukup panjang', 'magnitude': 5.0, 'lokasi': 'LOKASI CONTOH', 'waktu_lokal': '2026-12-01 10:00:00', 'zona_waktu': 'WIB'},
        'meta': {'source': 'DATA TIRUAN (bukan MAGMA)', 'fetched_at': DateTime.now().toUtc().toIso8601String(), 'stale': false, 'disclaimer': 'x'},
      },
    });
    await _show(tester, LatestCard(events: events, now: DateTime.now()));

    expect(find.text('Lihat ringkasan'), findsWidgets);
    expect(find.text('Judul laporan gempa contoh yang cukup panjang'), findsNothing);

    await tester.tap(find.text('Lihat ringkasan').first);
    await tester.pumpAndSettle();
    // Judul, sumber dan umur data tetap terlihat di kartu; teks resmi tampil utuh setelah dibuka.
    expect(find.text('Judul laporan gempa contoh yang cukup panjang'), findsOneWidget);
    expect(find.textContaining('Sumber:'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Gempa menurut BMKG: baris judul tampil, rincian dilipat kecuali yang terbaru', (tester) async {
    await _show(tester, BmkgSection(repository: _FakeExternal(), now: DateTime(2026, 12, 13, 2)));

    expect(find.text('GEMPA BUMI MENURUT BMKG'), findsOneWidget);
    expect(find.text('4,1'), findsWidgets);
    expect(find.text('Wilayah terbaru contoh'), findsOneWidget);
    expect(find.text('Tidak berpotensi tsunami'), findsOneWidget);
    expect(find.text('Wilayah dirasakan contoh'), findsOneWidget);
    expect(find.text('Dirasakan: II Contoh'), findsNothing); // rincian dilipat

    await tester.tap(find.text('Wilayah dirasakan contoh'));
    await tester.pumpAndSettle();
    expect(find.text('Dirasakan: II Contoh'), findsOneWidget);
  });

  testWidgets('grafik magnitudo bisa digeser dengan mouse', (tester) async {
    await _show(tester, SizedBox(width: 300, child: BubbleStrip(title: 'Uji', items: [for (var i = 0; i < 15; i++) ('$i Des', 3 + i / 10)])));
    final awal = tester.getTopLeft(find.text('14 Des')).dx;
    await tester.drag(find.text('1 Des'), const Offset(-200, 0), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('14 Des')).dx, lessThan(awal - 100));
  });
}
