import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_lokal/data/map_layers.dart';

void main() {
  test('semua layer memakai workspace pmbgi dan nama dari daftar panitia', () {
    for (final l in kStaticLayers) {
      expect(l.wmsName, startsWith('pmbgi:'), reason: l.id);
    }
    expect(kStaticLayers.map((l) => l.wmsName), containsAll([
      'pmbgi:KRB_GA_2023_KSP',
      'pmbgi:ga_rek',
      'pmbgi:zkgt_indonesia',
    ]));
    expect(kStaticLayers.map((l) => l.id), isNot(contains('krb_gempa')));
    expect(kStaticLayers.map((l) => l.id), isNot(contains('krb_tsunami')));
  });

  test('prakiraan: bulan tanpa nol di depan (Januari = 1, Desember = 12)', () {
    expect(forecastLayer(DateTime(2026, 1, 15)).wmsName, 'pmbgi:prakiraan_2026_1');
    expect(forecastLayer(DateTime(2026, 10, 1)).wmsName, 'pmbgi:prakiraan_2026_10');
    expect(forecastLayer(DateTime(2026, 12, 11)).wmsName, 'pmbgi:prakiraan_2026_12');
  });

  test('URL legenda memakai GetLegendGraphic, bukan GetCapabilities', () {
    final url = kStaticLayers.first.legendUrl;
    expect(url, startsWith(kWmsBaseUrl));
    expect(url, contains('/api/map-layer/wms?'));
    expect(url, contains('request=GetLegendGraphic'));
    expect(url.toLowerCase(), isNot(contains('getcapabilities')));
  });

  test('alternatif InaRISK memakai layanan raster BNPB dan membentuk ubin ArcGIS', () {
    expect(kInaRiskLayers.map((l) => l.inariskService), containsAll([
      'INDEKS_BAHAYA_GUNUNGAPI',
      'INDEKS_BAHAYA_TANAHLONGSOR',
    ]));
    final uri = Uri.parse(inaRiskTileUrl('INDEKS_BAHAYA_GUNUNGAPI', 11, 1652, 1067));
    expect(uri.host, 'gis.bnpb.go.id');
    expect(uri.path, endsWith('/layer_bahaya_letusan_gunungapi/MapServer/export'));
    final quake = Uri.parse(inaRiskTileUrl('INDEKS_BAHAYA_GEMPABUMI', 11, 1652, 1067));
    expect(quake.path, endsWith('/layer_bahaya_gempabumi/ImageServer/exportImage'));
    expect(quake.queryParameters['renderingRule'], '{"rasterFunction":"layer_bahaya_gempabumi"}');
    expect(uri.queryParameters['bboxSR'], '3857');
    expect(uri.queryParameters['imageSR'], '3857');
    expect(uri.queryParameters['f'], 'image');
    expect(uri.queryParameters['bbox']!.split(','), hasLength(4));
    expect(() => inaRiskTileUrl('OTHER_SERVER', 11, 1652, 1067), throwsArgumentError);
  });

  test('peta risiko gempa/tsunami tidak bersaing dengan kejadian gempa BMKG', () {
    expect(kInaRiskLayers.map((l) => l.inariskService), isNot(contains('INDEKS_BAHAYA_GEMPABUMI')));
    expect(kInaRiskLayers.map((l) => l.inariskService), isNot(contains('INDEKS_BAHAYA_TSUNAMI')));
  });

  test('tanpa API_BASE ubin InaRISK tidak memakai cache backend', () {
    expect(inaRiskProxyTileUrl('INDEKS_BAHAYA_GUNUNGAPI', 9, 100, 200), isNull); // tanpa API_BASE (tes)
  });

  test('peta risiko gempa/tsunami tidak bersaing dengan kejadian gempa BMKG', () {
    expect(kInaRiskLayers.map((l) => l.inariskService), isNot(contains('INDEKS_BAHAYA_GEMPABUMI')));
    expect(kInaRiskLayers.map((l) => l.inariskService), isNot(contains('INDEKS_BAHAYA_TSUNAMI')));
  });
}
