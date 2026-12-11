import 'package:flutter/material.dart';

import '../app_info.dart';
import '../data/local_store.dart';
import '../data/presets.dart';
import '../services/location_service.dart';
import '../state/risk_controller.dart';
import 'widgets/disclaimer_footer.dart';
import 'widgets/guidance_card.dart';
import 'widgets/map_card.dart';
import 'widgets/risk_card.dart';
import 'widgets/status_banner.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.store,
    required this.location,
    this.showMap = true,
    this.clock = DateTime.now,
  });

  final RiskController controller;
  final LocalStore store;
  final LocationService location;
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
    _loadPlaces();
    _useGps();
  }

  @override
  void dispose() {
    c.removeListener(_onChange);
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
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final p in kPresetPlaces)
              ListTile(
                leading: const Icon(Icons.place_outlined),
                title: Text(p.name),
                onTap: () => Navigator.pop(context, p),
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

  Future<void> _savePlace() async {
    final p = c.place;
    final name = c.envelope?.data.kabKota;
    if (p == null) return;
    final ok = await widget.store.addPlace(SavedPlace(name != null && name != '-' ? name : p.name, p.lat, p.lng));
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Maksimal ${LocalStore.maxPlaces} lokasi tersimpan. Hapus salah satu dulu.')),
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
    return Scaffold(
      appBar: AppBar(title: const Text(kAppName)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: RefreshIndicator(
            onRefresh: () async {
              final p = c.place;
              if (p != null) await c.load(p);
            },
            child: ListView(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + MediaQuery.of(context).viewPadding.bottom),
              children: [
                ...StatusBanner.forData(
                  isMock: c.repository.isMock,
                  usingCache: c.usingCache,
                  meta: env?.meta,
                  now: now,
                ),
                _locationBar(),
                if (_locationError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(_locationError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
                const SizedBox(height: 12),
                _body(now),
                const DisclaimerFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _locationBar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(
              onPressed: _locating ? null : _useGps,
              icon: _locating
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.my_location),
              label: const Text('Lokasi saya'),
            ),
            OutlinedButton.icon(
              onPressed: _pickManual,
              icon: const Icon(Icons.edit_location_alt_outlined),
              label: const Text('Pilih lokasi'),
            ),
            if (_canSave)
              TextButton.icon(
                onPressed: _savePlace,
                icon: const Icon(Icons.bookmark_add_outlined),
                label: const Text('Simpan'),
              ),
          ],
        ),
        if (_places.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (var i = 0; i < _places.length; i++)
                InputChip(
                  avatar: const Icon(Icons.bookmark, size: 18),
                  label: Text(_places[i].name),
                  onPressed: () => c.load(_places[i]),
                  onDeleted: () async {
                    await widget.store.removePlace(i);
                    await _loadPlaces();
                  },
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _body(DateTime now) {
    switch (c.status) {
      case LoadStatus.idle:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(child: Text('Pilih lokasi untuk melihat bahaya geologi di sekitar Anda.')),
        );
      case LoadStatus.loading:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator()),
        );
      case LoadStatus.error:
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.error ?? 'Terjadi kesalahan.'),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: c.place == null ? null : () => c.load(c.place!),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        );
      case LoadStatus.ready:
        final e = c.envelope!;
        final p = c.place!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RiskCard(envelope: e, now: now),
            const SizedBox(height: 12),
            if (widget.showMap) ...[MapCard(lat: p.lat, lng: p.lng), const SizedBox(height: 12)],
            GuidanceCard(isMock: c.repository.isMock),
          ],
        );
    }
  }
}
