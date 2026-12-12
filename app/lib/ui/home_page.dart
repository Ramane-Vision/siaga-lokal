import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/services.dart';

import '../app_info.dart';
import '../data/external_repository.dart';
import '../data/local_store.dart';
import '../data/safe_points_repository.dart';
import '../data/presets.dart';
import '../models/risk.dart';
import '../services/event_notifier.dart';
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
import 'external/bmkg_section.dart';
import 'external/geofence_section.dart';
import 'external/geofence_watcher.dart';
import 'external/map_screen.dart';
import 'external/notification_tile.dart';
import 'external/weather_badge.dart';
import 'external/weather_section.dart';
import 'safe_points/safe_points_section.dart';
import 'volcano/volcano_status_section.dart';
import 'widgets/civic_components.dart';
import 'widgets/latest_card.dart';
import 'widgets/status_banner.dart';
import 'widgets/ui_kit.dart';

/// Nama bawaan untuk lokasi dari GPS. Lokasi bernama (preset atau tersimpan) memakai nama itu sebagai judul.
const String kGpsPlaceName = 'Lokasi saya';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.store,
    required this.location,
    this.latest,
    this.safePoints,
    this.external,
    this.showMap = true,
    this.clock = DateTime.now,
  });

  final RiskController controller;
  final LocalStore store;
  final LocationService location;
  final LatestController? latest;
  final SafePointsRepository? safePoints;
  final ExternalRepository? external;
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
    _restoreThenLocate();
  }

  Future<void> _restoreThenLocate() async {
    final last = await widget.store.loadLastPlace();
    if (!mounted) return;
    if (last != null && c.place == null) c.load(last);
    await _useGps(auto: true);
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

  Future<void> _useGps({bool auto = false}) async {
    setState(() {
      _locating = true;
      _locationError = null;
    });
    final r = await widget.location.current();
    if (!mounted) return;
    // Pencarian otomatis saat buka aplikasi tidak boleh menimpa lokasi yang dipilih manual;
    // "Lokasi saya" dari sesi sebelumnya tetap diperbarui.
    final keep = auto && c.place != null;
    final skip = keep && c.place!.name != kGpsPlaceName;
    setState(() {
      _locating = false;
      _locationError = (r.isOk || keep) ? null : describeFailure(r.failure!);
    });
    if (r.isOk && !skip) await c.load(SavedPlace(kGpsPlaceName, r.lat!, r.lng!));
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
    // Lokasi bernama tetap memakai namanya; hanya lokasi GPS yang memakai nama wilayah dari MAGMA.
    final useMagma = p.name == kGpsPlaceName && name != null && name != '-';
    final ok = await widget.store.addPlace(SavedPlace(useMagma ? name : p.name, p.lat, p.lng));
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

  int _tab = 0;

  static const _tabs = [
    (LucideIcons.house, LucideIcons.house, 'Beranda'),
    (LucideIcons.map, LucideIcons.map, 'Peta'),
    (LucideIcons.radio, LucideIcons.radio, 'Kejadian'),
    (LucideIcons.shield, LucideIcons.shieldCheck, 'Siaga'),
  ];

  @override
  Widget build(BuildContext context) {
    final now = widget.clock();
    final wide = MediaQuery.sizeOf(context).width >= kWide;
    final ready = c.status == LoadStatus.ready && c.envelope != null;
    final p = c.place;
    Widget needLocation(String what) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
          child: ready
              ? const SizedBox.shrink()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.status == LoadStatus.loading ? 'Memuat lokasi…' : 'Tentukan lokasi dulu untuk melihat $what.',
                      style: titleStyle(20, color: kMuted),
                    ),
                    if (_locationError != null) ...[
                      const SizedBox(height: 10),
                      Text(_locationError!, style: const TextStyle(color: kAlert, fontWeight: FontWeight.w600, height: 1.4)),
                    ],
                    if (c.status != LoadStatus.loading) ...[
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(onPressed: _locating ? null : _useGps, icon: const Icon(LucideIcons.locateFixed, size: 18), label: Text(_locating ? 'Mencari lokasi…' : 'Gunakan lokasi saya')),
                          OutlinedButton(onPressed: _pickManual, child: const Text('Pilih dari daftar')),
                        ],
                      ),
                    ],
                  ],
                ),
        );

    final List<Widget> pages = [
      // Beranda
      [
        _topBar(false),
        ...StatusBanner.forData(isMock: c.repository.isMock, usingCache: c.usingCache, meta: c.envelope?.meta, now: now),
        _statusCard(now),
        _body(now, only: 'risk'),
        if (ready && p != null && widget.external != null)
          WeatherSection(repository: widget.external!, lat: p.lat, lng: p.lng, now: now),
        if (ready && p != null && widget.external != null)
          GeofenceSection(repository: widget.external!, lat: p.lat, lng: p.lng, followGps: p.name == 'Lokasi saya', now: now),
      ],
      // Peta
      [
        _topBar(false),
        needLocation('peta zona'),
      ],
      // Kejadian
      [
        _topBar(false),
        if (notificationsSupported) const NotificationTile(),
        VolcanoStatusSection(repository: c.repository, store: widget.store),
        if (widget.latest != null) _latest(now),
        if (widget.external != null) BmkgSection(repository: widget.external!, now: now),
      ],
      // Siaga
      [
        _topBar(false),
        if (ready && p != null) ...[
          GuidanceCard(isMock: c.repository.isMock, latest: widget.latest, now: now, left: false),
          SafePointsSection(lat: p.lat, lng: p.lng, repository: widget.safePoints, store: widget.store, clock: widget.clock, showMap: widget.showMap),
          CardEntry(place: p, envelope: c.envelope!),
        ] else
          needLocation('panduan dan titik kumpul'),
      ],
    ].indexed.map<Widget>((entry) {
      final (index, items) = entry;
      // Peta mengisi seluruh layar, jadi tidak ikut digulir.
      if (index == 1 && ready && p != null && widget.showMap) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _topBar(false),
            Expanded(
              child: MapScreen(
                lat: p.lat,
                lng: p.lng,
                placeName: p.name,
                repository: widget.external,
                safePoints: widget.safePoints,
                store: widget.store,
                clock: widget.clock,
              ),
            ),
          ],
        );
      }
      return RefreshIndicator(
        color: kInk,
        onRefresh: () async {
          if (p != null) await c.load(p);
          await widget.latest?.load();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [...items, const DisclaimerFooter(), const SizedBox(height: 12)],
          ),
        ),
      );
    }).toList();

    final scaffold = Scaffold(
      backgroundColor: Colors.white,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: SafeArea(
          bottom: false,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(top: -MediaQuery.paddingOf(context).top, left: 0, right: 0, child: const ContourBackdrop()),
              const Positioned(bottom: 0, left: 0, right: 0, child: RidgeBackdrop()),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: KeyedSubtree(key: ValueKey(_tab), child: pages[_tab]),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: kLine))),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            indicatorColor: kInk,
            height: 68,
            labelTextStyle: WidgetStateProperty.resolveWith((st) => TextStyle(
                  fontFamily: kFont,
                  fontSize: 12,
                  fontWeight: st.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
                  color: st.contains(WidgetState.selected) ? kInk : kMuted,
                )),
            iconTheme: WidgetStateProperty.resolveWith(
                (st) => IconThemeData(color: st.contains(WidgetState.selected) ? Colors.white : kMuted, size: 24)),
          ),
          child: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) {
              HapticFeedback.selectionClick();
              setState(() => _tab = i);
            },
            destinations: [
              for (final t in _tabs) NavigationDestination(icon: Icon(t.$1), selectedIcon: Icon(t.$2), label: t.$3),
            ],
          ),
        ),
      ),
    );
    final shell = GeofenceWatcher(
      repository: widget.external,
      gps: p != null && p.name == 'Lokasi saya' ? (lat: p.lat, lng: p.lng) : null,
      child: scaffold,
    );
    if (!wide) return shell;
    return ColoredBox(
      color: kSoft,
      child: Center(
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: ClipRect(child: shell)),
      ),
    );
  }

  // ---------- Kartu status lokasi (ringkas, untuk ponsel) ----------

  static const _kinds = [
    (HazardKind.volcano, 'Gunung api', LucideIcons.mountain),
    (HazardKind.groundMovement, 'Gerakan tanah', LucideIcons.mountainSnow),
    (HazardKind.earthquake, 'Gempa bumi', LucideIcons.activity),
    (HazardKind.tsunami, 'Tsunami', LucideIcons.waves),
  ];

  Widget _statusCard(DateTime now) {
    final env = (c.status == LoadStatus.ready) ? c.envelope : null;
    final present = {for (final z in env?.data.zones ?? const <HazardZone>[]) if (!z.modelOverlay) z.kind};
    final loading = c.status == LoadStatus.loading;
    // Wilayah dari MAGMA kadang berbeda dari kota yang dipilih (mis. Malang dilaporkan sebagai Gresik).
    // Lokasi bernama tampil dengan namanya sendiri, dan wilayah MAGMA diberi label sumbernya.
    final named = c.place != null && c.place!.name != kGpsPlaceName;
    final title = env == null ? (c.place?.name ?? 'Belum ada lokasi') : (named ? c.place!.name : env.data.kabKota);
    final sub = env == null
        ? null
        : (named ? 'Wilayah menurut MAGMA: ${env.data.kabKota}, ${env.data.provinsi}' : env.data.provinsi);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kLine),
        ),
        child: CustomPaint(
          painter: const TopographicContourPainter(),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _placePill(expand: true),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Eyebrow('Zona di lokasi Anda', color: kTeal, weight: FontWeight.w500),
                      const SizedBox(height: 8),
                      Semantics(header: true, child: Text(title, style: headlineStyle(30))),
                      if (sub != null) ...[
                        const SizedBox(height: 4),
                        Text(sub, style: titleStyle(16, color: kMuted)),
                      ],
                    ],
                  ),
                ),
                if (env != null && c.place != null && widget.external != null)
                  WeatherBadge(repository: widget.external!, lat: c.place!.lat, lng: c.place!.lng, now: now),
              ],
            ),
            if (_locationError != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_locationError!, style: const TextStyle(color: kAlert, fontWeight: FontWeight.w600, height: 1.4)),
              ),
            if (c.status == LoadStatus.idle) ...[
              const SizedBox(height: 12),
              Text(
                'Tentukan lokasi untuk melihat zona bahaya geologi resmi MAGMA di sekitar Anda.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: kMuted),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton.icon(onPressed: _useGps, icon: const Icon(Icons.my_location, size: 18), label: const Text('Gunakan lokasi saya')),
                  OutlinedButton(onPressed: _pickManual, child: const Text('Pilih dari daftar')),
                ],
              ),
            ] else ...[
            const SizedBox(height: 16),
            LayoutBuilder(builder: (context, box) {
              const gap = 10.0;
              // Saat pindah dari tab Peta, Android bisa melayout sekali dengan lebar 0.
              final w = math.max(0.0, (box.maxWidth - gap) / 2);
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final k in _kinds)
                    SizedBox(
                      width: w,
                      child: _HazardTile(
                        icon: k.$3,
                        label: k.$2,
                        state: env == null ? (loading ? 'Memuat' : '') : (present.contains(k.$1) ? 'Tercatat' : 'Tidak tercatat'),
                        on: env != null && present.contains(k.$1),
                      ),
                    ),
                ],
              );
            }),
            if (env != null) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: env.meta.isStale(now) ? kAlert : kTeal),
                  ),
                  const SizedBox(width: 8),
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
          ],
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
                // Saat melebar, teks mengambil seluruh sisa ruang (Spacer membagi dua dan memotong nama di layar sempit).
                Flexible(
                  fit: expand ? FlexFit.tight : FlexFit.loose,
                  child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                ),
                if (!expand) const SizedBox(width: 8),
                const Icon(Icons.expand_more, size: 20, color: kMuted),
              ],
            ),
          ),
        ),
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

  Widget _body(DateTime now, {String? only}) {
    final wide = MediaQuery.sizeOf(context).width >= kWide;
    switch (c.status) {
      case LoadStatus.idle:
        if (only == 'risk') return const SizedBox.shrink();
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
        if (only == 'risk') return RiskCard(envelope: e, now: now);
        final guidance = GuidanceCard(isMock: c.repository.isMock, latest: widget.latest, now: now, left: wide && widget.showMap);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RiskCard(envelope: e, now: now),
            SafePointsSection(lat: p.lat, lng: p.lng, repository: widget.safePoints, store: widget.store, clock: widget.clock, showMap: widget.showMap),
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

class _HazardTile extends StatelessWidget {
  const _HazardTile({required this.icon, required this.label, required this.state, required this.on});
  final IconData icon;
  final String label;
  final String state;
  final bool on;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: $state',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: on ? kAlert : kLine, width: on ? 1.5 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CivicIconBadge(icon: icon, color: on ? kAlert : kInk, border: on ? kAlert : kLine),
            const SizedBox(height: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: titleStyle(15, weight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(state, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: on ? kAlert : kMuted)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
