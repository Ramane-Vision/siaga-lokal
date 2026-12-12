import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_lokal/models/geofence.dart';

void main() {
  const merapi = VolcanoZone(kode: 'MER', nama: 'Merapi', level: 3, lat: -7.542, lng: 110.442, radiusKm: 7);
  const tanpa = VolcanoZone(kode: 'XXX', nama: 'X', level: 2, lat: -7.542, lng: 110.442);

  test('di dalam dan di luar lingkaran', () {
    expect(merapi.contains(-7.56, 110.442), isTrue);
    expect(merapi.contains(-7.4797, 110.2177), isFalse);
    expect(tanpa.contains(-7.542, 110.442), isFalse);
  });

  test('hanya yang baru dimasuki', () {
    expect(newlyEntered([merapi, tanpa], -7.56, 110.442, {}).map((z) => z.kode), ['MER']);
    expect(newlyEntered([merapi], -7.56, 110.442, {'MER'}), isEmpty);
  });

  test('membaca respons server', () {
    final z = VolcanoZone.listFromJson({'zona': [{'kode': 'AWU', 'nama': 'Awu', 'level': 3, 'lat': 3.68, 'lng': 125.45, 'radius_km': 4}]});
    expect(z.single.radiusKm, 4);
  });
}
