import 'envelope.dart';

/// Satu zona bahaya dari respons `my-location` MAGMA. Teks ditampilkan apa adanya,
/// tidak ditafsirkan ulang (Ketentuan Teknis 8.3).
enum HazardKind { volcano, groundMovement, earthquake, tsunami }

class HazardZone {
  const HazardZone({required this.title, this.detail, this.level, HazardKind? kind, this.modelOverlay = false}) : _kind = kind;
  final String title;
  final String? detail;
  final String? level;
  final HazardKind? _kind;

  /// True untuk `volcano_advisory`: overlay pemodelan (lahar, rombakan), bukan zona KRB.
  /// Dokumen API melarang menyajikannya sebagai tingkat KRB, jadi tidak dihitung sebagai zona tercatat.
  final bool modelOverlay;

  /// Jenis bahaya. Bila tidak diisi (mis. snapshot lama), ditebak dari judul zona.
  HazardKind? get kind => _kind ?? _inferKind(title);

  static HazardKind? _inferKind(String title) {
    final t = title.toLowerCase();
    if (t.contains('gunung api')) return HazardKind.volcano;
    if (t.contains('gerakan tanah')) return HazardKind.groundMovement;
    if (t.contains('gempa')) return HazardKind.earthquake;
    if (t.contains('tsunami')) return HazardKind.tsunami;
    return null;
  }
}

class RiskData {
  const RiskData({
    required this.provinsi,
    required this.kabKota,
    required this.zones,
  });

  final String provinsi;
  final String kabKota;
  final List<HazardZone> zones;

  /// Ada zona rawan yang tercatat (tidak termasuk overlay pemodelan).
  bool get hasZones => zones.any((z) => !z.modelOverlay);
  List<HazardZone> get recordedZones => [for (final z in zones) if (!z.modelOverlay) z];
  List<HazardZone> get overlays => [for (final z in zones) if (z.modelOverlay) z];

  /// Menerima badan respons MAGMA `{success, data:{...}}` maupun isi `data` langsung.
  /// Pemetaan field sudah dicocokkan dengan respons nyata `my-location` (11 Des 2026).
  factory RiskData.fromUpstream(Map<String, dynamic> body) {
    final d = (body['data'] is Map) ? Map<String, dynamic>.from(body['data'] as Map) : body;
    final zones = <HazardZone>[];

    final v = d['volcano'];
    if (v is Map) {
      zones.add(HazardZone(
        title: 'Kawasan Rawan Bencana Gunung Api ${v['namobj'] ?? ''}'.trim(),
        detail: v['remark'] as String?,
        level: v['indga'] != null ? 'KRB ${v['indga']}' : null, // indga = tingkat KRB 1-3 (dokumen API)
        kind: HazardKind.volcano,
      ));
    }
    final a = d['volcano_advisory'];
    if (a is Map) {
      zones.add(HazardZone(
        title: (a['namobj'] as String?)?.trim().isNotEmpty == true ? a['namobj'] as String : 'Pemodelan bahaya gunung api',
        detail: a['remark'] as String?,
        kind: HazardKind.volcano,
        modelOverlay: true,
      ));
    }
    final g = d['ground_movement'];
    if (g is Map) {
      zones.add(HazardZone(
        title: 'Zona kerentanan gerakan tanah',
        detail: g['keterangan'] as String?,
        level: g['unsur'] as String?,
        kind: HazardKind.groundMovement,
      ));
    }
    final e = d['earthquake'];
    if (e is Map) {
      zones.add(HazardZone(
        title: 'Kawasan rawan gempa bumi',
        detail: e['namobj'] as String?,
        level: e['kelas'] as String?,
        kind: HazardKind.earthquake,
      ));
    }
    final t = d['tsunami'];
    if (t is Map) {
      zones.add(HazardZone(
        title: 'Kawasan rawan tsunami',
        detail: (t['keterangan'] ?? t['namobj']) as String?,
        level: (t['kelas'] ?? t['unsur']) as String?,
        kind: HazardKind.tsunami,
      ));
    }

    return RiskData(
      provinsi: d['provinsi'] as String? ?? '-',
      kabKota: d['kab_kota'] as String? ?? '-',
      zones: zones,
    );
  }

  Map<String, dynamic> toJson() => {
        'provinsi': provinsi,
        'kab_kota': kabKota,
        'zones': [
          for (final z in zones) {'title': z.title, 'detail': z.detail, 'level': z.level, 'kind': z.kind?.name, 'overlay': z.modelOverlay}
        ],
      };

  factory RiskData.fromJson(Map<String, dynamic> j) => RiskData(
        provinsi: j['provinsi'] as String? ?? '-',
        kabKota: j['kab_kota'] as String? ?? '-',
        zones: [
          for (final z in (j['zones'] as List? ?? const []))
            HazardZone(
              title: (z as Map)['title'] as String,
              detail: z['detail'] as String?,
              level: z['level'] as String?,
              kind: HazardKind.values.where((k) => k.name == z['kind']).firstOrNull,
              modelOverlay: z['overlay'] as bool? ?? false,
            )
        ],
      );
}

typedef RiskEnvelope = Envelope<RiskData>;
