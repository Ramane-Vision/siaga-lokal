import '../config.dart';

/// Lapisan peta resmi MAGMA lewat WMS publik (tanpa token, hanya untuk menggambar peta).
/// Hanya nama layer berawalan `pmbgi:` yang diizinkan panitia; GetCapabilities ditolak (403) dan
/// tidak boleh dipanggil. Lapisan hanya ditampilkan apa adanya, tidak diprediksi ulang.
///
/// Dua jalur, hasil uji 13 Des 2026: ubin (GetMap) diambil langsung dari perangkat, karena MAGMA menjawab 403
/// untuk GetMap dari IP server dan untuk permintaan berheader Origin (browser). Legenda (GetLegendGraphic)
/// justru berhasil dari server, jadi lewat backend Siaga Lokal (dengan cache) agar tampil walau jaringan
/// pengguna tidak menjangkau MAGMA. Saat API_BASE kosong (mode tiruan), rute relatif tidak tersedia.
const String kWmsDirectUrl = 'https://vsi.esdm.go.id/data/api/public/geohazard/map-layer/wms';

/// Alamat legenda lewat backend.
final String kWmsBaseUrl = kApiBase.isEmpty
    ? '/api/map-layer/wms'
    : '${kApiBase.replaceFirst(RegExp(r'/$'), '')}/api/map-layer/wms';

/// Pemilih lapisan aktif bila aplikasi memakai backend. Bisa dimatikan dengan `--dart-define=ENABLE_WMS=false`.
const bool kShowMagmaLayers = bool.fromEnvironment('ENABLE_WMS', defaultValue: kApiBase != '');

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
    about: 'Area di sekitar gunung api yang berpotensi terdampak letusan. Dibagi tiga tingkat kawasan.',
  ),
  MapLayerDef(
    id: 'zona_rekomendasi',
    label: 'Zona rekomendasi gunung api',
    wmsName: 'pmbgi:ga_rek',
    about: 'Zona rekomendasi dari MAGMA di sekitar gunung api, berupa wilayah yang diminta dikosongkan atau dijauhi.',
  ),
  MapLayerDef(
    id: 'krb_gempa',
    label: 'Rawan gempa bumi',
    wmsName: 'pmbgi:krb_gempa_bumi_indonesia',
    about: 'Tingkat kerawanan wilayah terhadap guncangan gempa bumi.',
  ),
  MapLayerDef(
    id: 'krb_tsunami',
    label: 'Rawan tsunami',
    wmsName: 'pmbgi:krb_tsunami_indonesia',
    about: 'Wilayah pesisir yang berpotensi terendam tsunami.',
  ),
  MapLayerDef(
    id: 'potensi_tsunami',
    label: 'Potensi tsunami',
    wmsName: 'pmbgi:peta_potensi_tsunami_indonesia',
    about: 'Potensi tinggi tsunami di pesisir. Berbeda dari rawan tsunami: ini soal tinggi gelombang, bukan area.',
  ),
  MapLayerDef(
    id: 'zkgt',
    label: 'Kerentanan gerakan tanah',
    wmsName: 'pmbgi:zkgt_indonesia',
    about: 'Kerentanan lereng terhadap longsor dan gerakan tanah, tanpa memperhitungkan hujan.',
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
