/// Lapisan peta resmi MAGMA lewat WMS publik (tanpa token, hanya untuk menggambar peta).
/// Hanya nama layer berawalan `pmbgi:` yang diizinkan panitia; GetCapabilities ditolak (403) dan
/// tidak boleh dipanggil. Lapisan hanya ditampilkan apa adanya, tidak diprediksi ulang.
/// Dimuat langsung dari perangkat (diizinkan panitia untuk render lapisan, 11 Des 2026). Sengaja tidak
/// lewat backend: semua ubin dari satu IP server berisiko ditolak firewall MAGMA.
const String kWmsBaseUrl = 'https://vsi.esdm.go.id/data/api/public/geohazard/map-layer/wms';

/// Pemilih lapisan disembunyikan: pada uji 13 Des 2026 WMS MAGMA tidak menjawab dan lapisan tidak
/// tergambar. Nyalakan lagi dengan `--dart-define=ENABLE_WMS=true` bila sudah terbukti jalan.
const bool kShowMagmaLayers = bool.fromEnvironment('ENABLE_WMS');

class MapLayerDef {
  const MapLayerDef({required this.id, required this.label, required this.wmsName, required this.about});

  final String id;
  final String label;

  /// Nama layer lengkap dengan workspace, mis. `pmbgi:krb_tsunami_indonesia`.
  final String wmsName;
  final String about;

  /// URL legenda resmi (GetLegendGraphic aktif menurut panitia).
  String get legendUrl => Uri.parse(kWmsBaseUrl).replace(queryParameters: {
        'service': 'WMS',
        'version': '1.1.1',
        'request': 'GetLegendGraphic',
        'layer': wmsName,
        'format': 'image/png',
      }).toString();
}

const List<MapLayerDef> kStaticLayers = [
  MapLayerDef(
    id: 'krb_gunungapi',
    label: 'Rawan gunung api',
    wmsName: 'pmbgi:KRB_GA_2023_KSP',
    about: 'Kawasan Rawan Bencana Gunung Api.',
  ),
  MapLayerDef(
    id: 'zona_rekomendasi',
    label: 'Zona rekomendasi gunung api',
    wmsName: 'pmbgi:ga_rek',
    about: 'Peta zona rekomendasi gunung api.',
  ),
  MapLayerDef(
    id: 'krb_gempa',
    label: 'Rawan gempa bumi',
    wmsName: 'pmbgi:krb_gempa_bumi_indonesia',
    about: 'Kawasan Rawan Bencana Gempa Bumi.',
  ),
  MapLayerDef(
    id: 'krb_tsunami',
    label: 'Rawan tsunami',
    wmsName: 'pmbgi:krb_tsunami_indonesia',
    about: 'Kawasan Rawan Bencana Tsunami.',
  ),
  MapLayerDef(
    id: 'potensi_tsunami',
    label: 'Potensi tsunami',
    wmsName: 'pmbgi:peta_potensi_tsunami_indonesia',
    about: 'Peta potensi tsunami.',
  ),
  MapLayerDef(
    id: 'zkgt',
    label: 'Kerentanan gerakan tanah',
    wmsName: 'pmbgi:zkgt_indonesia',
    about: 'Zona Kerentanan Gerakan Tanah.',
  ),
];

/// Prakiraan gerakan tanah bulanan: peta ZKGT PVMBG ditumpuk curah hujan BMKG (kata panitia).
/// Format nama: `prakiraan_{tahun 4 digit}_{bulan tanpa nol di depan}`.
MapLayerDef forecastLayer(DateTime now) => MapLayerDef(
      id: 'prakiraan',
      label: 'Prakiraan gerakan tanah bulan ini',
      wmsName: 'pmbgi:prakiraan_${now.year}_${now.month}',
      about: 'Peta kerentanan gerakan tanah PVMBG yang ditumpuk dengan curah hujan BMKG, bulan berjalan.',
    );
