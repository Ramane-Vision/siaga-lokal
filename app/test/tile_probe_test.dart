import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_lokal/data/map_layers.dart';
import 'package:siaga_lokal/ui/widgets/map_card.dart';
import 'package:siaga_lokal/util/tile_probe.dart';

void main() {
  test('ubin transparan penuh dianggap kosong, satu piksel terlihat cukup', () {
    final blank = Uint8List(256 * 256 * 4);
    expect(rgbaHasVisiblePixels(blank), isFalse);

    final faint = Uint8List.fromList(blank)..[3] = 6; // di bawah ambang
    expect(rgbaHasVisiblePixels(faint), isFalse);

    final dot = Uint8List.fromList(blank)..[4 * 1000 + 3] = 200;
    expect(rgbaHasVisiblePixels(dot), isTrue);
  });

  test('probe: kosong hanya bila ada ubin termuat dan tidak satu pun berisi data', () {
    final p = LayerDataProbe();
    expect(p.looksEmpty, isFalse); // belum ada ubin, belum bisa disimpulkan
    p.record(false);
    p.record(false);
    expect(p.looksEmpty, isTrue);
    p.record(true); // satu ubin berisi cukup untuk membatalkan
    expect(p.looksEmpty, isFalse);
    p.reset();
    expect(p.loaded, 0);
    expect(p.looksEmpty, isFalse);
  });

  test('pesan kosong: lapisan gunung api menyebut sekitar gunung api', () {
    expect(emptyLayerMessage(kInaRiskLayers.first), contains('sekitar gunung api'));
    expect(emptyLayerMessage(kStaticLayers.firstWhere((l) => l.id == 'zkgt')), isNot(contains('gunung api')));
    for (final l in [...kStaticLayers, ...kInaRiskLayers]) {
      expect(emptyLayerMessage(l), startsWith('Tidak ada data lapisan ini'));
    }
  });
}
