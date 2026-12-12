import 'package:flutter/material.dart';

import '../../state/latest_controller.dart';
import '../../state/risk_controller.dart';
import '../../util/time_format.dart';
import '../motion/motion.dart';
import '../theme.dart';
import 'expandable_text.dart';
import 'source_stamp.dart';
import 'ui_kit.dart';

/// Panduan tindakan. Satu-satunya isi adalah field `rekomendasi` pada laporan gempa bumi terbaru
/// dari MAGMA, ditampilkan utuh dan tidak diubah. Tim tidak menulis panduan sendiri. Rekomendasi
/// itu melekat pada kejadian yang disebut di atasnya, bukan pada lokasi pengguna.
class GuidanceCard extends StatelessWidget {
  const GuidanceCard({
    super.key,
    required this.isMock,
    this.latest,
    this.now,
    this.top = true,
    this.left = false,
  });

  final bool isMock;
  final LatestController? latest;
  final DateTime? now;
  final bool top;
  final bool left;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Cell(
      top: top,
      left: left,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Eyebrow('Panduan tindakan', color: kMuted, weight: FontWeight.w500),
          const SizedBox(height: 12),
          Semantics(header: true, child: Text('Rekomendasi resmi MAGMA', style: titleStyle(21))),
          const SizedBox(height: 14),
          _content(context, t),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, TextTheme t) {
    final l = latest;
    final muted = t.bodyMedium?.copyWith(color: kMuted);
    if (l == null) {
      return Text('Rekomendasi resmi belum tersedia.', style: muted);
    }
    if (l.status == LoadStatus.idle || l.status == LoadStatus.loading) {
      return const SkeletonLines(lines: 4, semanticsLabel: 'Memuat rekomendasi resmi');
    }
    final env = l.status == LoadStatus.ready ? l.events?.quake : null;
    final q = env?.data;
    final text = q?.rekomendasi?.trim() ?? '';
    if (env == null || q == null || text.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.status == LoadStatus.error
                ? 'Rekomendasi resmi belum bisa dimuat dan belum ada salinan di perangkat. Periksa koneksi, lalu muat ulang.'
                : 'MAGMA belum menyertakan rekomendasi pada laporan gempa bumi terbaru.',
            style: muted,
          ),
          const SizedBox(height: 14),
          OutlinedButton(onPressed: l.load, child: const Text('Muat ulang rekomendasi')),
        ],
      );
    }
    final clock = now ?? DateTime.now();
    final when = sourceLocalTime(q.waktuLokal, q.zonaWaktu);
    final event = [
      if (q.magnitude != null) 'M ${magnitudeId(q.magnitude!)}',
      ?q.lokasi,
    ].join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Berlaku untuk gempa bumi terbaru${event.isEmpty ? '' : ': $event'}${when.isEmpty ? '' : ', $when'}. '
          'Untuk kejadian ini, bukan untuk lokasi Anda.',
          style: t.bodySmall?.copyWith(color: kMuted),
        ),
        const SizedBox(height: 14),
        ExpandableText(text, style: t.bodyLarge?.copyWith(height: 1.55), maxLines: 5),
        const SizedBox(height: 16),
        SourceStamp(meta: env.meta, now: clock),
      ],
    );
  }
}
