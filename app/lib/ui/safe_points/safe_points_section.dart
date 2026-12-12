import 'package:flutter/material.dart';

import '../../data/local_store.dart';
import '../../data/safe_points_repository.dart';
import '../../models/envelope.dart' show Meta;
import '../../state/risk_controller.dart' show LoadStatus;
import '../../state/safe_points_controller.dart';
import '../../util/time_format.dart';
import '../theme.dart';
import '../widgets/ui_kit.dart';
import 'safe_points_format.dart';
import 'safe_points_page.dart';

/// TITIK PASANG milik El (B): ringkasan titik kumpul terdekat di beranda, membuka layar penuh.
/// Tanpa `repository` widget ini tidak menampilkan apa pun, sehingga beranda tidak berubah.
class SafePointsSection extends StatefulWidget {
  const SafePointsSection({
    super.key,
    required this.lat,
    required this.lng,
    this.repository,
    this.store,
    this.clock = DateTime.now,
    this.opener = openExternally,
    this.showMap = true,
  });

  final double lat;
  final double lng;
  final SafePointsRepository? repository;
  final LocalStore? store;
  final DateTime Function() clock;
  final UrlOpener opener;
  final bool showMap;

  @override
  State<SafePointsSection> createState() => _SafePointsSectionState();
}

class _SafePointsSectionState extends State<SafePointsSection> {
  SafePointsController? _c;

  @override
  void initState() {
    super.initState();
    final repo = widget.repository;
    if (repo != null) {
      _c = SafePointsController(repository: repo, store: widget.store)..load(widget.lat, widget.lng);
    }
  }

  @override
  void didUpdateWidget(SafePointsSection old) {
    super.didUpdateWidget(old);
    if (old.lat != widget.lat || old.lng != widget.lng) _c?.load(widget.lat, widget.lng);
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  void _open() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => SafePointsPage(controller: _c!, clock: widget.clock, opener: widget.opener, showMap: widget.showMap),
    ));
  }

  /// Sumber dan umur data. Snapshot tersimpan ditandai DATA LAMA dengan warna peringatan.
  Widget _stamp(BuildContext context, SafePointsController c, Meta meta) {
    final now = widget.clock();
    final old = meta.isStale(now);
    final source = c.repository.isMock ? 'Data tiruan' : 'OpenStreetMap contributors';
    final text = '${old ? 'DATA LAMA · ' : ''}$source · diperbarui ${relativeAge(now, meta.fetchedAt)}'
        '${c.refreshing ? ' · memperbarui…' : ''}';
    return Text(
      text,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: old ? kAlert : kMuted, fontWeight: old ? FontWeight.w600 : null),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Cell(child: _content(context, c)),
    );
  }

  Widget _content(BuildContext context, SafePointsController c) {
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(color: kMuted);
    final head = Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        const Eyebrow('Titik kumpul terdekat', color: kTeal),
        if (c.repository.isMock) const Eyebrow('Data tiruan', color: kAlert),
      ],
    );

    switch (c.status) {
      case LoadStatus.idle:
      case LoadStatus.loading:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [head, const SizedBox(height: 12), Text('Mencari titik kumpul…', style: muted)]);
      case LoadStatus.error:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            head,
            const SizedBox(height: 12),
            Text(c.error ?? 'Terjadi kesalahan.', style: muted),
            ArrowLink('Coba lagi', onTap: () => c.load(widget.lat, widget.lng)),
          ],
        );
      case LoadStatus.ready:
        final points = c.points;
        if (points.isEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              head,
              const SizedBox(height: 12),
              Text('Tidak ada titik kumpul tercatat di OpenStreetMap dalam radius ${kSafePointsRadiusM ~/ 1000} km dari lokasi ini.', style: muted),
            ],
          );
        }
        final first = points.first;
        final stamp = c.envelope!.meta;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            head,
            const SizedBox(height: 14),
            Text(first.name ?? 'Titik tanpa nama', style: titleStyle(26)),
            const SizedBox(height: 6),
            Text(
              '${kindLabel(first.kind)} · ${distanceLabel(first.distanceM)} garis lurus · '
              '${points.length} titik dalam radius ${kSafePointsRadiusM ~/ 1000} km',
              style: muted,
            ),
            const SizedBox(height: 6),
            ArrowLink('Lihat semua titik di peta', onTap: _open),
            _stamp(context, c, stamp),
          ],
        );
    }
  }
}
