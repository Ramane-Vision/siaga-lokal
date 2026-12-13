import 'widgets/glossary_panel.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/services.dart';

import '../app_info.dart';
import '../data/repository.dart';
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
import 'motion/motion.dart';
import 'widgets/header_band.dart';
import 'widgets/disclaimer_footer.dart';
import 'widgets/guidance_card.dart';
import 'widgets/risk_card.dart';
import 'card/card_entry.dart';
import 'external/bmkg_section.dart';
import 'external/tsunami_section.dart';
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
import 'widgets/source_stamp.dart';
import 'widgets/status_banner.dart';
import 'widgets/ui_kit.dart';
import 'widgets/emergency_contacts.dart';
import 'widgets/section_title.dart';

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
              leading: const Icon(LucideIcons.locateFixed, color: kInk),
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
                  leading: const Icon(LucideIcons.bookmark, color: kInk),
                  title: Text(_places[i].name),
                  trailing: IconButton(
                    tooltip: 'Hapus ${_places[i].name}',
                    icon: const Icon(LucideIcons.x),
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
                leading: const Icon(LucideIcons.mapPin, color: kInk),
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
    final size = MediaQuery.sizeOf(context);
    // Menu samping untuk layar lebar (tablet landscape, laptop) dan HP landscape, yang tingginya sempit.
    final useRail = size.width >= 840 || (size.width > size.height && size.width >= 600 && size.height < 520);
    final twoCol = size.width >= kTwoColumnFrom;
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
        ..._homeHead(now),
        if (ready && p != null && widget.external != null)
          WeatherSection(repository: widget.external!, lat: p.lat, lng: p.lng, now: now),
        if (ready && p != null && widget.external != null)
          GeofenceSection(repository: widget.external!, lat: p.lat, lng: p.lng, followGps: p.name == 'Lokasi saya', now: now),
        const Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: GlossaryPanel()),
      ],
      // Peta
      [
        _topBar(false),
        needLocation('peta zona'),
      ],
      // Kejadian
      [
        _topBar(false, title: 'Kejadian geologi'),
        () {
          final status = <Widget>[
            if (notificationsSupported) const Cell(padding: EdgeInsets.symmetric(vertical: 4), child: NotificationTile()),
            VolcanoStatusSection(repository: c.repository, store: widget.store, place: c.place),
          ];
          final quakes = <Widget>[
            if (widget.external != null) BmkgSection(repository: widget.external!, now: now),
            if (widget.external != null) TsunamiSection(repository: widget.external!, now: now),
          ];
          final feed = <Widget>[if (widget.latest != null) _latest(now)];
          // Dua kolom: umpan kejadian yang panjang di kanan; status dan gempa di kiri supaya tinggi kolom seimbang.
          if (twoCol) return _lift(_twoColumns([...status, ...quakes], feed));
          return _lift(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...status, ...feed, ...quakes]));
        }(),
      ],
      // Siaga
      [
        _topBar(false, title: ready && p != null ? 'Rekomendasi resmi MAGMA' : 'Panduan siaga'),
        if (ready && p != null)
          _lift(Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GuidanceCard(isMock: c.repository.isMock, latest: widget.latest, now: now, left: false),
              SafePointsSection(lat: p.lat, lng: p.lng, repository: widget.safePoints, store: widget.store, clock: widget.clock, showMap: widget.showMap),
              CardEntry(place: p, envelope: c.envelope!),
              const EmergencyContacts(),
            ],
          ))
        else
          needLocation('panduan dan titik kumpul'),
      ],
    ].indexed.map<Widget>((entry) {
      final (index, items) = entry;
      // Peta mengisi seluruh layar, jadi tidak ikut digulir.
      if (index == 1 && ready && p != null && widget.showMap) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _topBar(useRail, full: true),
            Expanded(
              child: _MapEdge(
                show: useRail,
                child: MapScreen(
                lat: p.lat,
                lng: p.lng,
                placeName: p.name,
                repository: widget.external,
                volcanoDistances: c.repository is VolcanoDistanceSource ? c.repository as VolcanoDistanceSource : null,
                safePoints: widget.safePoints,
                store: widget.store,
                clock: widget.clock,
                onOpenSiaga: () => setState(() => _tab = 3),
              ),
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
            children: [
              // Pita header selebar layar (membatasi isinya sendiri); isi lain dibatasi lebarnya.
              if (twoCol && index == 0 && items.length > 2) ...[
                items[0],
                _centered(_twoColumns([items[1]], items.sublist(2))),
              ] else
                for (final w in items) w is HeaderBand ? w : _centered(w),
              _centered(const DisclaimerFooter()),
              // Ruang untuk menu bawah yang melayang (padding bawah sudah memuat tinggi menu).
              SizedBox(height: 12 + MediaQuery.paddingOf(context).bottom),
            ],
          ),
        ),
      );
    }).toList();

    final content = AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: SafeArea(
          bottom: false,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: useRail ? const WideBackdrop() : const MapPaper()),
              Positioned(
                top: -MediaQuery.paddingOf(context).top,
                left: 0,
                right: 0,
                height: MediaQuery.paddingOf(context).top,
                child: const ColoredBox(color: kDeep),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: reduceMotion(context)
                      ? child
                      : SlideTransition(position: Tween(begin: const Offset(0, 0.025), end: Offset.zero).animate(anim), child: child),
                ),
                child: KeyedSubtree(key: ValueKey(_tab), child: SizedBox.expand(child: pages[_tab])),
              ),
            ],
          ),
        ),
    );
    void select(int i) {
      HapticFeedback.selectionClick();
      setState(() => _tab = i);
    }

    final scaffold = Scaffold(
      backgroundColor: kCanvas,
      extendBody: true, // isi sampai ke bawah, menu bawah melayang di atasnya
      body: useRail
          ? Row(children: [_SideRail(tabs: _tabs, selected: _tab, onSelected: select), Expanded(child: ClipRect(child: content))]) // ClipRect: hiasan latar tidak boleh meluber ke menu samping
          : content,
      bottomNavigationBar: useRail ? null : _FloatingNav(tabs: _tabs, selected: _tab, onSelected: select),
    );
    final shell = GeofenceWatcher(
      repository: widget.external,
      gps: p != null && p.name == 'Lokasi saya' ? (lat: p.lat, lng: p.lng) : null,
      child: scaffold,
    );
    // Pintasan keyboard untuk laptop: angka 1 sampai 4 berpindah antar tab.
    const keys = [LogicalKeyboardKey.digit1, LogicalKeyboardKey.digit2, LogicalKeyboardKey.digit3, LogicalKeyboardKey.digit4];
    return CallbackShortcuts(
      bindings: {for (final (i, k) in keys.indexed) SingleActivator(k): () => select(i)},
      child: Focus(autofocus: true, child: shell),
    );
  }

  Widget _centered(Widget child) => Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: contentMaxFor(MediaQuery.sizeOf(context).width)), child: child),
      );

  /// Dua kolom untuk layar lebar: kolom kiri lebih lebar, kolom kanan untuk pelengkap.
  Widget _twoColumns(List<Widget> left, List<Widget> right) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: left)),
          const SizedBox(width: 12),
          Expanded(flex: 2, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: right)),
        ],
      );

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
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kLine),
        ),
        foregroundDecoration: present.isEmpty
            ? null
            : const BoxDecoration(
                borderRadius: BorderRadius.all(Radius.circular(20)),
                gradient: LinearGradient(colors: [kAlert, kAlert, Color(0x00C2410C)], stops: [0, 0.012, 0.012]),
              ),
        child: CustomPaint(
          painter: const TopographicContourPainter(),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Eyebrow('Zona di lokasi Anda', color: kTeal, weight: FontWeight.w500),
                      const SizedBox(height: 8),
                      // Nama lokasi pilihan sudah tampil di pil kepala, jadi tidak diulang di sini.
                      if (env == null || !named) Semantics(header: true, child: Text(title, style: headlineStyle(30))),
                      if (sub != null) ...[
                        const SizedBox(height: 4),
                        Text(sub, style: titleStyle(16, color: kMuted)),
                      ],
                    ],
                  ),
                ),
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
                  FilledButton.icon(onPressed: _useGps, icon: const Icon(LucideIcons.locateFixed, size: 18), label: const Text('Gunakan lokasi saya')),
                  OutlinedButton(onPressed: _pickManual, child: const Text('Pilih dari daftar')),
                ],
              ),
            ] else ...[
            const SizedBox(height: 16),
            _hazardTiles(env),
            ],
          ],
        ),
        ),
      ),
    );
  }

  // ---------- Bilah atas ----------

  /// Naik sedikit menimpa kepala gelap.
  /// Ponsel: kartu terangkat menimpa pita header. Layar lebar: blok datar tanpa latar, jadi tidak diangkat
  /// (kalau diangkat, garis tepi dan batang aksennya menimpa gambar header).
  Widget _lift(Widget child) => MediaQuery.sizeOf(context).width >= kWide ? child : Transform.translate(offset: const Offset(0, -20), child: child);

  /// Kepala Beranda: pita gelap dengan pilihan lokasi, lalu kartu jawaban yang menimpanya.
  List<Widget> _homeHead(DateTime now) {
    final env = c.status == LoadStatus.ready ? c.envelope : null;
    final g = gutterFor(MediaQuery.sizeOf(context).width);
    final named = c.place != null && c.place!.name != kGpsPlaceName;
    return [
      HeaderBand(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _topBar(false, band: false),
            Padding(
              padding: EdgeInsets.fromLTRB(g, 0, g, 40),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  _placePill(expand: false, onDark: true),
                  if (env != null) _ageChip(env.meta.isStale(now), relativeAge(now, env.meta.fetchedAt)),
                  if (env != null && widget.external != null)
                    WeatherBadge(repository: widget.external!, lat: c.place!.lat, lng: c.place!.lng, now: now, compact: true),
                ],
              ),
            ),
          ],
        ),
      ),
      _lift(Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...StatusBanner.forData(isMock: c.repository.isMock, usingCache: c.usingCache, meta: c.envelope?.meta, now: now),
          if (env == null) ...[
            _statusCard(now),
            _body(now),
          ] else
            RiskCard(
              envelope: env,
              now: now,
              region: named ? null : 'Wilayah menurut MAGMA: ${env.data.kabKota}, ${env.data.provinsi}',
              tiles: _hazardTiles(env),
            ),
          if (_locationError != null && env != null)
            Cell(child: Text(_locationError!, style: const TextStyle(color: kAlert, fontWeight: FontWeight.w600, height: 1.4))),
        ],
      )),
    ];
  }

  /// Zona MAGMA satu jenis bahaya, dengan teks resmi utuh.
  void _showHazard(String label, RiskEnvelope env, HazardKind kind) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label, style: headlineStyle(28)),
            for (final z in env.data.recordedZones.where((z) => z.kind == kind)) ...[
              const SizedBox(height: 16),
              Text(z.title, style: titleStyle(17, weight: FontWeight.w700)),
              if (z.level != null) ...[const SizedBox(height: 8), Align(alignment: Alignment.centerLeft, child: LevelTag(z.level!))],
              if ((z.detail ?? '').isNotEmpty) ...[const SizedBox(height: 8), Text(z.detail!, style: Theme.of(context).textTheme.bodyMedium)],
            ],
            const SizedBox(height: 20),
            SourceStamp(meta: env.meta, now: widget.clock()),
          ],
        ),
      ),
    );
  }

  Widget _hazardTiles(RiskEnvelope? env) {
    final present = {for (final z in env?.data.zones ?? const <HazardZone>[]) if (!z.modelOverlay) z.kind};
    final loading = c.status == LoadStatus.loading;
    return LayoutBuilder(builder: (context, box) {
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
              child: Pressable(child: _HazardTile(
                icon: k.$3,
                label: k.$2,
                state: env == null ? (loading ? 'Memuat' : '') : (present.contains(k.$1) ? 'Tercatat' : 'Tidak tercatat'),
                on: env != null && present.contains(k.$1),
                onTap: env != null && present.contains(k.$1) ? () => _showHazard(k.$2, env, k.$1) : null,
              )),
            ),
        ],
      );
    });
  }

  Widget _ageChip(bool stale, String age) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: ShapeDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          shape: StadiumBorder(side: BorderSide(color: Colors.white.withValues(alpha: 0.18))),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(shape: BoxShape.circle, color: stale ? const Color(0xFFFF9B6A) : const Color(0xFF5EEAD4)),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '${c.repository.isMock ? 'DATA TIRUAN' : (stale ? 'DATA LAMA' : 'DATA TERKINI')} · ${age.toUpperCase()}',
                style: eyebrowStyle(color: Colors.white, weight: FontWeight.w600, size: 10),
              ),
            ),
          ],
        ),
      );

  /// Kepala tab Peta di layar lebar: nama aplikasi, lalu judul halaman, supaya pitanya tidak kosong.
  Widget _mapTitle() => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(kAppName, maxLines: 1, overflow: TextOverflow.ellipsis, style: headlineStyle(22, color: Colors.white))),
          Container(width: 1, height: 28, margin: const EdgeInsets.symmetric(horizontal: 18), color: Colors.white.withValues(alpha: 0.28)),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Peta bahaya', maxLines: 1, overflow: TextOverflow.ellipsis, style: titleStyle(16, color: Colors.white, weight: FontWeight.w700)),
                Text('Gempa, gunung api, dan gerakan tanah', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.82))),
              ],
            ),
          ),
        ],
      );

  Widget _topBar(bool wide, {String? title, bool band = true, bool full = false}) {
    final g = gutterFor(MediaQuery.sizeOf(context).width);
    final place = c.place;
    final iconStyle = IconButton.styleFrom(
      foregroundColor: Colors.white,
      disabledForegroundColor: Colors.white38,
      backgroundColor: Colors.white.withValues(alpha: 0.1),
      disabledBackgroundColor: Colors.white.withValues(alpha: 0.05),
      side: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
    );
    final bar = SizedBox(
      height: 68,
      child: Padding(
        padding: EdgeInsets.only(left: g, right: g - 8),
        child: Row(
          children: [
            // Logo tidak diubah; alas putih supaya tetap terlihat di latar gelap.
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
              child: const LogoMark(),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  header: true,
                  child: wide && full && MediaQuery.sizeOf(context).width >= 1000 ? _mapTitle() : Text(
                    kAppName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: headlineStyle(22, color: Colors.white),
                  ),
                ),
              ),
            ),
            if (wide) ConstrainedBox(constraints: const BoxConstraints(maxWidth: 340), child: _placePill(expand: false)),
            const SizedBox(width: 4),
            IconButton(
              onPressed: place == null ? null : () => c.load(place),
              tooltip: 'Muat ulang data',
              style: iconStyle,
              icon: const Icon(LucideIcons.refreshCw),
            ),
            if (_canSave) const SizedBox(width: 6),
            if (_canSave)
              IconButton(
                onPressed: _savePlace,
                tooltip: 'Simpan lokasi',
                style: iconStyle,
                icon: const Icon(LucideIcons.bookmarkPlus),
              ),
          ],
        ),
      ),
    );
    if (!band) return bar;
    return HeaderBand(
      full: full,
      child: title == null
          ? bar
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar,
                Padding(
                  padding: EdgeInsets.fromLTRB(g, 0, g, 40),
                  child: Semantics(header: true, child: Text(title, style: headlineStyle(30, color: Colors.white))),
                ),
              ],
            ),
    );
  }

  Widget _placePill({required bool expand, bool onDark = false}) {
    final fg = onDark ? Colors.white : kInk;
    final label = c.place?.name ?? 'Pilih lokasi';
    return Semantics(
      button: true,
      label: 'Lokasi: $label. Ketuk untuk mengganti lokasi',
      excludeSemantics: true,
      child: Material(
        color: onDark ? Colors.white.withValues(alpha: 0.12) : Colors.white,
        shape: StadiumBorder(side: BorderSide(color: onDark ? Colors.white.withValues(alpha: 0.24) : const Color(0xFFD4D4D8))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: _pickManual,
          child: Container(
            height: onDark ? 48 : 52,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              children: [
                _locating
                    ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
                    : Icon(LucideIcons.mapPin, size: 20, color: fg),
                const SizedBox(width: 10),
                // Saat melebar, teks mengambil seluruh sisa ruang (Spacer membagi dua dan memotong nama di layar sempit).
                Flexible(
                  fit: expand ? FlexFit.tight : FlexFit.loose,
                  child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: fg)),
                ),
                if (!expand) const SizedBox(width: 8),
                Icon(LucideIcons.chevronDown, size: 20, color: onDark ? Colors.white70 : kMuted),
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
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
              child: const SectionTitle(icon: LucideIcons.radioTower, title: 'Baru terjadi', subtitle: 'Letusan, gempa, dan gerakan tanah terbaru langsung dari MAGMA.', color: kAlert),
            ),
            LatestCard(events: l.events!, now: now, usingCache: l.usingCache),
          ],
        );
    }
    return Cell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(icon: LucideIcons.radioTower, title: 'Baru terjadi', subtitle: 'Letusan, gempa, dan gerakan tanah terbaru langsung dari MAGMA.', color: kAlert),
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
        return const SizedBox.shrink();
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
        return const SizedBox.shrink();
    }
  }
}

/// Navigasi bawah berbentuk pil melayang; tab terpilih berlatar gelap.
class _FloatingNav extends StatelessWidget {
  const _FloatingNav({required this.tabs, required this.selected, required this.onSelected});

  final List<(IconData, IconData, String)> tabs;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => ColoredBox(
        // Transparan: isi halaman terlihat di sekitar pil menu (Scaffold.extendBody), bukan pita krem.
        color: Colors.transparent,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
            child: Material(
              color: Colors.white,
              elevation: 6,
              shadowColor: const Color(0x55141413),
              shape: const StadiumBorder(side: BorderSide(color: kLine)),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Row(
                  children: [
                    for (final (i, tab) in tabs.indexed)
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: i == selected,
                          child: AnimatedContainer(
                            duration: reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                            decoration: ShapeDecoration(color: i == selected ? kInk : kInk.withValues(alpha: 0), shape: const StadiumBorder()),
                            child: Material(
                            type: MaterialType.transparency,
                            child: InkWell(
                              customBorder: const StadiumBorder(),
                              onTap: () => onSelected(i),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(minHeight: 52),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AnimatedScale(
                                      scale: i == selected ? 1.15 : 1,
                                      duration: reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 260),
                                      curve: Curves.easeOutBack,
                                      child: Icon(i == selected ? tab.$2 : tab.$1, size: 22, color: i == selected ? Colors.white : kMuted),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      tab.$3,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: i == selected ? FontWeight.w700 : FontWeight.w500,
                                        color: i == selected ? Colors.white : kMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _HazardTile extends StatelessWidget {
  const _HazardTile({required this.icon, required this.label, required this.state, required this.on, this.onTap});
  final VoidCallback? onTap;
  final IconData icon;
  final String label;
  final String state;
  final bool on;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: $state',
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child: Material(
        color: on ? Colors.white : kSoft,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: on ? const Color(0xFFF2C9B5) : kLine)),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            if (on) const Positioned(left: 0, top: 0, bottom: 0, width: 4, child: ColoredBox(color: kAlert)),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CivicIconBadge(icon: icon, color: on ? kAlert : kMuted, border: on ? kAlert : kLine),
                  const SizedBox(height: 14),
                  Text(label, style: titleStyle(15, weight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(state, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: on ? kAlert : kMuted)),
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

/// Menu samping untuk layar lebar: ikon dan nama tab ditumpuk, tab terpilih berlatar gelap.
class _SideRail extends StatelessWidget {
  const _SideRail({required this.tabs, required this.selected, required this.onSelected});

  final List<(IconData, IconData, String)> tabs;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        child: Container(
          width: 96,
          decoration: const BoxDecoration(border: Border(right: BorderSide(color: kLine))),
          child: SafeArea(
            right: false,
            child: Column(
              children: [
                const SizedBox(height: 18),
                for (final (i, tab) in tabs.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: Semantics(
                      button: true,
                      selected: i == selected,
                      label: '${tab.$3}, tombol ${i + 1}',
                      excludeSemantics: true,
                      child: Tooltip(
                        message: '${tab.$3} (${i + 1})',
                        child: Material(
                          color: i == selected ? kInk : Colors.transparent,
                          borderRadius: BorderRadius.circular(18),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => onSelected(i),
                            child: SizedBox(
                              height: 68,
                              width: double.infinity,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(i == selected ? tab.$2 : tab.$1, size: 24, color: i == selected ? Colors.white : kMuted),
                                  const SizedBox(height: 4),
                                  Text(
                                    tab.$3,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: i == selected ? FontWeight.w700 : FontWeight.w500,
                                      color: i == selected ? Colors.white : kMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}

/// Bayangan halus di tepi atas peta supaya kepala halaman menyatu dengan peta, bukan terpotong garis keras.
class _MapEdge extends StatelessWidget {
  const _MapEdge({required this.show, required this.child});

  final bool show;
  final Widget child;

  @override
  Widget build(BuildContext context) => !show
      ? child
      : Stack(
          children: [
            Positioned.fill(child: child),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 18,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [kDeep.withValues(alpha: 0.34), kDeep.withValues(alpha: 0)]),
                  ),
                ),
              ),
            ),
          ],
        );
}
