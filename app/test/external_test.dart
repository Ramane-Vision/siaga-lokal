import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_lokal/models/external.dart';
import 'package:siaga_lokal/services/event_notifier.dart';

void main() {
  final latest = {
    'earthquake': {'data': {'id': 'a1', 'judul': 'Gempa di X'}},
    'vona': {'data': {'nomor': '2026/1', 'gunung': 'Merapi', 'ringkasan': 'abu'}},
    'ground_movement': null,
  };
  final bmkg = {'data': {'terbaru': {'waktu': 't1', 'magnitude': '5.4', 'wilayah': 'Laut Y', 'potensi': null}}};

  test('menyusun kejadian dan melewati sumber kosong', () {
    final e = eventsFrom(latest, bmkg);
    expect(e.map((x) => x.key), ['gempa:a1', 'vona:2026/1', 'bmkg:t1']);
    expect(e.last.title, 'Gempa M 5.4 (BMKG)');
    expect(e.last.body, 'Laut Y');
    expect(eventsFrom(null, null), isEmpty);
  });

  test('hanya kejadian baru dari sumber yang sudah tercatat', () {
    final e = eventsFrom(latest, bmkg);
    expect(newEvents(e, []), isEmpty);
    expect(newEvents(e, ['gempa:lama']).map((x) => x.key), ['gempa:a1']);
    expect(newEvents(e, ['gempa:a1', 'vona:2026/1', 'bmkg:t1']), isEmpty);
  });

  test('membaca respons cuaca dan gempa', () {
    final w = Weather.fromJson({'zona_waktu': 'GMT+7', 'jam': [{'waktu_lokal': '2026-12-13T03:00', 'hujan_mm': 0.4}]});
    expect(w.jam.single.hujanMm, 0.4);
    expect(w.jam.single.anginKmh, isNull);
    expect(BmkgQuakes.fromJson({'terbaru': null, 'dirasakan': []}).terbaru, isNull);
  });

  test('peta memakai titik koordinat BMKG, membuang duplikat, dan hanya menandai potensi tsunami yang dinyatakan', () {
    final quakes = BmkgQuakes.fromJson({
      'terbaru': {'waktu': '2026-12-12T10:00:00Z', 'lat': -7.5, 'lng': 112.3, 'magnitude': '5.1', 'potensi': 'Tidak berpotensi tsunami'},
      'signifikan': [
        {'waktu': '2026-12-12T10:00:00Z', 'lat': -7.5, 'lng': 112.3, 'magnitude': '5.1', 'potensi': 'Tidak berpotensi tsunami'},
        {'waktu': '2026-12-11T10:00:00Z', 'lat': -6.0, 'lng': 130.0, 'magnitude': '6.2', 'potensi': 'Berpotensi tsunami'},
        {'waktu': '2026-12-10T10:00:00Z', 'lat': 52.5, 'lng': 160.0, 'magnitude': '8.7', 'potensi': 'Berpotensi tsunami'},
      ],
      'dirasakan': [],
    });
    expect(quakes.mapEvents, hasLength(2));
    expect(quakes.mapEvents.first.hasTsunamiPotential, isFalse);
    expect(quakes.mapEvents.last.hasTsunamiPotential, isTrue);
  });
}
