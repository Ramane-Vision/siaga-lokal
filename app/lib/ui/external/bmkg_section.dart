import 'package:flutter/material.dart';

import '../../data/external_repository.dart';
import '../../models/external.dart';
import '../theme.dart';
import 'charts.dart';
import 'external_block.dart';

/// Jumlah gempa dirasakan yang langsung tampil; sisanya lewat tombol supaya halaman tidak memanjang.
const int kGempaAwal = 5;

class BmkgSection extends StatelessWidget {
  const BmkgSection({super.key, required this.repository, required this.now});

  final ExternalRepository repository;
  final DateTime now;

  @override
  Widget build(BuildContext context) => ExternalBlock<BmkgQuakes>(
        title: 'Gempa bumi menurut BMKG',
        load: repository.fetchQuakes,
        now: now,
        builder: (context, data) {
          final latest = data.terbaru;
          // Gempa terbaru sering muncul lagi di daftar dirasakan: cukup sekali, keterangannya digabung.
          bool same(BmkgQuake q) => latest?.waktu != null && q.waktu == latest!.waktu;
          final felt = [for (final q in data.dirasakan) if (!same(q)) q];
          final latestFelt = latest?.dirasakan ?? data.dirasakan.where(same).firstOrNull?.dirasakan;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (latest != null) ...[_LatestQuake(quake: latest, felt: latestFelt), const SizedBox(height: 20)],
              if (data.dirasakan.isNotEmpty)
                BubbleStrip(
                  title: 'Magnitudo gempa dirasakan (lama ke baru)',
                  minValue: 7,
                  items: [
                    for (final q in data.dirasakan.reversed)
                      ((q.tanggal ?? '-').split(' ').take(2).join(' '), num.tryParse(q.magnitude ?? '')),
                  ],
                ),
              if (felt.isNotEmpty) _FeltList(quakes: felt),
            ],
          );
        },
      );
}

String _when(BmkgQuake q) => '${q.tanggal ?? ''} ${q.jam ?? ''}'.trim();
String _mag(BmkgQuake q) => (q.magnitude ?? '-').replaceAll('.', ',');

ShapeBorder get _cardShape => RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: kLine));

class _LatestQuake extends StatelessWidget {
  const _LatestQuake({required this.quake, this.felt});

  final BmkgQuake quake;
  final String? felt;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final muted = t.bodySmall?.copyWith(color: kMuted);
    return Material(
      color: Colors.white,
      shape: _cardShape,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Magnitudo', style: muted),
                Text(_mag(quake), style: headlineStyle(40, color: kTeal)),
              ],
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Gempa terbaru', style: muted),
                  if (quake.wilayah != null) Text(quake.wilayah!, style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text([if (_when(quake).isNotEmpty) _when(quake), 'kedalaman ${quake.kedalaman ?? '-'}'].join(' · '), style: muted),
                  if (quake.potensi != null) ...[const SizedBox(height: 8), Text(quake.potensi!, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600))],
                  if (felt != null && felt!.isNotEmpty) ...[const SizedBox(height: 4), Text('Dirasakan: $felt', style: t.bodySmall)],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeltList extends StatefulWidget {
  const _FeltList({required this.quakes});

  final List<BmkgQuake> quakes;

  @override
  State<_FeltList> createState() => _FeltListState();
}

class _FeltListState extends State<_FeltList> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final rest = widget.quakes.length - kGempaAwal;
    final shown = _all ? widget.quakes : widget.quakes.take(kGempaAwal).toList();
    return Material(
      color: Colors.white,
      shape: _cardShape,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Text('Gempa yang dirasakan', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          ),
          for (final q in shown) ...[const Divider(height: 1, color: kLine), _row(context, q)],
          if (rest > 0) ...[
            const Divider(height: 1, color: kLine),
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48), shape: const RoundedRectangleBorder()),
              onPressed: () => setState(() => _all = !_all),
              child: Text(_all ? 'Tampilkan lebih sedikit' : 'Tampilkan $rest gempa lain'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(BuildContext context, BmkgQuake q) {
    final t = Theme.of(context).textTheme;
    final detail = [
      if (q.potensi != null) q.potensi!,
      if (q.dirasakan != null && q.dirasakan!.isNotEmpty) 'Dirasakan: ${q.dirasakan}',
    ];
    final sub = [if (_when(q).isNotEmpty) _when(q), 'kedalaman ${q.kedalaman ?? '-'}'].join(' · ');
    return ExpansionTile(
      key: ValueKey('gempa-${q.waktu ?? sub}'),
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      childrenPadding: const EdgeInsets.fromLTRB(76, 0, 16, 14),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      leading: Semantics(
        label: 'Magnitudo ${_mag(q)}',
        excludeSemantics: true,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: kTeal.withAlpha(0x14), borderRadius: BorderRadius.circular(12)),
          child: Text(_mag(q), textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kTeal)),
        ),
      ),
      title: Text(q.wilayah ?? 'Lokasi tidak disebut', style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
      subtitle: Text(sub, style: t.bodySmall?.copyWith(color: kMuted)),
      children: [for (final d in detail.isEmpty ? const ['BMKG tidak memberi rincian tambahan.'] : detail) Text(d, style: t.bodySmall)],
    );
  }
}
