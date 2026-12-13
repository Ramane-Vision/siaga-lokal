import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_lokal/data/external_repository.dart';
import 'package:siaga_lokal/models/envelope.dart';
import 'package:siaga_lokal/models/external.dart';
import 'package:siaga_lokal/models/geofence.dart';
import 'package:siaga_lokal/ui/external/tsunami_section.dart';
import 'package:siaga_lokal/ui/theme.dart';

class _Repo implements ExternalRepository {
  _Repo(this.data);
  final BmkgQuakes data;

  @override
  Future<Envelope<BmkgQuakes>> fetchQuakes() async =>
      Envelope(data: data, meta: Meta(source: 'BMKG (contoh)', fetchedAt: DateTime(2026, 12, 13, 22), stale: false, disclaimer: 'x'));

  @override
  Future<Envelope<Weather>> fetchWeather(double lat, double lng) => throw UnimplementedError();

  @override
  Future<Envelope<List<VolcanoZone>>> fetchZones(double lat, double lng) => throw UnimplementedError();
}

const _aman = BmkgQuake(waktu: '2026-12-13T10:00:00+00:00', magnitude: '5.0', wilayah: 'Laut A', potensi: 'Tidak berpotensi tsunami');
const _tsunami = BmkgQuake(
  waktu: '2026-12-13T12:00:00+00:00',
  tanggal: '13 Des 2026',
  jam: '19:00:00 WIB',
  magnitude: '7.1',
  kedalaman: '10 km',
  wilayah: 'Laut Contoh',
  potensi: 'Berpotensi tsunami untuk diteruskan pada masyarakat',
);

Future<void> _show(WidgetTester tester, BmkgQuakes data) async {
  tester.view.physicalSize = const Size(390, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: buildTheme(),
    home: Scaffold(body: SingleChildScrollView(child: TsunamiSection(repository: _Repo(data), now: DateTime(2026, 12, 13, 22, 5)))),
  ));
  await tester.pumpAndSettle();
}

void main() {
  test('tsunamiQuakes: hanya yang berpotensi, tanpa duplikat, terbaru dulu', () {
    const older = BmkgQuake(waktu: '2026-12-01T00:00:00+00:00', magnitude: '6.9', wilayah: 'Lama', potensi: 'Berpotensi tsunami');
    final list = tsunamiQuakes(const BmkgQuakes(terbaru: _tsunami, signifikan: [_aman, older, _tsunami], dirasakan: [_tsunami]));
    expect(list.map((q) => q.wilayah), ['Laut Contoh', 'Lama']);
    expect(tsunamiQuakes(const BmkgQuakes(terbaru: _aman)), isEmpty);
  });

  testWidgets('tanpa gempa berpotensi tsunami: dinyatakan, dengan jumlah yang diperiksa dan catatan sumber', (tester) async {
    await _show(tester, const BmkgQuakes(terbaru: _aman, signifikan: [_aman]));
    expect(find.text('TSUNAMI MENURUT BMKG'), findsOneWidget);
    expect(find.text('Tidak ada gempa berpotensi tsunami'), findsOneWidget);
    expect(find.textContaining('1 gempa diperiksa'), findsOneWidget);
    expect(find.textContaining('Bukan peringatan dini tsunami resmi'), findsOneWidget);
    expect(find.textContaining('Sumber:'), findsWidgets);
  });

  testWidgets('ada gempa berpotensi tsunami: dihitung, ditampilkan, teks BMKG apa adanya', (tester) async {
    await _show(tester, const BmkgQuakes(terbaru: _tsunami, signifikan: [_aman]));
    expect(find.text('1 gempa berpotensi tsunami'), findsOneWidget);
    expect(find.text('M 7,1 · Laut Contoh'), findsOneWidget);
    expect(find.text('Berpotensi tsunami untuk diteruskan pada masyarakat'), findsOneWidget); // baris pertama terbuka
    expect(find.text('Tidak ada gempa berpotensi tsunami'), findsNothing);
  });
}
