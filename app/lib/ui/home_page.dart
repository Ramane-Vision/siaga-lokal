import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_info.dart';
import '../data/local_store.dart';
import '../data/presets.dart';
import '../services/location_service.dart';
import '../state/latest_controller.dart';
import '../state/risk_controller.dart';
import '../util/time_format.dart';
import 'theme.dart';
import 'widgets/app_header.dart';
import 'widgets/cell.dart';
import 'widgets/disclaimer_footer.dart';
import 'widgets/guidance_card.dart';
import 'widgets/latest_card.dart';
import 'widgets/map_card.dart';
import 'widgets/risk_card.dart';
import 'widgets/status_banner.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.store,
    required this.location,
    this.latest,
    this.showMap = true,
    this.clock = DateTime.now,
  });

  final RiskController controller;
  final LocalStore store;
  final LocationService location;
  final LatestController? latest;
  final bool showMap;
  final DateTime Function() clock;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<SavedPlace> _places = [];
  bool _locating = false;
  String? _locationError;

  RiskController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.addListener(_onChange);
    widget.latest?.addListener(_onChange);
    widget.latest?.load();
    _loadPlaces();
    _useGps();
  }

  @override
  void dispose() {
    c.removeListener(_onChange);
    widget.latest?.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  Future<void> _loadPlaces() async {
    final p = await widget.store.loadPlaces();
    if (mounted) setState(() => _places = p);
  }

  Future<void> _useGps() async {
    setState(() {
      _locating = true;
      _locationError = null;
    });
    final r = await widget.location.current();
    if (!mounted) return;
    setState(() {
      _locating = false;
      _locationError = r.isOk ? null : describeFailure(r.failure!);
    });
    if (r.isOk) await c.load(SavedPlace('Lokasi saya', r.lat!, r.lng!));
  }

  Future<void> _pickManual() async {
    final picked = await showModalBottomSheet<SavedPlace>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
          children: [
            ListTile(
              leading: const Icon(Icons.my_location),
              title: const Text('Gunakan lokasi saya'),
              onTap: () {
                Navigator.pop(sheetContext);
                _useGps();
              },
            ),
            if (_places.isNotEmpty) ...[
              _sheetHeading('TERSIMPAN'),
              for (var i = 0; i < _places.length; i++)
                ListTile(
                  leading: const Icon(Icons.bookmark),
                  title: Text(_places[i].name),
                  trailing: IconButton(
                    tooltip: 'Hapus ${_places[i].name}',
                    icon: const Icon(Icons.close),
                    onPressed: () async {
                      await widget.store.removePlace(i);
                      await _loadPlaces();
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                    },
                  ),
                  onTap: () => Navigator.pop(sheetContext, _places[i]),
                ),
            ],
            _sheetHeading('CONTOH LOKASI'),
            for (final p in kPresetPlaces)
              ListTile(
                leading: const Icon(Icons.place_outlined),
                title: Text(p.name),
                onTap: () => Navigator.pop(sheetContext, p),
              ),
          ],
        ),
      ),
    );
    if (picked != null) {
      setState(() => _locationError = null);
      await c.load(picked);
    }
  }

  Widget _sheetHeading(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: kMuted),
    ),
  );

  Future<void> _savePlace() async {
    final p = c.place;
    final name = c.envelope?.data.kabKota;
    if (p == null) return;
    final ok = await widget.store.addPlace(
      SavedPlace(name != null && name != '-' ? name : p.name, p.lat, p.lng),
    );
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Maksimal ${LocalStore.maxPlaces} lokasi tersimpan. Hapus salah satu dulu.',
          ),
        ),
      );
    }
    await _loadPlaces();
  }

  bool get _canSave {
    final p = c.place;
    if (p == null || c.status != LoadStatus.ready) return false;
    return !_places.any((s) => s.lat == p.lat && s.lng == p.lng);
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.clock();
    final env = c.envelope;
    final place = c.place;
    final topInset = MediaQuery.viewPaddingOf(context).top;
    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        // Strip putih di bawah status bar supaya konten yang digulir tidak menimpa jam dan ikon.
        child: Stack(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: RefreshIndicator(
                  onRefresh: () async {
                    final p = c.place;
                    if (p != null) await c.load(p);
                  },
                  child: ListView(
                    padding: EdgeInsets.only(top: topInset),
                    children: [
                      AppHeader(
                        title: kAppName,
                        onRefresh: place == null ? null : () => c.load(place),
                        onSave: _canSave ? _savePlace : null,
                      ),
                      ...StatusBanner.forData(
                        isMock: c.repository.isMock,
                        usingCache: c.usingCache,
                        meta: env?.meta,
                        now: now,
                      ),
                      _hero(now),
                      _body(now),
                      if (widget.latest != null) _latest(now),
                      const DisclaimerFooter(),
                    ],
                  ),
                ),
              ),
            ),
            if (topInset > 0)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: topInset,
                child: const ColoredBox(color: kPaper),
              ),
          ],
        ),
      ),
    );
  }

  Widget _hero(DateTime now) {
    final env = c.envelope;
    final place = c.place;
    final where = env != null
        ? '${env.data.kabKota}, ${env.data.provinsi}'
        : (place?.name ?? 'Lokasi belum dipilih');
    final stale = env?.meta.isStale(now) ?? false;
    final status = env == null
        ? null
        : 'DIPERBARUI ${relativeAge(now, env.meta.fetchedAt).toUpperCase()} · ${c.repository.isMock ? 'DATA TIRUAN' : 'SUMBER MAGMA'}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (_locating) ...[
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: kInk),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  where.toUpperCase(),
                  style: eyebrowStyle(color: kInk),
                ),
              ),
              Text('  ·  ', style: eyebrowStyle()),
              TextButton(
                onPressed: _pickManual,
                style: TextButton.styleFrom(
                  foregroundColor: kBlue,
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  textStyle: linkStyle(),
                ),
                child: Text(place == null ? 'Pilih lokasi' : 'Ganti'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Semantics(
            header: true,
            child: Text(
              'Bahaya geologi\ndi sekitar Anda.',
              style: headlineStyle(42),
            ),
          ),
          const SizedBox(height: 16),
          Container(width: 56, height: 6, color: kYellow),
          const SizedBox(height: 16),
          Text(
            'Zona resmi MAGMA untuk titik lokasi Anda, ditampilkan apa adanya, lengkap dengan umur datanya.',
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: kMuted, height: 1.6),
          ),
          if (status != null) ...[
            const SizedBox(height: 22),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: stale ? kAlert : kInk,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(status, style: eyebrowStyle())),
              ],
            ),
          ],
          if (_locationError != null) ...[
            const SizedBox(height: 16),
            Text(
              _locationError!,
              style: const TextStyle(
                color: kAlert,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _latest(DateTime now) {
    final l = widget.latest!;
    final Widget child;
    switch (l.status) {
      case LoadStatus.idle:
      case LoadStatus.loading:
        child = const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: kInk),
              ),
              SizedBox(width: 12),
              Text('Memuat kejadian terbaru'),
            ],
          ),
        );
      case LoadStatus.error:
        child = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kejadian terbaru belum bisa dimuat dan belum ada data tersimpan. Periksa koneksi, lalu muat ulang.',
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: l.load,
              child: const Text('Muat ulang kejadian'),
            ),
          ],
        );
      case LoadStatus.ready:
        child = LatestCard(
          events: l.events!,
          now: now,
          usingCache: l.usingCache,
        );
    }
    return Cell(label: 'Kejadian terbaru', child: child);
  }

  Widget _body(DateTime now) {
    switch (c.status) {
      case LoadStatus.idle:
        return const Padding(
          padding: EdgeInsets.fromLTRB(24, 8, 24, 40),
          child: Text(
            'Pilih lokasi untuk melihat bahaya geologi di sekitar Anda.',
          ),
        );
      case LoadStatus.loading:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator(color: kInk)),
        );
      case LoadStatus.error:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.error ?? 'Terjadi kesalahan.'),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: c.place == null ? null : () => c.load(c.place!),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        );
      case LoadStatus.ready:
        final e = c.envelope!;
        final p = c.place!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Cell(
              label: 'Zona di titik Anda',
              child: RiskCard(envelope: e, now: now),
            ),
            if (widget.showMap)
              Cell(
                label: 'Peta lokasi',
                child: MapCard(lat: p.lat, lng: p.lng),
              ),
            Cell(
              label: 'Panduan tindakan',
              child: GuidanceCard(isMock: c.repository.isMock),
            ),
          ],
        );
    }
  }
}
