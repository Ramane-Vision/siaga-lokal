import 'envelope.dart';

/// Satu zona bahaya dari respons `my-location` MAGMA. Teks ditampilkan apa adanya,
/// tidak ditafsirkan ulang (Ketentuan Teknis 8.3).
enum HazardKind { volcano, groundMovement, earthquake, tsunami }

class HazardZone {
  const HazardZone({required this.title, this.detail, this.level, HazardKind? kind}) : _kind = kind;
  final String title;
  final String? detail;
  final String? level;
  final HazardKind? _kind;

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

  bool get hasZones => zones.isNotEmpty;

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
          for (final z in zones) {'title': z.title, 'detail': z.detail, 'level': z.level, 'kind': z.kind?.name}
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
            )
        ],
      );
}

typedef RiskEnvelope = Envelope<RiskData>;
