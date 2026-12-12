import 'envelope.dart';

/// Status aktivitas gunung api per level dari `/api/volcano/status`. Teks status dan jumlah
/// ditampilkan apa adanya dari MAGMA, tanpa penafsiran (Ketentuan Teknis 8.3).
class VolcanoEntry {
  const VolcanoEntry({required this.name, this.date});
  final String name;
  final String? date; // "yyyy-MM-dd" dari sumber

  Map<String, dynamic> toJson() => {'name': name, 'date': date};
}

class VolcanoLevel {
  const VolcanoLevel({required this.level, required this.status, required this.jumlah, required this.gunung});
  final int level;
  final String status;
  final int jumlah;
  final List<VolcanoEntry> gunung;

  Map<String, dynamic> toJson() => {
        'level': level,
        'status': status,
        'jumlah': jumlah,
        'daftar_gunungapi': [for (final g in gunung) g.toJson()],
      };
}

class VolcanoStatusData {
  const VolcanoStatusData(this.levels);
  final List<VolcanoLevel> levels;

  bool get isEmpty => levels.isEmpty;

  /// Menerima isi `data` dari backend: `{url, latest:[{level,status,jumlah,daftar_gunungapi:[{name,date}]}]}`.
  factory VolcanoStatusData.fromJson(Map<String, dynamic> j) {
    final out = <VolcanoLevel>[];
    for (final raw in (j['latest'] as List? ?? const [])) {
      if (raw is! Map) continue;
      final level = raw['level'];
      if (level is! num) continue;
      final list = <VolcanoEntry>[
        for (final g in (raw['daftar_gunungapi'] as List? ?? const []))
          if (g is Map && g['name'] is String) VolcanoEntry(name: g['name'] as String, date: g['date'] as String?),
      ];
      out.add(VolcanoLevel(
        level: level.toInt(),
        status: raw['status'] as String? ?? 'Level ${level.toInt()}',
        jumlah: (raw['jumlah'] as num?)?.toInt() ?? list.length,
        gunung: list,
      ));
    }
    return VolcanoStatusData(out);
  }

  Map<String, dynamic> toJson() => {
        'latest': [for (final l in levels) l.toJson()],
      };
}

typedef VolcanoStatusEnvelope = Envelope<VolcanoStatusData>;
