import 'package:flutter/material.dart';

import '../../models/risk.dart';
import '../motion/motion.dart';
import '../theme.dart';
import 'source_stamp.dart';
import 'expandable_text.dart';
import 'ui_kit.dart';

String hazardLabel(HazardKind? k) => switch (k) {
      HazardKind.volcano => 'Gunung api',
      HazardKind.groundMovement => 'Gerakan tanah',
      HazardKind.earthquake => 'Gempa bumi',
      HazardKind.tsunami => 'Tsunami',
      null => 'Zona',
    };

/// Jawaban atas "ada bahaya geologi di titik ini?". Tampilan hanya membedakan ada/tidaknya
/// zona yang tercatat MAGMA; tingkat dan teks zona ditampilkan apa adanya (Ketentuan Teknis 8.3).
class RiskCard extends StatelessWidget {
  const RiskCard({super.key, required this.envelope, required this.now});

  final RiskEnvelope envelope;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final d = envelope.data;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= kWide;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Cell(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Eyebrow('Zona di titik Anda', color: kMuted, weight: FontWeight.w500),
              const SizedBox(height: 12),
              Semantics(
                header: true,
                child: Text(
                  d.hasZones ? 'Titik ini berada di zona rawan yang tercatat' : 'Tidak ada zona rawan tercatat',
                  style: headlineStyle(wide ? 38 : 28),
                ),
              ),
              if (!d.hasZones) ...[
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Text(
                    'MAGMA tidak mencatat zona di titik ini. '
                    'Ini bukan jaminan keamanan.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: kMuted, height: 1.6),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (d.hasZones) _ZoneGrid(zones: d.recordedZones),
        if (d.overlays.isNotEmpty) _ZoneGrid(zones: d.overlays),
        Cell(child: SourceStamp(meta: envelope.meta, now: now)),
      ],
    );
  }
}

class _ZoneGrid extends StatelessWidget {
  const _ZoneGrid({required this.zones});
  final List<HazardZone> zones;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final cols = w >= kWide ? 3 : (w >= 600 ? 2 : 1);
    final rows = <List<HazardZone>>[
      for (var i = 0; i < zones.length; i += cols) zones.sublist(i, (i + cols).clamp(0, zones.length)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in rows)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < cols; i++)
                  Expanded(
                    child: i < row.length
                        ? _ZoneCell(zone: row[i], left: i > 0)
                        : Cell(left: i > 0, child: const SizedBox.shrink()),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ZoneCell extends StatelessWidget {
  const _ZoneCell({required this.zone, required this.left});
  final HazardZone zone;
  final bool left;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return FadeSlideIn(
      child: Cell(
      left: left,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(zone.modelOverlay ? 'Pemodelan, bukan tingkat KRB' : hazardLabel(zone.kind), color: kMuted, weight: FontWeight.w500),
          const SizedBox(height: 12),
          Text(zone.title, style: titleStyle(21)),
          if (zone.detail != null && zone.detail!.isNotEmpty) ...[
            const SizedBox(height: 10),
            ExpandableText(zone.detail!, style: t.bodyMedium?.copyWith(color: kMuted)),
          ],
          if (zone.level != null && !zone.modelOverlay) ...[
            const SizedBox(height: 16),
            LevelTag(zone.level!),
          ],
        ],
      ),
    ));
  }
}
