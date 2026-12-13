import 'package:flutter/material.dart';

import '../../data/external_repository.dart';
import '../../models/external.dart';
import '../theme.dart';
import 'external_block.dart';

/// Gempa dari laporan BMKG yang kolom Potensi-nya menyebut berpotensi tsunami, terbaru dulu, tanpa duplikat.
/// BMKG tidak membuka umpan peringatan dini tsunami untuk umum; ini hanya mengikuti laporan gempa mereka.
List<BmkgQuake> tsunamiQuakes(BmkgQuakes data) {
  final seen = <String>{};
  final result = <BmkgQuake>[];
  for (final q in [if (data.terbaru != null) data.terbaru!, ...data.signifikan, ...data.dirasakan]) {
    if (!q.hasTsunamiPotential) continue;
    final key = q.waktu?.trim().isNotEmpty == true ? q.waktu!.trim() : '${q.wilayah}|${q.magnitude}|${q.tanggal}|${q.jam}';
    if (seen.add(key)) result.add(q);
  }
  result.sort((a, b) => (DateTime.tryParse(b.waktu ?? '') ?? DateTime(0)).compareTo(DateTime.tryParse(a.waktu ?? '') ?? DateTime(0)));
  return result;
}

/// Jumlah gempa unik pada laporan BMKG, untuk menyebut seberapa banyak yang diperiksa.
int _checkedCount(BmkgQuakes data) {
  final seen = <String>{};
  for (final q in [if (data.terbaru != null) data.terbaru!, ...data.signifikan, ...data.dirasakan]) {
    seen.add(q.waktu?.trim().isNotEmpty == true ? q.waktu!.trim() : '${q.wilayah}|${q.magnitude}|${q.tanggal}|${q.jam}');
  }
  return seen.length;
}

class TsunamiSection extends StatelessWidget {
  const TsunamiSection({super.key, required this.repository, required this.now});

  final ExternalRepository repository;
  final DateTime now;

  @override
  Widget build(BuildContext context) => ExternalBlock<BmkgQuakes>(
        title: 'Tsunami menurut BMKG',
        load: repository.fetchQuakes,
        now: now,
        builder: (context, data) {
          final t = Theme.of(context).textTheme;
          final list = tsunamiQuakes(data);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: list.isEmpty ? kLine : kAlert)),
                clipBehavior: Clip.antiAlias,
                child: list.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Tidak ada gempa berpotensi tsunami', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Text('pada laporan gempa BMKG saat ini (${_checkedCount(data)} gempa diperiksa).', style: t.bodySmall?.copyWith(color: kMuted)),
                          ],
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                            child: Text('${list.length} gempa berpotensi tsunami',
                                style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: kAlert)),
                          ),
                          for (var i = 0; i < list.length; i++) ...[
                            const Divider(height: 1, color: kLine),
                            _row(context, list[i], open: i == 0),
                          ],
                        ],
                      ),
              ),
              const SizedBox(height: 8),
              Text(
                'Disusun dari kolom Potensi pada laporan gempa BMKG. Bukan peringatan dini tsunami resmi.',
                style: t.bodySmall?.copyWith(color: kMuted),
              ),
            ],
          );
        },
      );

  Widget _row(BuildContext context, BmkgQuake q, {required bool open}) {
    final t = Theme.of(context).textTheme;
    final when = '${q.tanggal ?? ''} ${q.jam ?? ''}'.trim();
    return ExpansionTile(
      key: ValueKey('tsunami-${q.waktu ?? when}'),
      initiallyExpanded: open,
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: Text('M ${(q.magnitude ?? '-').replaceAll('.', ',')} · ${q.wilayah ?? 'Lokasi tidak disebut'}',
          style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
      subtitle: Text([if (when.isNotEmpty) when, 'kedalaman ${q.kedalaman ?? '-'}'].join(' · '), style: t.bodySmall?.copyWith(color: kMuted)),
      children: [Text(q.potensi ?? '', style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600))],
    );
  }
}
