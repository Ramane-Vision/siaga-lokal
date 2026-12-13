import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/repository.dart';
import '../../models/envelope.dart';
import '../../models/latest.dart';
import '../../models/volcano_status.dart';
import '../../util/time_format.dart';
import '../external/charts.dart';
import '../motion/flow.dart';
import '../motion/motion.dart';
import '../theme.dart';
import '../widgets/ui_kit.dart';
import '../widgets/source_stamp.dart';

/// Ringkasan jumlah gunung api per level dan daftar namanya. Angka dan teks status dari MAGMA
/// ditampilkan apa adanya; aplikasi tidak menilai atau mengurutkan ulang berdasarkan risiko.
class VolcanoStatusCard extends StatelessWidget {
  const VolcanoStatusCard({super.key, required this.envelope, required this.now, this.usingCache = false, this.reports, this.distances, this.placeName});

  /// Bila ada, nama gunung bisa diketuk untuk membuka laporan hariannya.
  final VolcanoReportSource? reports;

  /// Jarak dan arah dari lokasi pengguna ke tiap gunung (kunci: nama huruf kecil); null bila belum ada.
  final Map<String, VolcanoDistance>? distances;
  final String? placeName;

  final VolcanoStatusEnvelope envelope;
  final DateTime now;
  final bool usingCache;

  @override
  Widget build(BuildContext context) {
    // Level tertinggi di atas, sesuai urutan baca ancaman; hanya urutan tampilan.
    final levels = [...envelope.data.levels]..sort((a, b) => b.level.compareTo(a.level));
    final totalVolcanoes = levels.fold<int>(0, (a, l) => a + l.jumlah);
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (usingCache)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              'Tidak ada koneksi. Menampilkan status yang tersimpan di perangkat.',
              style: t.bodySmall?.copyWith(color: kAlert, fontWeight: FontWeight.w600),
            ),
          ),
        LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth >= 560 ? levels.length.clamp(1, 4) : 2;
          const gap = 12.0;
          final w = math.max(0.0, (c.maxWidth - gap * (cols - 1)) / cols);
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [for (final l in levels) SizedBox(width: w, child: _Tile(level: l, share: totalVolcanoes == 0 ? 0 : l.jumlah / totalVolcanoes))],
          );
        }),
        const SizedBox(height: 18),
        LevelRibbon(
          title: 'Jumlah gunung api per level',
          parts: [for (final l in levels.reversed) ('Level ${l.level}', l.jumlah)],
        ),
        Theme(
          data: Theme.of(context).copyWith(dividerColor: kLine),
          child: Column(
            children: [
              for (final l in levels)
                if (l.gunung.isNotEmpty)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(bottom: 8),
                    initiallyExpanded: l.level >= 3,
                    title: Text('${l.status}, ${l.jumlah} gunung api', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    children: [for (final g in l.gunung) _Row(entry: g, level: l.level, distance: distances?[g.name.toLowerCase()], onTap: reports == null ? null : () => _showReport(context, reports!, g.name, now))],
                  ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (distances != null && distances!.isNotEmpty) ...[
          Text(
            'Jarak garis lurus ke puncak dari ${placeName ?? 'lokasi Anda'}, dihitung aplikasi dari koordinat MAGMA. Bukan jalur atau perintah evakuasi.',
            style: t.bodySmall?.copyWith(color: kMuted),
          ),
          const SizedBox(height: 10),
        ],
        SourceStamp(meta: envelope.meta, now: now),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.level, required this.share});
  final VolcanoLevel level;

  /// Bagian level ini dari seluruh gunung api yang dilaporkan, untuk tinggi isian cair.
  final double share;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    // Aksen hanya mengikuti nomor level resmi; level tanpa gunung api tidak disorot.
    final urgent = level.level >= 3 && level.jumlah > 0;
    final accent = kLevelColors[(level.level - 1).clamp(0, 3)];
    return Pressable(child: Semantics(
      container: true,
      label: '${level.status}: ${level.jumlah} gunung api',
      child: ExcludeSemantics(
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: kLine)),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              if (level.jumlah > 0) Positioned.fill(child: LiquidFill(fraction: (share * 0.9 + 0.12).clamp(0.0, 0.95), color: accent)),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CountUp(value: level.jumlah, style: headlineStyle(40, color: urgent ? kAlert : kInk)),
                    const SizedBox(height: 6),
                    Text(level.status, style: t.bodySmall?.copyWith(color: kInk, fontWeight: FontWeight.w600)),
                    Text('gunung api', style: t.bodySmall?.copyWith(color: kMuted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ));
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry, required this.level, this.distance, this.onTap});
  final VoidCallback? onTap;
  final VolcanoDistance? distance;
  final VolcanoEntry entry;
  final int level;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final urgent = level >= 3;
    return Pressable(scale: 0.98, child: InkWell(
      onTap: onTap,
      child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: urgent ? const Color(0xFFFFEDE8) : kSoft, borderRadius: BorderRadius.circular(10)),
            child: Icon(LucideIcons.mountain, size: 18, color: urgent ? kAlert : kMuted),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.name, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                if (distance != null)
                  Text(
                    '${decimalId(distance!.km)} km${distance!.arah.isEmpty ? '' : ' ke arah ${distance!.arah}'}',
                    style: t.bodySmall?.copyWith(color: kTeal, fontWeight: FontWeight.w700),
                  ),
                if (entry.date != null) Text(dateIdFromIso(entry.date), style: t.bodySmall?.copyWith(color: kMuted)),
              ],
            ),
          ),
          if (onTap != null) const Icon(LucideIcons.chevronRight, color: kMuted),
        ],
      ),
      ),
    ));
  }
}

void _showReport(BuildContext context, VolcanoReportSource source, String name, DateTime now) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ReportSheet(source: source, name: name, now: now),
  );
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.source, required this.name, required this.now});
  final VolcanoReportSource source;
  final String name;
  final DateTime now;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  late Future<Envelope<ActivityReport>> _future = widget.source.fetchVolcanoReport(widget.name);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget section(String label, String? text) => (text ?? '').isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Eyebrow(label, color: kTeal), const SizedBox(height: 6), Text(text!, style: t.bodyMedium)],
            ),
          );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: FutureBuilder<Envelope<ActivityReport>>(
        future: _future,
        builder: (context, snap) {
          final env = snap.connectionState == ConnectionState.done ? snap.data : null;
          final r = env?.data;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.name, style: headlineStyle(28)),
              const SizedBox(height: 4),
              Text(
                r?.tanggal == null ? 'Laporan aktivitas harian' : 'Laporan aktivitas harian, ${dateIdFromIso(r!.tanggal)}',
                style: t.bodyMedium?.copyWith(color: kMuted),
              ),
              if (snap.connectionState != ConnectionState.done)
                const Padding(padding: EdgeInsets.only(top: 18), child: SkeletonLines(lines: 4, semanticsLabel: 'Memuat laporan'))
              else if (r == null) ...[
                const SizedBox(height: 18),
                Text('Laporan belum bisa dimuat. Periksa koneksi.', style: t.bodyMedium?.copyWith(color: kMuted)),
                TextButton(
                  onPressed: () => setState(() {
                    _future = widget.source.fetchVolcanoReport(widget.name);
                  }),
                  child: const Text('Coba lagi'),
                ),
              ] else ...[
                section('Visual', r.visual),
                section('Cuaca di sekitar kawah', r.klimatologi),
                section('Kegempaan', r.gempa.join('\n')),
                section('Rekomendasi resmi', r.rekomendasi),
                if (r.tautan != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: SelectableText('Laporan lengkap: ${r.tautan}', style: t.bodySmall?.copyWith(color: kBlue, fontWeight: FontWeight.w600)),
                  ),
                const SizedBox(height: 16),
                SourceStamp(meta: env!.meta, now: widget.now),
              ],
            ],
          );
        },
      ),
    );
  }
}
