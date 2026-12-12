import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:siaga_lokal/data/local_store.dart';
import 'package:siaga_lokal/data/mock_repository.dart';
import 'package:siaga_lokal/ui/card/card_entry.dart';
import 'package:siaga_lokal/ui/card/card_page.dart';
import 'package:siaga_lokal/ui/card/card_text.dart';

void main() {
  const magelang = SavedPlace('Magelang', -7.54, 110.45);
  const bandung = SavedPlace('Bandung', -6.9, 107.6);

  test('teks kartu memuat zona, sumber, waktu, dan disclaimer tanpa klaim aman', () async {
    final env = await MockRiskRepository(delay: Duration.zero).fetchRisk(magelang.lat, magelang.lng);
    final t = cardText(magelang, env);
    expect(t, contains('Magelang'));
    expect(t, contains('Zona tercatat MAGMA'));
    expect(t, contains('Sumber: '));
    expect(t, contains('Bukan kanal peringatan resmi PVMBG'));
    expect(t, contains('openstreetmap.org'));
    expect(t, isNot(contains(' aman')));
  });

  test('titik tanpa zona ditulis bukan jaminan keamanan', () async {
    final env = await MockRiskRepository(delay: Duration.zero).fetchRisk(bandung.lat, bandung.lng);
    expect(cardText(bandung, env), contains('bukan jaminan keamanan'));
  });

  test('tautan geo memakai titik desimal dan lima angka', () {
    expect(geoUri(magelang), 'geo:-7.54000,110.45000');
  });

  testWidgets('halaman kartu menampilkan zona, QR, stempel sumber, dan tombol bagikan', (tester) async {
    final env = (await tester.runAsync(() => MockRiskRepository(delay: Duration.zero).fetchRisk(magelang.lat, magelang.lng)))!;
    await tester.pumpWidget(MaterialApp(home: CardPage(place: magelang, envelope: env)));
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('Bagikan ringkasan'), findsOneWidget);
    expect(find.text('Salin teks'), findsOneWidget);
    expect(find.text('Cetak atau simpan PDF'), findsOneWidget);
    expect(find.textContaining('Bukan kanal peringatan resmi PVMBG'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tombol di beranda membuka kartu', (tester) async {
    final env = (await tester.runAsync(() => MockRiskRepository(delay: Duration.zero).fetchRisk(magelang.lat, magelang.lng)))!;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: CardEntry(place: magelang, envelope: env)))));
    await tester.tap(find.text('Buka kartu'));
    await tester.pumpAndSettle();
    expect(find.byType(CardPage), findsOneWidget);
  });
}
