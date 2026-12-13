import 'dart:typed_data';

/// Apakah ubin RGBA punya piksel yang terlihat. Ubin transparan penuh berarti lapisan tidak punya data di sana.
bool rgbaHasVisiblePixels(Uint8List rgba, {int threshold = 8}) {
  for (var i = 3; i < rgba.length; i += 4) {
    if (rgba[i] > threshold) return true;
  }
  return false;
}

/// Mencatat ubin lapisan yang sudah termuat: berapa yang ada isinya dan berapa yang kosong.
class LayerDataProbe {
  int loaded = 0;
  int withData = 0;

  void record(bool hasData) {
    loaded++;
    if (hasData) withData++;
  }

  void reset() {
    loaded = 0;
    withData = 0;
  }

  /// Ada ubin yang termuat, tetapi tidak satu pun berisi data.
  bool get looksEmpty => loaded > 0 && withData == 0;
}
