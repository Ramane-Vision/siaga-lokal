import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../config.dart';
import '../../models/envelope.dart';
import '../../models/latest.dart';
import '../../util/time_format.dart';
import '../motion/motion.dart';
import '../theme.dart';
import 'section_title.dart';
import 'source_stamp.dart';
import 'ui_kit.dart';

/// Kejadian terbaru dari MAGMA disusun seperti berita. Teks resmi tampil apa adanya; kami hanya menyusun tata letaknya.
/// Setiap blok memakai stempel sumber dan umur data sendiri (Ketentuan Teknis 8.1, 8.4).
class LatestCard extends StatelessWidget {
  const LatestCard({super.key, required this.events, required this.now, this.usingCache = false});

  final LatestEvents events;
  final DateTime now;
  final bool usingCache;

  @override
  Widget build(BuildContext context) {
    final stories = [
      if (events.eruption != null) _eruption(events.eruption!),
      if (events.vona != null) _vona(events.vona!),
      if (events.quake != null) _quake(events.quake!),
      if (events.ground != null) _ground(events.ground!),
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
        for (var i = 0; i < stories.length; i++)
          Cell(padding: EdgeInsets.zero, child: FadeSlideIn(index: i, child: _StoryCard(story: stories[i], now: now))),
      ],
    );
  }
}

class _Story {
  const _Story({
    required this.kind,
    required this.color,
    required this.headline,
    required this.meta,
    this.when,
    this.happened,
    this.photo,
    this.facts = const [],
    this.overview = const [],
    this.recommendation,
    this.note,
    this.link,
  });

  final String kind;
  final Color color;
  final String headline;
  final Meta meta;
  final String? when;
  final DateTime? happened;
  final String? photo;
  final List<String> facts;
  final List<String> overview;
  final String? recommendation;
  final String? note;
  final String? link;
}

List<String> _filled(List<String?> values) => [for (final v in values) if (v != null && v.trim().isNotEmpty) v.trim()];

_Story _eruption(Envelope<EruptionNotice> env) {
  final e = env.data;
  return _Story(
    kind: 'Letusan terbaru',
    color: kAlert,
    headline: e.gunung == null ? 'Letusan gunung api' : 'Letusan ${e.gunung}',
    meta: env.meta,
    when: sourceLocalTime(e.waktuLokal, e.zonaWaktu),
    happened: sourceInstant(e.waktuLokal, e.zonaWaktu),
    photo: e.foto == null || useMockData ? null : '$kApiBase/api/photo/eruption?v=${Uri.encodeComponent(e.foto!.split('/').last)}',
    facts: _filled([e.level]),
    overview: _filled([e.visual, e.instrumental]),
    recommendation: e.rekomendasi,
    link: e.tautan,
  );
}

_Story _vona(Envelope<VonaNotice> env) {
  final v = env.data;
  final issued = v.diterbitkanUtc == null ? null : DateTime.tryParse(v.diterbitkanUtc!);
  return _Story(
    kind: 'Notifikasi VONA terbaru',
    color: kAlert,
    headline: v.gunung ?? 'Gunung api',
    meta: env.meta,
    when: issued == null ? null : 'Diterbitkan ${absoluteTime(issued)} (waktu perangkat)',
    happened: issued,
    facts: _filled([
      if (v.kodeWarna != null) 'Kode warna ${v.kodeWarna}${v.kodeSebelumnya != null ? ', sebelumnya ${v.kodeSebelumnya}' : ''}',
    ]),
    overview: _filled([v.deskripsi ?? v.ringkasan]),
    link: v.tautan,
  );
}

_Story _quake(Envelope<QuakeEvent> env) {
  final q = env.data;
  final head = [
    if (q.magnitude != null) 'M ${magnitudeId(q.magnitude!)}',
    ?q.lokasi,
  ].join(', ');
  return _Story(
    kind: 'Gempa bumi terbaru',
    color: kTeal,
    headline: head.isEmpty ? 'Gempa bumi' : head,
    meta: env.meta,
    when: sourceLocalTime(q.waktuLokal, q.zonaWaktu),
    happened: sourceInstant(q.waktuLokal, q.zonaWaktu),
    facts: _filled([
      if (q.kedalamanKm != null) 'Kedalaman ${decimalId(q.kedalamanKm!)} km',
      if (q.berpotensiTsunami != null) 'Berpotensi tsunami: ${q.berpotensiTsunami! ? 'ya' : 'tidak'}',
    ]),
    overview: _filled([q.judul]),
    recommendation: q.rekomendasi,
    link: q.tautan,
  );
}

_Story _ground(Envelope<LandslideReport> env) {
  final g = env.data;
  return _Story(
    kind: 'Laporan gerakan tanah terbaru',
    color: kTeal,
    headline: g.judul ?? 'Laporan gerakan tanah',
    meta: env.meta,
    when: sourceLocalTime(g.waktuLokal, g.zonaWaktu),
    happened: sourceInstant(g.waktuLokal, g.zonaWaktu),
    facts: _filled([if (g.pelapor != null) 'Pelapor: ${g.pelapor}']),
    overview: _filled([g.kutipan]),
    note: g.kutipanTerpotong ? 'Kutipan dipersingkat dari laporan aslinya.' : null,
    link: g.tautan,
  );
}

/// Kepala berita: foto resmi bila ada, dengan judul di atasnya.
class _Hero extends StatelessWidget {
  const _Hero({required this.story, this.height = 210, this.age});
  final _Story story;
  final String? age;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Hero(
      tag: story.kind,
      child: Material(
        color: kDeep,
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                story.photo!,
                fit: BoxFit.cover,
                semanticLabel: 'Foto ${story.headline}',
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0xD9000000)]),
                ),
              ),
              if (age != null) Positioned(top: 12, left: 12, child: _AgePill(age!, color: Colors.white, onDark: true)),
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${story.kind}, foto MAGMA Indonesia', style: t.labelMedium?.copyWith(color: Colors.white)),
                    const SizedBox(height: 2),
                    Text(story.headline, maxLines: 2, overflow: TextOverflow.ellipsis, style: headlineStyle(28, color: Colors.white)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _kindIcon(String kind) {
  if (kind.startsWith('Letusan')) return LucideIcons.mountain;
  if (kind.startsWith('Notifikasi VONA')) return LucideIcons.plane;
  if (kind.startsWith('Gempa')) return LucideIcons.activity;
  return LucideIcons.mountainSnow;
}

class _Kicker extends StatelessWidget {
  const _Kicker(this.story, {this.age});
  final _Story story;
  final String? age;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            ExcludeSemantics(child: IconChip(icon: _kindIcon(story.kind), color: story.color, size: 34)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(story.kind, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: story.color, fontWeight: FontWeight.w800)),
            ),
            if (age != null) _AgePill(age!, color: story.color),
          ],
        ),
      );
}

class _AgePill extends StatelessWidget {
  const _AgePill(this.age, {required this.color, this.onDark = false});
  final String age;
  final Color color;
  final bool onDark;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: onDark ? const Color(0x99000000) : color.withAlpha(0x1A),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: onDark ? Colors.white54 : color.withAlpha(0x40)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 7, height: 7, decoration: BoxDecoration(color: onDark ? Colors.white : color, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text(age, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: onDark ? Colors.white : color, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class _StoryCard extends StatelessWidget {
  const _StoryCard({required this.story, required this.now});
  final _Story story;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final age = story.happened == null ? null : relativeAge(now, story.happened!);
    return Pressable(scale: 0.985, child: InkWell(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _ArticlePage(story: story, now: now))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (story.photo != null) _Hero(story: story, age: age),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (story.photo == null) ...[
                  _Kicker(story, age: age),
                  Text(story.headline, maxLines: 4, overflow: TextOverflow.ellipsis, style: headlineStyle(24)),
                  const SizedBox(height: 8),
                ],
                if (story.facts.isNotEmpty)
                  Text(story.facts.join('. '), style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                if (story.overview.isNotEmpty)
                  // Teks resmi dilipat agar kartu ringkas; isinya tampil utuh saat dibuka.
                  Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(bottom: 8),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      title: Text('Lihat ringkasan', style: t.labelLarge?.copyWith(color: kBlue, fontWeight: FontWeight.w700)),
                      children: [
                        for (final line in story.overview)
                          Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(line, style: t.bodyMedium)),
                      ],
                    ),
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(_filled([age, story.when]).join(', '), style: t.bodySmall?.copyWith(color: kMuted)),
                    ),
                    const SizedBox(width: 8),
                    Text('Baca berita', style: t.labelLarge?.copyWith(color: kTeal, fontWeight: FontWeight.w700)),
                    const Icon(LucideIcons.chevronRight, color: kTeal, size: 20),
                  ],
                ),
                const SizedBox(height: 12),
                SourceStamp(meta: story.meta, now: now),
              ],
            ),
          ),
        ],
      ),
    ));
  }
}

class _ArticlePage extends StatelessWidget {
  const _ArticlePage({required this.story, required this.now});
  final _Story story;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget title(String text) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Semantics(header: true, child: Text(text, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Berita kejadian')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              if (story.photo != null) _Hero(story: story, height: 260),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (story.photo == null) ...[_Kicker(story), Text(story.headline, style: headlineStyle(28)), const SizedBox(height: 10)],
                    if ((story.when ?? '').isNotEmpty) Text(story.when!, style: t.bodySmall?.copyWith(color: kMuted)),
                    if (story.facts.isNotEmpty || story.overview.isNotEmpty) ...[
                      title('Ringkasan'),
                      for (final line in [...story.facts, ...story.overview])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 8, right: 10),
                                child: Container(width: 6, height: 6, decoration: BoxDecoration(color: story.color, shape: BoxShape.circle)),
                              ),
                              Expanded(child: Text(line, style: t.bodyLarge)),
                            ],
                          ),
                        ),
                    ],
                    if (story.note != null) Text(story.note!, style: t.bodySmall?.copyWith(color: kMuted)),
                    if ((story.recommendation ?? '').isNotEmpty) ...[
                      title('Rekomendasi resmi'),
                      Text(story.recommendation!, style: t.bodyLarge),
                    ],
                    if (story.link != null) ...[
                      title('Laporan lengkap'),
                      SelectableText(story.link!, style: t.bodySmall?.copyWith(color: kBlue, fontWeight: FontWeight.w600)),
                    ],
                    const SizedBox(height: 20),
                    SourceStamp(meta: story.meta, now: now),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
