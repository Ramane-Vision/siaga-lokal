import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_info.dart';
import '../data/local_store.dart';
import '../data/safe_points_repository.dart';
import '../data/presets.dart';
import '../services/location_service.dart';
import '../state/latest_controller.dart';
import '../util/time_format.dart';
import '../state/risk_controller.dart';
import 'theme.dart';
import 'widgets/disclaimer_footer.dart';
import 'widgets/guidance_card.dart';
import 'widgets/map_card.dart';
import 'widgets/risk_card.dart';
import 'card/card_entry.dart';
import 'safe_points/safe_points_section.dart';
import 'volcano/volcano_status_section.dart';
import 'widgets/hazard_orbit.dart';
import 'widgets/latest_card.dart';
import 'widgets/status_banner.dart';
import 'widgets/ui_kit.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.store,
    required this.location,
    this.latest,
    this.safePoints,
    this.showMap = true,
    this.clock = DateTime.now,
  });

  final RiskController controller;
  final LocalStore store;
  final LocationService location;
  final LatestController? latest;
  final SafePointsRepository? safePoints;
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
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
          children: [
            ListTile(
              leading: const Icon(Icons.my_location, color: kInk),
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
                  leading: const Icon(Icons.bookmark_outline, color: kInk),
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
                leading: const Icon(Icons.place_outlined, color: kInk),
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
        child: Eyebrow(text, color: kMuted, weight: FontWeight.w500),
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
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= kWide;
    final inset = wide ? 24.0 : 0.0;
    final page = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _topBar(wide),
        ...StatusBanner.forData(
          isMock: c.repository.isMock,
          usingCache: c.usingCache,
          meta: c.envelope?.meta,
          now: now,
        ),
        _hero(wide, now),
        _body(now),
        VolcanoStatusSection(repository: c.repository, store: widget.store),
        if (widget.latest != null) _latest(now),
        const DisclaimerFooter(),
      ],
    );
    return Scaffold(
      backgroundColor: wide ? kSoft : Colors.white,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: kInk,
            onRefresh: () async {
              final p = c.place;
              if (p != null) await c.load(p);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(inset, inset, inset, inset + MediaQuery.of(context).viewPadding.bottom),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: kMaxContent),
                    child: wide
                        // Material (bukan Container berwarna) agar ExpansionTile/ListTile di dalamnya punya
                        // permukaan untuk efek ketuk. Bayangan lewat DecoratedBox terpisah.
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 60, offset: Offset(0, 28), spreadRadius: -30)],
                            ),
                            child: Material(
                              color: Colors.white,
                              clipBehavior: Clip.antiAlias,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22),
                                side: const BorderSide(color: kLine),
                              ),
                              child: page,
                            ),
                          )
                        : page,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- Bilah atas ----------

  Widget _topBar(bool wide) {
    final g = gutterFor(MediaQuery.sizeOf(context).width);
    final place = c.place;
    return Container(
      height: 68,
      padding: EdgeInsets.only(left: g, right: g - 8),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kLine))),
      child: Row(
        children: [
          const LogoMark(),
          const SizedBox(width: 10),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                header: true,
                child: Text(
                  kAppName.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: eyebrowStyle(size: 12.5),
                ),
              ),
            ),
          ),
          if (wide) ConstrainedBox(constraints: const BoxConstraints(maxWidth: 340), child: _placePill(expand: false)),
          const SizedBox(width: 4),
          IconButton(
            onPressed: place == null ? null : () => c.load(place),
            tooltip: 'Muat ulang data',
            icon: const Icon(Icons.refresh),
          ),
          if (_canSave)
            IconButton(
              onPressed: _savePlace,
              tooltip: 'Simpan lokasi',
              icon: const Icon(Icons.bookmark_add_outlined),
            ),
        ],
      ),
    );
  }

  Widget _placePill({required bool expand}) {
    final label = c.place?.name ?? 'Pilih lokasi';
    return Semantics(
      button: true,
      label: 'Lokasi: $label. Ketuk untuk mengganti lokasi',
      excludeSemantics: true,
      child: Material(
        color: Colors.white,
        shape: const StadiumBorder(side: BorderSide(color: Color(0xFFD4D4D8))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: _pickManual,
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              children: [
                _locating
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.place_outlined, size: 20),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                ),
                if (expand) const Spacer() else const SizedBox(width: 8),
                const Icon(Icons.expand_more, size: 20, color: kMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- Hero ----------

  Widget _hero(bool wide, DateTime now) {
    final width = MediaQuery.sizeOf(context).width;
    final g = gutterFor(width);
    final ready = c.status == LoadStatus.ready && c.envelope != null;
    final env = ready ? c.envelope! : null;
    final eyebrow = env != null ? '${env.data.kabKota}, ${env.data.provinsi}' : (c.place?.name ?? 'Belum ada lokasi');
    final size = wide ? 68.0 : (width < 360 ? 38.0 : 46.0);

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(eyebrow, color: kTeal, weight: FontWeight.w500),
        const SizedBox(height: 16),
        Semantics(header: true, child: Text('Bahaya geologi di sekitar Anda.', style: headlineStyle(size))),
        const SizedBox(height: 20),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(
            'Zona resmi MAGMA untuk titik lokasi Anda, ditampilkan apa adanya, lengkap dengan umur datanya.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: kMuted, height: 1.6),
          ),
        ),
        if (!wide) ...[const SizedBox(height: 24), _placePill(expand: true)],
        if (_locationError != null)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(padding: EdgeInsets.only(top: 1), child: Icon(Icons.info_outline, size: 18, color: kAlert)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_locationError!, style: const TextStyle(color: kAlert, fontWeight: FontWeight.w600, height: 1.4))),
                ],
              ),
            ),
          ),
        if (env != null) ...[
          const SizedBox(height: 22),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(shape: BoxShape.circle, color: env.meta.isStale(now) ? kAlert : kTeal),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  '${c.repository.isMock ? 'DATA TIRUAN' : (env.meta.isStale(now) ? 'DATA LAMA' : 'DATA TERKINI')}'
                  ' · ${relativeAge(now, env.meta.fetchedAt).toUpperCase()}',
                  style: eyebrowStyle(color: kMuted, weight: FontWeight.w500, size: 10.5),
                ),
              ),
            ],
          ),
        ],
      ],
    );

    final orbit = HazardOrbit(zones: env?.data.zones ?? const [], loaded: env != null);

    if (wide) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: g, vertical: 44),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(flex: 11, child: text),
            const SizedBox(width: 40),
            Expanded(flex: 10, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: orbit)),
          ],
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(g, 32, g, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          text,
          const SizedBox(height: 28),
          Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: orbit)),
        ],
      ),
    );
  }

  // ---------- Kejadian terbaru (tidak bergantung pada lokasi) ----------

  Widget _latest(DateTime now) {
    final l = widget.latest!;
    final Widget child;
    switch (l.status) {
      case LoadStatus.idle:
      case LoadStatus.loading:
        child = Semantics(
          liveRegion: true,
          label: 'Memuat kejadian terbaru',
          child: Row(
            children: [
              const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: 12),
              Expanded(child: Text('Memuat kejadian terbaru', style: titleStyle(17, color: kMuted))),
            ],
          ),
        );
      case LoadStatus.error:
        child = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kejadian terbaru belum bisa dimuat dan belum ada data tersimpan. Periksa koneksi, lalu muat ulang.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: kMuted),
            ),
            const SizedBox(height: 14),
            OutlinedButton(onPressed: l.load, child: const Text('Muat ulang kejadian')),
          ],
        );
      case LoadStatus.ready:
        child = LatestCard(events: l.events!, now: now, usingCache: l.usingCache);
    }
    return Cell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: const Eyebrow('Kejadian terbaru', color: kMuted, weight: FontWeight.w500)),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }

  // ---------- Isi ----------

  Widget _body(DateTime now) {
    final wide = MediaQuery.sizeOf(context).width >= kWide;
    switch (c.status) {
      case LoadStatus.idle:
        return Cell(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Eyebrow('Mulai', color: kMuted, weight: FontWeight.w500),
              const SizedBox(height: 12),
              Text('Tentukan lokasi untuk melihat bahaya geologi di sekitar Anda.', style: titleStyle(wide ? 28 : 22)),
              const SizedBox(height: 22),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton.icon(onPressed: _useGps, icon: const Icon(Icons.my_location, size: 18), label: const Text('Gunakan lokasi saya')),
                  OutlinedButton(onPressed: _pickManual, child: const Text('Pilih dari daftar')),
                ],
              ),
            ],
          ),
        );
      case LoadStatus.loading:
        return Cell(
          child: Semantics(
            liveRegion: true,
            label: 'Memuat data zona',
            child: Row(
              children: [
                const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4)),
                const SizedBox(width: 14),
                Expanded(child: Text('Memuat data zona…', style: titleStyle(18, color: kMuted))),
              ],
            ),
          ),
        );
      case LoadStatus.error:
        return Cell(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Eyebrow('Terjadi kendala', color: kAlert),
              const SizedBox(height: 12),
              Text(c.error ?? 'Terjadi kesalahan.', style: titleStyle(wide ? 26 : 21)),
              const SizedBox(height: 20),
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
        final guidance = GuidanceCard(isMock: c.repository.isMock, left: wide && widget.showMap);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RiskCard(envelope: e, now: now),
            SafePointsSection(lat: p.lat, lng: p.lng, repository: widget.safePoints, clock: widget.clock, showMap: widget.showMap),
            if (wide && widget.showMap)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 2, child: MapCard(lat: p.lat, lng: p.lng)),
                    Expanded(child: guidance),
                  ],
                ),
              )
            else ...[
              if (widget.showMap) MapCard(lat: p.lat, lng: p.lng),
              guidance,
            ],
            CardEntry(place: p, envelope: e),
          ],
        );
    }
  }
}
