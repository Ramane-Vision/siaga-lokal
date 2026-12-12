import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_lokal/ui/about/about_page.dart';
import 'package:siaga_lokal/ui/widgets/disclaimer_footer.dart';

void main() {
  testWidgets('footer membuka halaman tentang dengan sumber, batas, lisensi, dan AI', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: DisclaimerFooter()))));
    await tester.tap(find.text('Tentang, sumber, dan lisensi'));
    await tester.pumpAndSettle();
    expect(find.byType(AboutPage), findsOneWidget);
    for (final h in ['SUMBER DATA', 'BATAS YANG KAMI SADARI', 'KOMPONEN DAN LISENSI', 'PENGGUNAAN AI']) {
      expect(find.text(h), findsOneWidget);
    }
    expect(find.textContaining('bukan jaminan keamanan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tanpa overflow di 320 px', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: AboutPage()));
    expect(tester.takeException(), isNull);
  });
}
