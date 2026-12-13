import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_lokal/data/external_repository.dart';
import 'package:siaga_lokal/ui/external/weather_badge.dart';

class _Gagal implements ExternalRepository {
  int panggilan = 0;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);

  @override
  fetchWeather(double lat, double lng) {
    panggilan++;
    return Future.error(Exception('mati'));
  }
}

void main() {
  testWidgets('gagal memuat tetap terlihat dan bisa dicoba lagi', (tester) async {
    final repo = _Gagal();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: WeatherBadge(repository: repo, lat: -7.5, lng: 110.2, now: DateTime(2026, 12, 13))),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cuaca belum tersedia'), findsOneWidget);

    await tester.tap(find.textContaining('Cuaca belum tersedia'));
    await tester.pumpAndSettle();
    expect(repo.panggilan, 2);
  });

  testWidgets('bentuk ringkas juga tetap terlihat dan bisa dicoba lagi saat gagal', (tester) async {
    final repo = _Gagal();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: WeatherBadge(repository: repo, lat: -7.5, lng: 110.2, now: DateTime(2026, 12, 13), compact: true),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cuaca belum tersedia'), findsOneWidget);

    await tester.tap(find.textContaining('Cuaca belum tersedia'));
    await tester.pumpAndSettle();
    expect(repo.panggilan, 2);
  });
}
