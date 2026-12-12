import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_lokal/ui/widgets/expandable_text.dart';

void main() {
  Future<void> pump(WidgetTester tester, String text) =>
      tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: SizedBox(width: 300, child: ExpandableText(text))))));

  testWidgets('teks panjang dilipat dan bisa dibuka utuh', (tester) async {
    final long = 'kalimat rekomendasi yang panjang sekali ' * 20;
    await pump(tester, long);
    expect(tester.widget<Text>(find.text(long)).maxLines, 3);

    await tester.tap(find.text('Selengkapnya'));
    await tester.pump();
    expect(tester.widget<Text>(find.text(long)).maxLines, isNull);
    expect(find.text('Ringkas'), findsOneWidget);
  });

  testWidgets('teks pendek tidak diberi tombol', (tester) async {
    await pump(tester, 'Pendek.');
    expect(find.text('Selengkapnya'), findsNothing);
  });
}
