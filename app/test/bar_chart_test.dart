import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_lokal/ui/external/bar_chart.dart';

void main() {
  testWidgets('hanya nilai tertinggi yang dilabeli, nilai kosong tidak membuat galat', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: MiniBarChart(title: 'Hujan', unit: ' mm', bars: [('00', 0.1), ('03', 0.5), ('06', null)])),
    ));
    expect(find.text('0.5 mm'), findsOneWidget);
    expect(find.text('0.1 mm'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
