import 'package:flutter/material.dart';

import '../../models/envelope.dart';
import '../../models/latest.dart';
import '../../util/time_format.dart';
import '../motion/motion.dart';
import '../theme.dart';
import 'expandable_text.dart';
import 'source_stamp.dart';
import 'ui_kit.dart';

/// Tiga kejadian terbaru dari MAGMA. Teks resmi tampil apa adanya; kami hanya menyusun tata letaknya.
/// Setiap blok memakai stempel sumber dan umur data sendiri (Ketentuan Teknis 8.1, 8.4).
class LatestCard extends StatelessWidget {
  const LatestCard({super.key, required this.events, required this.now, this.usingCache = false});

  final LatestEvents events;
  final DateTime now;
  final bool usingCache;

  @override
  Widget build(BuildContext context) {
    final blocks = <Widget>[
      if (events.eruption != null) _EruptionBlock(env: events.eruption!, now: now),
      if (events.vona != null) _VonaBlock(env: events.vona!, now: now),
      if (events.quake != null) _QuakeBlock(env: events.quake!, now: now),
      if (events.ground != null) _GroundBlock(env: events.ground!, now: now),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (usingCache)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: Text(
              'Tidak ada koneksi. Menampilkan kejadian yang tersimpan di perangkat.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: kAlert, fontWeight: FontWeight.w600),
            ),
          ),
        for (var i = 0; i < blocks.length; i++) Cell(child: FadeSlideIn(index: i, child: blocks[i])),
      ],
    );
  }
}

class _Kind extends StatelessWidget {
  const _Kind(this.text, {this.color = kTeal});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w700)),
      );
}

class _Link extends StatelessWidget {
  const _Link(this.url);
  final String? url;
  @override
  Widget build(BuildContext context) {
    if (url == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SelectableText(
        'Laporan lengkap: $url',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: kBlue, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _EruptionBlock extends StatelessWidget {
  const _EruptionBlock({required this.env, required this.now});
  final Envelope<EruptionNotice> env;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final e = env.data;
    final t = Theme.of(context).textTheme;
    final when = sourceLocalTime(e.waktuLokal, e.zonaWaktu);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Kind('Letusan terbaru', color: kAlert),
        Text(e.gunung ?? 'Gunung api', style: headlineStyle(26)),
        const SizedBox(height: 6),
        if (e.level != null) Text(e.level!, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        if (when.isNotEmpty) Text(when, style: t.bodySmall?.copyWith(color: kMuted)),
        if ((e.visual ?? '').isNotEmpty) ...[const SizedBox(height: 10), ExpandableText(e.visual!, style: t.bodyMedium)],
        if ((e.instrumental ?? '').isNotEmpty) ...[const SizedBox(height: 6), ExpandableText(e.instrumental!, style: t.bodyMedium?.copyWith(color: kMuted))],
        if ((e.rekomendasi ?? '').isNotEmpty)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              expandedAlignment: Alignment.centerLeft,
              title: Text('Rekomendasi resmi', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              children: [Text(e.rekomendasi!, style: t.bodyMedium)],
            ),
          ),
        _Link(e.tautan),
        const SizedBox(height: 14),
        SourceStamp(meta: env.meta, now: now),
      ],
    );
  }
}

class _VonaBlock extends StatelessWidget {
  const _VonaBlock({required this.env, required this.now});
  final Envelope<VonaNotice> env;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final v = env.data;
    final t = Theme.of(context).textTheme;
    final issued = v.diterbitkanUtc == null ? null : DateTime.tryParse(v.diterbitkanUtc!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Kind('Notifikasi VONA terbaru', color: kAlert),
        Text(v.gunung ?? 'Gunung api', style: headlineStyle(26)),
        const SizedBox(height: 10),
        if (v.kodeWarna != null)
          Text(
            'Kode warna ${v.kodeWarna}${v.kodeSebelumnya != null ? ', sebelumnya ${v.kodeSebelumnya}' : ''}',
            style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        if (issued != null) Text('Diterbitkan ${absoluteTime(issued)} (waktu perangkat)', style: t.bodySmall?.copyWith(color: kMuted)),
        if (v.deskripsi != null || v.ringkasan != null) ...[
          const SizedBox(height: 10),
          Text(v.deskripsi ?? v.ringkasan!, style: t.bodyMedium),
        ],
        _Link(v.tautan),
        const SizedBox(height: 14),
        SourceStamp(meta: env.meta, now: now),
      ],
    );
  }
}

class _QuakeBlock extends StatelessWidget {
  const _QuakeBlock({required this.env, required this.now});
  final Envelope<QuakeEvent> env;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final q = env.data;
    final t = Theme.of(context).textTheme;
    final head = [
      if (q.magnitude != null) 'M ${magnitudeId(q.magnitude!)}',
      ?q.lokasi,
    ].join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Kind('Gempa bumi terbaru'),
        Text(head.isEmpty ? 'Gempa bumi' : head, style: headlineStyle(26)),
        const SizedBox(height: 10),
        Text(
          [
            if (q.kedalamanKm != null) 'Kedalaman ${decimalId(q.kedalamanKm!)} km',
            if (q.berpotensiTsunami != null) 'Berpotensi tsunami: ${q.berpotensiTsunami! ? 'ya' : 'tidak'}',
          ].join('. '),
          style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(sourceLocalTime(q.waktuLokal, q.zonaWaktu), style: t.bodySmall?.copyWith(color: kMuted)),
        if (q.judul != null) ...[
          const SizedBox(height: 10),
          Text(q.judul!, style: t.bodyMedium),
        ],
        if (q.rekomendasi != null && q.rekomendasi!.isNotEmpty)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              expandedAlignment: Alignment.centerLeft,
              title: Text('Rekomendasi resmi', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              children: [Text(q.rekomendasi!, style: t.bodyMedium)],
            ),
          ),
        _Link(q.tautan),
        const SizedBox(height: 14),
        SourceStamp(meta: env.meta, now: now),
      ],
    );
  }
}

class _GroundBlock extends StatelessWidget {
  const _GroundBlock({required this.env, required this.now});
  final Envelope<LandslideReport> env;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final g = env.data;
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Kind('Laporan gerakan tanah terbaru'),
        Text(g.judul ?? 'Laporan gerakan tanah', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.25)),
        const SizedBox(height: 8),
        Text(
          [sourceLocalTime(g.waktuLokal, g.zonaWaktu), if (g.pelapor != null) 'Pelapor: ${g.pelapor}'].where((s) => s.isNotEmpty).join('. '),
          style: t.bodySmall?.copyWith(color: kMuted),
        ),
        if (g.kutipan != null && g.kutipan!.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(g.kutipan!, style: t.bodyMedium),
          if (g.kutipanTerpotong)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Kutipan dipersingkat dari laporan aslinya.', style: t.bodySmall?.copyWith(color: kMuted)),
            ),
        ],
        _Link(g.tautan),
        const SizedBox(height: 14),
        SourceStamp(meta: env.meta, now: now),
      ],
    );
  }
}
