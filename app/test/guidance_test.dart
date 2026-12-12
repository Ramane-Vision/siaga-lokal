import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siaga_lokal/data/local_store.dart';
import 'package:siaga_lokal/data/mock_repository.dart';
import 'package:siaga_lokal/state/latest_controller.dart';
import 'package:siaga_lokal/ui/widgets/guidance_card.dart';

Future<LatestController> _pump(WidgetTester tester, {bool failing = false}) async {
  SharedPreferences.setMockInitialValues({});
  final c = LatestController(
    repository: MockRiskRepository(failing: failing, delay: Duration.zero),
    store: LocalStore(),
  );
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: ListenableBuilder(
          listenable: c,
          builder: (_, _) => GuidanceCard(isMock: true, latest: c, now: DateTime.now()),
        ),
      ),
    ),
  ));
  c.load();
  await tester.pumpAndSettle();
  return c;
}

void main() {
  testWidgets('menampilkan rekomendasi MAGMA utuh dengan kejadian dan stempel sumber', (tester) async {
    await _pump(tester);
    expect(find.text('1. Teks contoh rekomendasi.'), findsOneWidget);
    expect(find.textContaining('bukan untuk lokasi Anda'), findsOneWidget);
    expect(find.textContaining('Bukan kanal peringatan resmi PVMBG'), findsOneWidget);
    expect(find.textContaining('aman'), findsNothing);
  });

  testWidgets('tanpa data dan tanpa salinan: pesan jelas dan tombol muat ulang', (tester) async {
    await _pump(tester, failing: true);
    expect(find.textContaining('belum bisa dimuat'), findsOneWidget);
    expect(find.text('Muat ulang rekomendasi'), findsOneWidget);
  });

  testWidgets('tanpa pengendali: pesan tetap, tanpa spinner', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: GuidanceCard(isMock: true))));
    expect(find.textContaining('belum tersedia'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
