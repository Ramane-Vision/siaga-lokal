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

enum MapLayerSource { magma, inarisk }

class MapLayerDef {
  const MapLayerDef({
    required this.id,
    required this.label,
    required this.about,
    this.wmsName = '',
    this.source = MapLayerSource.magma,
    this.inariskService,
  });

  final String id;
  final String label;

  /// Nama layer lengkap dengan workspace, mis. `pmbgi:krb_tsunami_indonesia`.
  final String wmsName;
  final String about;
  final MapLayerSource source;
  final String? inariskService;

  bool get isInaRisk => source == MapLayerSource.inarisk;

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

/// Baseline indeks bahaya dari InaRISK BNPB. Ini bukan zona operasional atau pengganti rekomendasi MAGMA.
const List<MapLayerDef> kInaRiskLayers = [
  MapLayerDef(
    id: 'inarisk_gunungapi',
    label: 'InaRISK · Bahaya gunung api',
    source: MapLayerSource.inarisk,
    inariskService: 'INDEKS_BAHAYA_GUNUNGAPI',
    about: 'Indeks bahaya dasar InaRISK BNPB; bukan KRB rinci, status gunung, atau rekomendasi evakuasi MAGMA.',
  ),
  MapLayerDef(
    id: 'inarisk_gempa',
    label: 'InaRISK · Bahaya gempa bumi',
    source: MapLayerSource.inarisk,
    inariskService: 'INDEKS_BAHAYA_GEMPABUMI',
    about: 'Indeks bahaya dasar InaRISK BNPB; bukan prediksi atau informasi gempa terkini.',
  ),
  MapLayerDef(
    id: 'inarisk_tsunami',
    label: 'InaRISK · Bahaya tsunami',
    source: MapLayerSource.inarisk,
    inariskService: 'INDEKS_BAHAYA_TSUNAMI',
    about: 'Indeks bahaya dasar InaRISK BNPB; bukan zona evakuasi atau peringatan tsunami aktif.',
  ),
  MapLayerDef(
    id: 'inarisk_longsor',
    label: 'InaRISK · Bahaya tanah longsor',
    source: MapLayerSource.inarisk,
    inariskService: 'INDEKS_BAHAYA_TANAHLONGSOR',
    about: 'Indeks bahaya dasar InaRISK BNPB; bukan prakiraan gerakan tanah bulanan.',
  ),
];

const Set<String> kInaRiskServices = {
  'INDEKS_BAHAYA_GUNUNGAPI',
  'INDEKS_BAHAYA_GEMPABUMI',
  'INDEKS_BAHAYA_TSUNAMI',
  'INDEKS_BAHAYA_TANAHLONGSOR',
};

/// URL image export per ubin ArcGIS ImageServer dalam Web Mercator.
/// Raster InaRISK berupa indeks 0 sampai 1 (abu-abu mentah). Aturan ini hanya mewarnainya untuk tampilan:
/// indeks dibagi tiga sama rata. Pembagian ini buatan Siaga Lokal, bukan klasifikasi resmi BNPB.
const String kInaRiskRenderingRule =
    '{"rasterFunction":"Colormap","rasterFunctionArguments":{"Colormap":[[1,0,170,0],[2,255,215,0],[3,215,0,0]],'
    '"Raster":{"rasterFunction":"Remap","rasterFunctionArguments":{"InputRanges":[0.0001,0.3333,0.3333,0.6667,0.6667,1.0001],'
    '"OutputValues":[1,2,3],"AllowUnmatched":false},"variableName":"Raster"}}}';

String inaRiskTileUrl(String service, int z, int x, int y, {int tileSize = 256}) {
  if (!kInaRiskServices.contains(service) || z < 0 || z > 22 || tileSize < 1 || tileSize > 512) {
    throw ArgumentError('InaRISK tile parameter is not allowed');
  }
  const world = 20037508.342789244;
  final span = (world * 2) / (1 << z);
  final west = -world + x * span;
  final east = west + span;
  final north = world - y * span;
  final south = north - span;
  return Uri.https(
    'gis.bnpb.go.id',
    '/server/rest/services/inarisk/$service/ImageServer/exportImage',
    {
      'bbox': '${west.toStringAsFixed(3)},${south.toStringAsFixed(3)},${east.toStringAsFixed(3)},${north.toStringAsFixed(3)}',
      'bboxSR': '3857',
      'imageSR': '3857',
      'size': '$tileSize,$tileSize',
      'format': 'png32',
      'transparent': 'true',
      'f': 'image',
      'renderingRule': kInaRiskRenderingRule,
    },
  ).toString();
}

/// Prakiraan gerakan tanah bulanan: peta ZKGT PVMBG ditumpuk curah hujan BMKG (kata panitia).
/// Format nama: `prakiraan_{tahun 4 digit}_{bulan tanpa nol di depan}`.
MapLayerDef forecastLayer(DateTime now) => MapLayerDef(
      id: 'prakiraan',
      label: 'Prakiraan gerakan tanah bulan ini',
      wmsName: 'pmbgi:prakiraan_${now.year}_${now.month}',
      about: 'Peta kerentanan gerakan tanah PVMBG yang ditumpuk dengan curah hujan BMKG, bulan berjalan.',
    );
