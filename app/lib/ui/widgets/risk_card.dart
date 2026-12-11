import 'package:flutter/material.dart';

import '../../models/risk.dart';
import '../theme.dart';
import 'source_stamp.dart';

/// Kartu utama: jawaban atas "ada bahaya geologi di titik ini?". Tampilan hanya membedakan
/// ada/tidaknya zona yang tercatat MAGMA; tingkat dan teks zona ditampilkan apa adanya.
class RiskCard extends StatelessWidget {
  const RiskCard({super.key, required this.envelope, required this.now});

  final RiskEnvelope envelope;
  final DateTime now;

  static const Color _onInk = Color(0xFFF2F0E6);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final d = envelope.data;
    final stale = envelope.meta.isStale(now);
    final iconColor = d.hasZones ? const Color(0xFFFF9C6B) : kYellow;

    return Container(
      decoration: BoxDecoration(
        color: kInk,
        borderRadius: BorderRadius.circular(24),
        border: stale ? Border.all(color: const Color(0xFFFF9C80), width: 2) : null,
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('BAHAYA GEOLOGI DI LOKASI INI', style: t.labelSmall?.copyWith(color: kYellow)),
          const SizedBox(height: 8),
          Text('${d.kabKota}, ${d.provinsi}', style: t.titleLarge?.copyWith(color: Colors.white)),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: Icon(d.hasZones ? Icons.warning_amber_rounded : Icons.shield_outlined, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.hasZones ? 'Titik ini berada di zona rawan yang tercatat' : 'Tidak ada zona rawan tercatat',
                        style: t.titleMedium?.copyWith(color: Colors.white),
                      ),
                      if (!d.hasZones) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Titik ini tidak berada di dalam zona rawan yang tercatat pada data MAGMA. '
                          'Ini bukan jaminan keamanan.',
                          style: t.bodyMedium?.copyWith(color: _onInk),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (d.hasZones) ...[
            const SizedBox(height: 14),
            for (final z in d.zones) _ZoneTile(zone: z),
          ],
          Divider(height: 28, color: Colors.white.withValues(alpha: 0.18)),
          SourceStamp(meta: envelope.meta, now: now, color: _onInk),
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
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(zone.title, style: t.titleSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800))),
              if (zone.level != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: kYellow, borderRadius: BorderRadius.circular(999)),
                  child: Text(zone.level!, style: t.labelMedium?.copyWith(color: kInk, fontWeight: FontWeight.w800)),
                ),
              ],
            ],
          ),
          if (zone.detail != null && zone.detail!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(zone.detail!, style: t.bodyMedium?.copyWith(color: RiskCard._onInk)),
          ],
        ],
      ),
    );
  }
}
