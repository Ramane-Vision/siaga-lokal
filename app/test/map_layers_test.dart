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
      'pmbgi:krb_gempa_bumi_indonesia',
      'pmbgi:krb_tsunami_indonesia',
      'pmbgi:peta_potensi_tsunami_indonesia',
    ]));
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
}
