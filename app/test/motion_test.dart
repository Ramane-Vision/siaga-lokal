import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_lokal/ui/motion/motion.dart';

Widget _app(Widget child, {bool reduce = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Scaffold(body: child),
      ),
    );

void main() {
  testWidgets('CountUp berakhir di nilai sebenarnya', (tester) async {
    await tester.pumpWidget(_app(const CountUp(value: 42, style: TextStyle())));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('42'), findsNothing); // masih menghitung
    await tester.pumpAndSettle();
    expect(find.text('42'), findsOneWidget);
  });

  testWidgets('CountUp langsung menampilkan nilai bila animasi dikurangi', (tester) async {
    await tester.pumpWidget(_app(const CountUp(value: 24, style: TextStyle()), reduce: true));
    expect(find.text('24'), findsOneWidget);
  });

  testWidgets('FadeSlideIn menampilkan isi, dan langsung penuh bila animasi dikurangi', (tester) async {
    await tester.pumpWidget(_app(const FadeSlideIn(index: 2, child: Text('isi'))));
    await tester.pumpAndSettle();
    expect(find.text('isi'), findsOneWidget);
    await tester.pumpWidget(_app(const FadeSlideIn(child: Text('isi2')), reduce: true));
    expect(find.byType(Opacity), findsNothing);
    expect(find.text('isi2'), findsOneWidget);
  });

  testWidgets('kerangka muat tidak menahan pumpAndSettle bila animasi dikurangi', (tester) async {
    await tester.pumpWidget(_app(const SkeletonLines(), reduce: true));
    await tester.pumpAndSettle();
    expect(find.byType(SkeletonLines), findsOneWidget);
  });
}
