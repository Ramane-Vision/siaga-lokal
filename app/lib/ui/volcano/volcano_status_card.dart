import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/volcano_status.dart';
import '../../util/time_format.dart';
import '../external/charts.dart';
import '../motion/motion.dart';
import '../theme.dart';
import '../widgets/source_stamp.dart';

/// Ringkasan jumlah gunung api per level dan daftar namanya. Angka dan teks status dari MAGMA
/// ditampilkan apa adanya; aplikasi tidak menilai atau mengurutkan ulang berdasarkan risiko.
class VolcanoStatusCard extends StatelessWidget {
  const VolcanoStatusCard({super.key, required this.envelope, required this.now, this.usingCache = false});

  final VolcanoStatusEnvelope envelope;
  final DateTime now;
  final bool usingCache;

  @override
  Widget build(BuildContext context) {
    // Level tertinggi di atas, sesuai urutan baca ancaman; hanya urutan tampilan.
    final levels = [...envelope.data.levels]..sort((a, b) => b.level.compareTo(a.level));
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (usingCache)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              'Tidak ada koneksi. Menampilkan status yang tersimpan di perangkat.',
              style: t.bodySmall?.copyWith(color: kAlert, fontWeight: FontWeight.w600),
            ),
          ),
        LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth >= 560 ? levels.length.clamp(1, 4) : 2;
          const gap = 12.0;
          final w = math.max(0.0, (c.maxWidth - gap * (cols - 1)) / cols);
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [for (final l in levels) SizedBox(width: w, child: _Tile(level: l))],
          );
        }),
        const SizedBox(height: 18),
        LevelRibbon(
          title: 'Jumlah gunung api per level',
          parts: [for (final l in levels.reversed) ('Level ${l.level}', l.jumlah)],
        ),
        Theme(
          data: Theme.of(context).copyWith(dividerColor: kLine),
          child: Column(
            children: [
              for (final l in levels)
                if (l.gunung.isNotEmpty)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(bottom: 8),
                    initiallyExpanded: l.level >= 3,
                    title: Text('${l.status}, ${l.jumlah} gunung api', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    children: [for (final g in l.gunung) _Row(entry: g)],
                  ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SourceStamp(meta: envelope.meta, now: now),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.level});
  final VolcanoLevel level;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: '${level.status}: ${level.jumlah} gunung api',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(border: Border.all(color: kLine), borderRadius: BorderRadius.circular(8)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CountUp(value: level.jumlah, style: headlineStyle(40)),
              const SizedBox(height: 6),
              Text(level.status, style: t.bodySmall?.copyWith(color: kInk, fontWeight: FontWeight.w600)),
              Text('gunung api', style: t.bodySmall?.copyWith(color: kMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry});
  final VolcanoEntry entry;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(entry.name, style: t.bodyMedium)),
          if (entry.date != null) Text(dateIdFromIso(entry.date), style: t.bodySmall?.copyWith(color: kMuted)),
        ],
      ),
    );
  }
}
