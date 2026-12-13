import 'package:flutter/material.dart';

import '../../data/external_repository.dart';
import '../../models/external.dart';
import '../theme.dart';
import 'charts.dart';
import 'external_block.dart';

class BmkgSection extends StatelessWidget {
  const BmkgSection({super.key, required this.repository, required this.now});

  final ExternalRepository repository;
  final DateTime now;

  @override
  Widget build(BuildContext context) => ExternalBlock<BmkgQuakes>(
        title: 'Gempa bumi menurut BMKG',
        load: repository.fetchQuakes,
        now: now,
        builder: (context, data) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (data.dirasakan.isNotEmpty)
              BubbleStrip(
                title: 'Magnitudo gempa dirasakan (lama ke baru)',
                minValue: 7,
                items: [
                  for (final q in data.dirasakan.reversed)
                    ((q.tanggal ?? '-').split(' ').take(2).join(' '), num.tryParse(q.magnitude ?? '')),
                ],
              ),
            if (data.terbaru != null) _quake(context, 'Terbaru', data.terbaru!),
            for (final q in data.dirasakan) _quake(context, 'Dirasakan', q),
          ],
        ),
      );

  /// Judul satu baris selalu terlihat; rincian dilipat dan tampil utuh saat dibuka.
  Widget _quake(BuildContext context, String kind, BmkgQuake q) {
    final t = Theme.of(context).textTheme;
    final detail = [
      if (q.wilayah != null) Text(q.wilayah!, style: t.bodyMedium),
      if (q.potensi != null) Text(q.potensi!, style: t.bodySmall),
      if (q.dirasakan != null) Text('Dirasakan: ${q.dirasakan}', style: t.bodySmall),
    ];
    final when = '${q.tanggal ?? ''} ${q.jam ?? ''}'.trim();
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: kLine),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 10),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        initiallyExpanded: kind == 'Terbaru',
        title: Text('$kind · M ${q.magnitude ?? '-'} · kedalaman ${q.kedalaman ?? '-'}',
            style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
        subtitle: when.isEmpty ? null : Text(when, style: t.bodySmall?.copyWith(color: kMuted)),
        children: [for (final d in detail) Padding(padding: const EdgeInsets.only(bottom: 4), child: d)],
      ),
    );
  }
}
