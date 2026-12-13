import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/local_store.dart';
import '../../data/repository.dart';
import '../../state/risk_controller.dart';
import '../motion/motion.dart';
import '../theme.dart';
import '../widgets/section_title.dart';
import '../widgets/ui_kit.dart';
import 'volcano_controller.dart';
import 'volcano_status_card.dart';

/// Titik pasang milik C: status gunung api per level (`/api/volcano/status`).
/// Tidak bergantung pada lokasi pengguna; mengelola controllernya sendiri.
class VolcanoStatusSection extends StatefulWidget {
  const VolcanoStatusSection({super.key, required this.repository, required this.store, this.place, this.clock = DateTime.now});

  final RiskRepository repository;
  final LocalStore store;
  final DateTime Function() clock;

  /// Lokasi pengguna; bila ada, tiap gunung diberi jarak dan arah dari lokasi ini.
  final SavedPlace? place;

  @override
  State<VolcanoStatusSection> createState() => _VolcanoStatusSectionState();
}

class _VolcanoStatusSectionState extends State<VolcanoStatusSection> {
  late final VolcanoController _c = VolcanoController(repository: widget.repository, store: widget.store);

  @override
  void initState() {
    super.initState();
    _c.addListener(_onChange);
    _c.load();
    _loadDistances();
  }

  Map<String, VolcanoDistance>? _distances;

  Future<void> _loadDistances() async {
    final repo = widget.repository, p = widget.place;
    if (p == null || repo is! VolcanoDistanceSource) return;
    try {
      final r = await (repo as VolcanoDistanceSource).fetchVolcanoDistances(p.lat, p.lng);
      if (mounted && widget.place == p) setState(() => _distances = r.data);
    } catch (_) {
      // Jarak hanya pelengkap; tanpa jarak, daftar tetap tampil seperti biasa.
    }
  }

  @override
  void didUpdateWidget(VolcanoStatusSection old) {
    super.didUpdateWidget(old);
    if (old.place?.lat != widget.place?.lat || old.place?.lng != widget.place?.lng) {
      _distances = null;
      _loadDistances();
    }
  }

  @override
  void dispose() {
    _c.removeListener(_onChange);
    _c.dispose();
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final Widget child;
    switch (_c.status) {
      case LoadStatus.idle:
      case LoadStatus.loading:
        child = const SkeletonLines(lines: 4, semanticsLabel: 'Memuat status gunung api');
      case LoadStatus.error:
        child = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Status gunung api belum bisa dimuat dan tidak ada salinan di perangkat. Periksa koneksi, lalu muat ulang.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: kMuted),
            ),
            const SizedBox(height: 14),
            OutlinedButton(onPressed: _c.load, child: const Text('Muat ulang status')),
          ],
        );
      case LoadStatus.ready:
        final repo = widget.repository;
        child = VolcanoStatusCard(
          envelope: _c.envelope!,
          now: widget.clock(),
          usingCache: _c.usingCache,
          reports: repo is VolcanoReportSource ? repo as VolcanoReportSource : null,
          distances: _distances,
          placeName: widget.place?.name,
        );
    }
    return Cell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(icon: LucideIcons.mountain, title: 'Status gunung api', subtitle: 'Berapa gunung yang sedang waspada hari ini? Buka tiap level untuk melihat daftarnya.', color: kAlert),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}
