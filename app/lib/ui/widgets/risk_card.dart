import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../models/risk.dart';
import '../motion/motion.dart';
import '../theme.dart';
import 'expandable_text.dart';
import 'source_stamp.dart';
import 'section_title.dart';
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
  const RiskCard({super.key, required this.envelope, required this.now, this.title, this.region, this.tiles});

  final RiskEnvelope envelope;
  final DateTime now;
  final String? title;
  final String? region;
  final Widget? tiles;

  @override
  Widget build(BuildContext context) {
    final d = envelope.data;
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(color: kMuted);
    final kinds = {for (final z in d.recordedZones) hazardLabel(z.kind).toLowerCase()};
    final zones = [...d.recordedZones, ...d.overlays];
    final accent = d.hasZones ? kAlert : kTeal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FadeSlideIn(
          child: Cell(
          top: false, // kartu ini terangkat ke atas pita header; garis tepi atas akan tampak di atas gambar
          padding: EdgeInsets.zero,
          child: Stack(
            children: [
              Positioned(left: 0, top: 0, bottom: 0, width: 4, child: ColoredBox(color: accent)),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Eyebrow('Zona di lokasi Anda', color: accent),
                      const SizedBox(height: 10),
                      if (title != null) ...[Text(title!, style: titleStyle(16, color: kMuted)), const SizedBox(height: 4)],
                      Semantics(
                        header: true,
                        child: Text(
                          d.hasZones ? 'Titik ini berada di zona rawan yang tercatat' : 'Tidak ada zona rawan tercatat',
                          style: headlineStyle(28).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        d.hasZones
                            ? 'Tercatat di titik ini: ${kinds.join(', ')}.'
                            : 'MAGMA tidak mencatat zona di titik ini. Ini bukan jaminan keamanan.',
                        style: muted,
                      ),
                      if (region != null) ...[const SizedBox(height: 4), Text(region!, style: muted)],
                    ],
                  ),
                ),
              ),
            ],
          ),
        )),
        if (tiles != null) FadeSlideIn(index: 2, child: Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 6), child: tiles)),
        if (zones.isNotEmpty)
          FadeSlideIn(index: 4, child: Cell(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, z) in zones.indexed) ...[
                  if (i > 0) const Divider(height: 1, color: kLine),
                  _ZoneRow(zone: z),
                ],
              ],
            ),
          )),
        Cell(padding: const EdgeInsets.all(16), child: SourceStamp(meta: envelope.meta, now: now)),
      ],
    );
  }
}

/// Satu zona: judul, tingkat, lalu teks resmi (dilipat hanya bila panjang).
class _ZoneRow extends StatelessWidget {
  const _ZoneRow({required this.zone});
  final HazardZone zone;

  @override
  Widget build(BuildContext context) {
    final z = zone;
    final detail = z.detail ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (z.modelOverlay) ...[
            const Eyebrow('Pemodelan, bukan tingkat KRB', color: kMuted, weight: FontWeight.w500),
            const SizedBox(height: 6),
          ],
          Text(z.title, style: titleStyle(16, weight: FontWeight.w700)),
          if (z.level != null && !z.modelOverlay) ...[const SizedBox(height: 8), LevelTag(z.level!)],
          if (detail.isNotEmpty) ...[
            const SizedBox(height: 8),
            SoftPanel(
              label: 'Penjelasan resmi MAGMA',
              icon: LucideIcons.bookOpen,
              color: z.level == null ? kTeal : kAlert,
              child: ExpandableText(detail, maxLines: 4, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: kInk.withAlpha(0xDD))),
            ),
          ],
        ],
      ),
    );
  }
}
