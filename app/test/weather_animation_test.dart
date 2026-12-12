import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_lokal/ui/external/weather_animation.dart';

void main() {
  test('kode WMO dipetakan ke gambar', () {
    expect(skyFrom(0, day: true), Sky.cerah);
    expect(skyFrom(1, day: false), Sky.malamCerah);
    expect(skyFrom(3), Sky.berawan);
    expect(skyFrom(48), Sky.kabut);
    expect(skyFrom(51), Sky.gerimis);
    expect(skyFrom(61), Sky.hujan);
    expect(skyFrom(95), Sky.petir);
    expect(skyFrom(null, rain: 0.4), Sky.hujan);
  });

  testWidgets('semua gambar tergambar; diam bila kurangi animasi', (tester) async {
    for (final sky in Sky.values) {
      await tester.pumpWidget(MaterialApp(home: WeatherAnimation(key: ValueKey(sky), sky: sky)));
      await tester.pump(const Duration(milliseconds: 2300));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const MaterialApp(
      home: MediaQuery(data: MediaQueryData(disableAnimations: true), child: WeatherAnimation(sky: Sky.hujan)),
    ));
    await tester.pumpAndSettle();
  });
}
