import 'package:flutter/material.dart';

import '../../data/external_repository.dart';
import '../../models/external.dart';
import '../theme.dart';
import 'bar_chart.dart';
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
              MiniBarChart(
                title: 'Magnitudo gempa dirasakan (lama ke baru)',
                minMax: 7,
                bars: [
                  for (final q in data.dirasakan.reversed)
                    ((q.tanggal ?? '-').split(' ').take(2).join(' '), num.tryParse(q.magnitude ?? '')),
                ],
              ),
            if (data.terbaru != null) _quake(context, 'Terbaru', data.terbaru!),
            for (final q in data.dirasakan) _quake(context, 'Dirasakan', q),
          ],
        ),
      );

  Widget _quake(BuildContext context, String kind, BmkgQuake q) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$kind · M ${q.magnitude ?? '-'} · kedalaman ${q.kedalaman ?? '-'}',
              style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
          if (q.wilayah != null) Text(q.wilayah!, style: t.bodyMedium),
          Text('${q.tanggal ?? ''} ${q.jam ?? ''}'.trim(), style: t.bodySmall?.copyWith(color: kMuted)),
          if (q.potensi != null) Text(q.potensi!, style: t.bodySmall),
          if (q.dirasakan != null) Text('Dirasakan: ${q.dirasakan}', style: t.bodySmall),
        ],
      ),
    );
  }
}
