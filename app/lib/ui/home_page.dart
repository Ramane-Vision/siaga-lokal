import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_info.dart';
import '../data/local_store.dart';
import '../data/presets.dart';
import '../services/location_service.dart';
import '../state/risk_controller.dart';
import 'theme.dart';
import 'widgets/app_header.dart';
import 'widgets/disclaimer_footer.dart';
import 'widgets/guidance_card.dart';
import 'widgets/landscape.dart';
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
        child: Text(text, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: kMuted)),
      );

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
    final place = c.place;
    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: RefreshIndicator(
              onRefresh: () async {
                final p = c.place;
                if (p != null) await c.load(p);
              },
              child: ListView(
                padding: EdgeInsets.only(bottom: 24 + MediaQuery.of(context).viewPadding.bottom),
                children: [
                  AppHeader(
                    title: kAppName,
                    placeLabel: place?.name ?? 'Pilih lokasi',
                    locating: _locating,
                    onPickPlace: _pickManual,
                    onRefresh: place == null ? null : () => c.load(place),
                    onSave: _canSave ? _savePlace : null,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ...StatusBanner.forData(
                          isMock: c.repository.isMock,
                          usingCache: c.usingCache,
                          meta: env?.meta,
                          now: now,
                        ),
                        if (_locationError != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(_locationError!, style: const TextStyle(color: kAlert, fontWeight: FontWeight.w600)),
                          ),
                        _body(now),
                        const DisclaimerFooter(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Landscape(),
                ],
              ),
            ),
          ),
        ),
      ),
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
