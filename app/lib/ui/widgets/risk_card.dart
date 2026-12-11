import 'package:flutter/material.dart';

import '../../models/risk.dart';
import '../theme.dart';
import 'source_stamp.dart';

/// Jawaban atas "ada bahaya geologi di titik ini?". Teks zona ditampilkan apa adanya dari MAGMA;
/// tampilan hanya membedakan ada/tidaknya zona yang tercatat, tidak menilai tingkat bahaya.
class RiskCard extends StatelessWidget {
  const RiskCard({super.key, required this.envelope, required this.now});

  final RiskEnvelope envelope;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final d = envelope.data;
    final stale = envelope.meta.isStale(now);

    return Container(
      decoration: stale ? const BoxDecoration(border: Border(left: BorderSide(color: kAlert, width: 3))) : null,
      padding: EdgeInsets.only(left: stale ? 14 : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            d.hasZones ? 'Titik ini berada di zona rawan yang tercatat' : 'Tidak ada zona rawan tercatat',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600, letterSpacing: -0.8, height: 1.15, color: kInk),
          ),
          if (!d.hasZones) ...[
            const SizedBox(height: 12),
            Text(
              'Titik ini tidak berada di dalam zona rawan yang tercatat pada data MAGMA. '
              'Ini bukan jaminan keamanan.',
              style: t.bodyLarge?.copyWith(color: kMuted, height: 1.55),
            ),
          ],
          if (d.hasZones) ...[
            const SizedBox(height: 20),
            for (final z in d.zones) _ZoneTile(zone: z),
          ],
          const SizedBox(height: 20),
          SourceStamp(meta: envelope.meta, now: now),
        ],
      ),
    );
  }
}

class _ZoneTile extends StatelessWidget {
  const _ZoneTile({required this.zone});
  final HazardZone zone;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: kLine))),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(zone.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w500, letterSpacing: -0.4, height: 1.25, color: kInk)),
          if (zone.level != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: kYellow, borderRadius: BorderRadius.circular(999)),
              child: Text(zone.level!.toUpperCase(), style: eyebrowStyle(color: kInk).copyWith(letterSpacing: 1.2, fontWeight: FontWeight.w700)),
            ),
          ],
          if (zone.detail != null && zone.detail!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(zone.detail!, style: t.bodyMedium?.copyWith(color: kMuted)),
          ],
        ],
      ),
    );
  }
}
