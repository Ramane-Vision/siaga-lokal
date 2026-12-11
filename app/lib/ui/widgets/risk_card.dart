import 'package:flutter/material.dart';

import '../../models/risk.dart';
import 'source_stamp.dart';

class RiskCard extends StatelessWidget {
  const RiskCard({super.key, required this.envelope, required this.now});

  final RiskEnvelope envelope;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final d = envelope.data;
    final stale = envelope.meta.isStale(now);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: stale ? cs.error : cs.outlineVariant, width: stale ? 2 : 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Bahaya geologi di lokasi ini', style: t.titleMedium),
            const SizedBox(height: 2),
            Text('${d.kabKota}, ${d.provinsi}', style: t.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
            const SizedBox(height: 12),
            if (!d.hasZones)
              Text(
                'Titik ini tidak berada di dalam zona rawan yang tercatat pada data MAGMA. '
                'Ini bukan jaminan keamanan.',
                style: t.bodyMedium,
              )
            else
              for (final z in d.zones) _ZoneTile(zone: z),
            const Divider(height: 24),
            SourceStamp(meta: envelope.meta, now: now),
          ],
        ),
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
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(zone.title, style: t.titleSmall)),
              if (zone.level != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: cs.secondaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(zone.level!, style: t.labelSmall?.copyWith(color: cs.onSecondaryContainer)),
                ),
            ],
          ),
          if (zone.detail != null && zone.detail!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(zone.detail!, style: t.bodyMedium),
          ],
        ],
      ),
    );
  }
}
