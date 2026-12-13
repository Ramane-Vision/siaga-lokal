import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/external_repository.dart';
import '../../data/repository.dart';
import '../../data/local_store.dart';
import '../../data/map_layers.dart';
import '../../data/safe_points_repository.dart';
import '../../models/envelope.dart';
import '../../models/external.dart';
import '../../models/geofence.dart';
import '../../models/safe_point.dart';
import '../../state/risk_controller.dart' show LoadStatus;
import '../../state/safe_points_controller.dart';
import '../../util/time_format.dart';
import '../safe_points/safe_points_format.dart';
import '../safe_points/safe_points_page.dart';
import '../theme.dart';
import '../widgets/disclaimer_footer.dart';
import '../widgets/map_card.dart';
import '../widgets/source_stamp.dart';
import '../widgets/ui_kit.dart';

const _levelName = ['', 'Normal', 'Waspada', 'Siaga', 'Awas'];
const _roman = ['', 'I', 'II', 'III', 'IV'];
const _notEvacuation = 'Data OpenStreetMap, bukan rekomendasi evakuasi resmi.';
const _circleNote = 'Lingkaran: jarak terjauh menurut rekomendasi MAGMA. Di luar lingkaran bukan berarti aman.';

String _km(double km) => '${km.toStringAsFixed(1).replaceAll('.', ',')} km';

/// Tab Peta: peta layar penuh dengan panel tarik berisi gunung api dan titik kumpul.
class MapScreen extends StatefulWidget {
  const MapScreen({
    super.key,
    required this.lat,
    required this.lng,
    required this.placeName,
    this.repository,
    this.volcanoDistances,
    this.safePoints,
    this.store,
    this.clock = DateTime.now,
    this.opener = openExternally,
    this.onOpenSiaga,
  });

  final double lat;
  final double lng;
  final String placeName;
  final ExternalRepository? repository;
  final VolcanoDistanceSource? volcanoDistances;
  final SafePointsRepository? safePoints;
  final LocalStore? store;
  final DateTime Function() clock;
  final UrlOpener opener;
  final VoidCallback? onOpenSiaga;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _map = MapController();
  final _sheet = DraggableScrollableController();
  late Future<Envelope<List<VolcanoZone>>>? _zones = widget.repository?.fetchZones(widget.lat, widget.lng);
  late Future<Envelope<BmkgQuakes>>? _quakes = widget.repository?.fetchQuakes();
  late Future<Envelope<Map<String, VolcanoDistance>>>? _nearby = widget.volcanoDistances?.fetchVolcanoDistances(widget.lat, widget.lng);
  SafePointsController? _points;
  double _collapsed = 0.18;
  bool _side = false; // layar lebar: panel di samping peta, bukan lembar geser di bawah

  @override
  void initState() {
    super.initState();
    final repo = widget.safePoints;
    if (repo != null) _points = SafePointsController(repository: repo, store: widget.store)..load(widget.lat, widget.lng);
  }

  @override
  void didUpdateWidget(MapScreen old) {
    super.didUpdateWidget(old);
    if (old.lat != widget.lat || old.lng != widget.lng) {
      _zones = widget.repository?.fetchZones(widget.lat, widget.lng);
      _nearby = widget.volcanoDistances?.fetchVolcanoDistances(widget.lat, widget.lng);
      _points?.load(widget.lat, widget.lng);
    }
  }

  @override
  void dispose() {
    _points?.dispose();
    _sheet.dispose();
    super.dispose();
  }

  void _focus(LatLng target, double zoom) {
    _map.move(target, zoom);
    if (_sheet.isAttached && _sheet.size > _collapsed) _setSheet(_collapsed);
  }

  void _setSheet(double size) => _sheet.animateTo(size, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) => FutureBuilder<Envelope<BmkgQuakes>>(
        future: _quakes,
        builder: (context, quakeSnap) => FutureBuilder<Envelope<Map<String, VolcanoDistance>>>(
          future: _nearby,
          builder: (context, nearbySnap) => FutureBuilder<Envelope<List<VolcanoZone>>>(
            future: _zones,
            builder: (context, snap) => ListenableBuilder(
              listenable: _points ?? const AlwaysStoppedAnimation<double>(0),
              builder: (context, _) => LayoutBuilder(
                builder: (context, box) => _body(context, box, snap, nearbySnap.data?.data, quakeSnap),
              ),
            ),
          ),
        ),
      );

  Widget _body(BuildContext context, BoxConstraints box, AsyncSnapshot<Envelope<List<VolcanoZone>>> snap,
      Map<String, VolcanoDistance>? nearby, AsyncSnapshot<Envelope<BmkgQuakes>> quakeSnap) {
    final env = snap.connectionState == ConnectionState.done ? snap.data : null;
    final zones = [...?env?.data]
      ..sort((a, b) => a.distanceKm(widget.lat, widget.lng).compareTo(b.distanceKm(widget.lat, widget.lng)));
    final points = _points?.points ?? const <SafePoint>[];
    final bmkgEvents = quakeSnap.data?.data.mapEvents ?? const <BmkgQuake>[];
    final tsunamiReports = bmkgEvents.where((q) => q.hasTsunamiPotential).length;
    // Posisi tutup panel dibuat rendah (hanya pegangan dan judul) supaya peta hampir memenuhi layar;
    // isinya ditarik ke atas. Sebelumnya 250 dp (sekitar 30% layar ponsel) dan peta terasa kekecilan.
    final inset = MediaQuery.paddingOf(context).bottom; // tinggi menu bawah yang melayang + tepi layar
    _collapsed = ((62 + inset) / box.maxHeight).clamp(0.08, 0.5);
    final point = LatLng(widget.lat, widget.lng);
    // Panel di samping peta: layar lebar, atau HP landscape (lebar jauh melebihi tinggi), supaya peta tidak tinggal sepotong.
    _side = (box.maxWidth >= kWide && box.maxHeight >= 480) || (box.maxWidth >= 560 && box.maxWidth > box.maxHeight * 1.3);

    final mapLayer = Stack(
            children: [
              Positioned.fill(
                child: MapCard(
                  lat: widget.lat,
                  lng: widget.lng,
                  clock: widget.clock,
                  fill: true,
                  controller: _map,
                  initialCenter: const LatLng(-2.5, 118),
                  initialZoom: _nationalZoom(box),
                  zones: zones,
                  otherPeaks: [
                    for (final d in nearby?.values ?? const <VolcanoDistance>[])
                      if (d.lat != null && d.lng != null && d.nama != null && d.km <= 100 && !zones.any((z) => z.nama.toLowerCase() == d.nama!.toLowerCase())) d,
                  ],
                  onZoneTap: (z) => _zoneSheet(z, env!.meta),
                  markers: [
                    for (final q in bmkgEvents) _quakeMarker(q, quakeSnap.data!.meta),
                    for (final p in points) _pointMarker(p),
                  ],
                ),
              ),
              // Lompat cepat: puncak sering puluhan kilometer dari titik pengguna.
              Positioned(
                top: kShowMagmaLayers ? 64 : 8,
                left: 12,
                right: 64,
                // Satu baris yang bisa digeser: label tetap utuh di layar sempit tanpa menutup peta bertingkat-tingkat.
                child: Align(
                  alignment: Alignment.topLeft,
                  child: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false, dragDevices: PointerDeviceKind.values.toSet()),
                    child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _pill(LucideIcons.locateFixed, widget.placeName.split(',').first, () => _focus(point, 13), maxLabel: 160),
                      if (widget.repository != null) ...[
                        const SizedBox(width: 8),
                        _pill(
                            tsunamiReports > 0 ? LucideIcons.waves : LucideIcons.activity,
                            quakeSnap.connectionState != ConnectionState.done
                                ? 'BMKG · memuat'
                                : quakeSnap.hasError
                                    ? 'BMKG · tidak tersedia'
                                    : 'BMKG · ${bmkgEvents.length} gempa',
                            () => _setSheet(0.7),
                            maxLabel: 160,
                          ),
                      ],
                      if (zones.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _pill(LucideIcons.mountain, 'Puncak ${zones.first.nama}', () => _focus(zones.first.puncak, 12), maxLabel: 200),
                      ],
                    ],
                  ),
                  ),
                  ),
                ),
              ),
            ],
          );

    if (_side) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: mapLayer),
          Material(
            color: Colors.white,
            child: Container(
              width: box.maxWidth >= kWide ? 400 : 320,
              decoration: const BoxDecoration(border: Border(left: BorderSide(color: kLine))),
              child: SingleChildScrollView(padding: const EdgeInsets.only(top: 12), child: _panel(context, snap, env, zones, points, quakeSnap)),
            ),
          ),
        ],
      );
    }

    return Stack(
      children: [
        // Peta berhenti tepat di atas panel (tidak tertutup, atribusi tetap terlihat); panel dibuat rendah.
        Positioned(top: 0, left: 0, right: 0, bottom: box.maxHeight * _collapsed, child: mapLayer),
        DraggableScrollableSheet(
          controller: _sheet,
          initialChildSize: _collapsed,
          minChildSize: _collapsed,
          maxChildSize: 0.92,
          snap: true,
          builder: (context, scroll) => Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Material(
                color: Colors.white,
                elevation: 8,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    SingleChildScrollView(
                      controller: scroll,
                      child: Padding(padding: EdgeInsets.only(bottom: inset), child: _panel(context, snap, env, zones, points, quakeSnap)),
                    ),
                    // Strip tetap di belakang menu bawah yang melayang: isi panel tidak mengintip di sisi pilnya.
                    if (inset > 0) Positioned(left: 0, right: 0, bottom: 0, height: inset, child: const IgnorePointer(child: ColoredBox(color: Colors.white))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Zoom awal agar Indonesia (sekitar 47° bujur, 18° lintang) mengisi area peta, bukan seluruh Asia di layar lebar.
  double _nationalZoom(BoxConstraints box) {
    final w = _side ? box.maxWidth - (box.maxWidth >= kWide ? 400 : 320) : box.maxWidth;
    final h = box.maxHeight * (_side ? 1 : 1 - _collapsed);
    double fit(double px, double degrees) => math.log(px * 360 / (256 * degrees)) / math.ln2;
    return math.min(fit(w, 49), fit(h, 24)).clamp(3.3, 6.0);
  }

  Widget _pill(IconData icon, String label, VoidCallback onTap, {double maxLabel = double.infinity}) => Material(
        color: Colors.white,
        shape: const StadiumBorder(side: BorderSide(color: kLine)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: kInk),
                  const SizedBox(width: 8),
                  Flexible(
                    child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxLabel), child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kInk))),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Marker _pointMarker(SafePoint p) => Marker(
        point: p.position,
        width: 48,
        height: 48,
        child: Semantics(
          button: true,
          label: '${p.name ?? 'Titik kumpul (OpenStreetMap)'}, ${distanceLabel(p.distanceM)}',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _pointSheet(p),
            child: Center(
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: kTeal, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                child: const Icon(LucideIcons.flag, size: 16, color: Colors.white),
              ),
            ),
          ),
        ),
      );

  Widget _panel(BuildContext context, AsyncSnapshot<Envelope<List<VolcanoZone>>> snap, Envelope<List<VolcanoZone>>? env,
      List<VolcanoZone> zones, List<SafePoint> points, AsyncSnapshot<Envelope<BmkgQuakes>> quakeSnap) {
    final t = Theme.of(context).textTheme;
    final muted = t.bodySmall?.copyWith(color: kMuted);
    final now = widget.clock();
    final loading = _zones != null && snap.connectionState != ConnectionState.done;
    final c = _points;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!_side)
          Semantics(
            button: true,
            label: 'Buka atau tutup daftar di bawah peta',
            child: InkWell(
              onTap: () => _setSheet(_sheet.size > _collapsed + 0.05 ? _collapsed : 0.7),
              child: SizedBox(
                height: 28,
                width: double.infinity,
                child: Center(
                  child: Container(width: 40, height: 4, decoration: BoxDecoration(color: kLine, borderRadius: BorderRadius.circular(2))),
                ),
              ),
            ),
          ),
          Text('Di sekitar ${widget.placeName}', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          Text('Kejadian gempa Indonesia', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          if (widget.repository == null)
            Text('Data kejadian BMKG tidak ditampilkan pada mode tiruan.', style: muted)
          else if (quakeSnap.connectionState != ConnectionState.done)
            Text('Memuat data gempa BMKG…', style: muted)
          else if (quakeSnap.hasError || quakeSnap.data == null) ...[
            Text('Data gempa BMKG belum tersedia saat ini.', style: muted),
            TextButton(onPressed: () => setState(() => _quakes = widget.repository?.fetchQuakes()), child: const Text('Coba lagi')),
          ] else ...[
            Builder(builder: (context) {
              final events = quakeSnap.data!.data.mapEvents;
              final tsunamiCount = events.where((q) => q.hasTsunamiPotential).length;
              return Text(
                '${events.length} gempa di peta${tsunamiCount == 0 ? '' : ' · $tsunamiCount laporan menyebut potensi tsunami'}. Angka di penanda adalah magnitudo. Ketuk untuk rincian.',
                style: muted,
              );
            }),
            SourceStamp(meta: quakeSnap.data!.meta, now: now),
          ],
          const SizedBox(height: 14),
          Text('Data lokal · gunung api dan titik kumpul', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (loading)
            Text('Memuat gunung api…', style: muted)
          else if (widget.repository != null && env == null) ...[
            Text('Data gunung api belum tersedia saat ini.', style: muted),
            TextButton(
              onPressed: () => setState(() {
                _zones = widget.repository!.fetchZones(widget.lat, widget.lng);
              }),
              child: const Text('Coba lagi'),
            ),
          ] else if (env != null && zones.isEmpty)
            Text('Tidak ada gunung api berlevel II ke atas dalam 100 km dari titik ini. Ini bukan jaminan keamanan.', style: t.bodyMedium),
          if (c != null && c.status == LoadStatus.error) ...[
            Text(c.error ?? 'Titik kumpul belum bisa dimuat.', style: muted),
            TextButton(onPressed: () => c.load(widget.lat, widget.lng), child: const Text('Coba lagi')),
          ] else if (c != null && c.status == LoadStatus.ready && points.isEmpty)
            Text('Tidak ada titik kumpul tercatat di OpenStreetMap dalam radius ${kSafePointsRadiusM ~/ 1000} km.', style: muted),
          if (zones.isNotEmpty || points.isNotEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (zones.isNotEmpty)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _summary(
                          'Gunung terdekat',
                          '${zones.first.nama} · Level ${_roman[zones.first.level.clamp(1, 4)]}',
                          _km(zones.first.distanceKm(widget.lat, widget.lng)),
                          kAlert,
                          () => _zoneSheet(zones.first, env!.meta),
                        ),
                        if (zones.first.contains(widget.lat, widget.lng))
                          Text('Titik ini di dalam lingkaran', style: muted?.copyWith(color: kAlert, fontWeight: FontWeight.w700)),
                        for (final z in zones.skip(1).take(5))
                          InkWell(
                            onTap: () => _zoneSheet(z, env!.meta),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Text('${z.nama} ${_roman[z.level.clamp(1, 4)]} · ${_km(z.distanceKm(widget.lat, widget.lng))}', style: muted),
                            ),
                          ),
                      ],
                    ),
                  ),
                if (zones.isNotEmpty && points.isNotEmpty) const SizedBox(width: 14),
                if (points.isNotEmpty)
                  Expanded(
                    child: _summary(
                      'Titik kumpul OSM',
                      points.first.name ?? 'Titik terdekat',
                      distanceLabel(points.first.distanceM),
                      kTeal,
                      () => _pointSheet(points.first),
                    ),
                  ),
              ],
            ),
          if (c != null && c.repository.isMock) const Eyebrow('Data tiruan', color: kAlert),
          if (widget.onOpenSiaga != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: kTeal),
                onPressed: widget.onOpenSiaga,
                icon: const Icon(LucideIcons.navigation, size: 18),
                label: const Text('Lihat rute di Siaga'),
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (zones.any((z) => z.radiusKm != null)) ...[Text(_circleNote, style: muted), const SizedBox(height: 6)],
          if (points.isNotEmpty) ...[Text(_notEvacuation, style: muted), const SizedBox(height: 10)],
          if (env != null) SourceStamp(meta: env.meta, now: now),
          const SizedBox(height: 12),
          const DisclaimerFooter(),
        ],
      ),
    );
  }

  Marker _quakeMarker(BmkgQuake quake, Meta meta) {
    final point = LatLng(quake.lat!.toDouble(), quake.lng!.toDouble());
    final tsunami = quake.hasTsunamiPotential;
    return Marker(
      point: point,
      width: 38,
      height: 38,
      child: Tooltip(
        message: '${tsunami ? 'Potensi tsunami · ' : ''}Gempa M ${quake.magnitude ?? '-'}',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => _quakeSheet(quake, meta),
          // Area ketuk 38 dp, lingkaran tampak 28 dp supaya penanda berdekatan masih terbedakan.
          child: Center(
            child: Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: tsunami ? kAlert : kBlue, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
              child: tsunami
                  ? const Icon(LucideIcons.waves, size: 15, color: Colors.white)
                  : Text((quake.magnitude ?? '-').replaceAll('.', ','),
                      textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white)),
            ),
          ),
        ),
      ),
    );
  }

  void _quakeSheet(BmkgQuake quake, Meta meta) => _detail((sheet) {
        final t = Theme.of(sheet).textTheme;
        final when = '${quake.tanggal ?? ''} ${quake.jam ?? ''}'.trim();
        return [
          Text('Gempa M ${quake.magnitude ?? '-'}', style: titleStyle(26)),
          if (when.isNotEmpty) ...[const SizedBox(height: 4), Text(when, style: t.bodySmall?.copyWith(color: kMuted))],
          const SizedBox(height: 12),
          if (quake.wilayah != null) Text(quake.wilayah!, style: t.bodyMedium),
          if (quake.kedalaman != null) Text('Kedalaman ${quake.kedalaman}', style: t.bodyMedium),
          if (quake.potensi != null) ...[
            const SizedBox(height: 6),
            Text('Potensi tsunami menurut BMKG: ${quake.potensi}. Ini mengikuti laporan gempa dan bukan konfirmasi status peringatan yang masih aktif.', style: t.bodyMedium),
          ],
          if (quake.dirasakan != null && quake.dirasakan!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Dirasakan: ${quake.dirasakan}', style: t.bodyMedium),
          ],
          const SizedBox(height: 14),
          SourceStamp(meta: meta, now: widget.clock()),
        ];
      });

  Widget _summary(String label, String name, String distance, Color color, VoidCallback onTap) => Semantics(
        button: true,
        label: '$label: $name, $distance',
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Eyebrow(label, color: kMuted),
              const SizedBox(height: 4),
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: titleStyle(15, weight: FontWeight.w700)),
              Text(distance, style: headlineStyle(26, color: color)),
            ],
          ),
        ),
      );

  Future<void> _detail(List<Widget> Function(BuildContext) children) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: Colors.white,
        builder: (sheet) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: children(sheet)),
          ),
        ),
      );

  void _zoneSheet(VolcanoZone z, Meta meta) => _detail((sheet) {
        final t = Theme.of(sheet).textTheme;
        final level = z.level.clamp(1, 4);
        final radius = z.radiusKm;
        return [
          Text(z.nama, style: titleStyle(28)),
          const SizedBox(height: 4),
          Text('Level ${_roman[level]} (${_levelName[level]})', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Text('Jarak dari ${widget.placeName} ke puncak ${_km(z.distanceKm(widget.lat, widget.lng))}.', style: t.bodyMedium),
          Text(radius == null ? 'Rekomendasi tidak menyebut jarak.' : 'Lingkaran ${_km(radius)}.', style: t.bodyMedium),
          if (z.contains(widget.lat, widget.lng))
            Text('Titik ini DI DALAM lingkaran.', style: t.bodyMedium?.copyWith(color: kAlert, fontWeight: FontWeight.w700)),
          if (z.rekomendasi.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              childrenPadding: const EdgeInsets.only(bottom: 12),
              shape: const Border(),
              title: Text('Rekomendasi MAGMA${z.tanggal == null ? '' : ' (${dateIdFromIso(z.tanggal)})'}',
                  style: t.bodyMedium?.copyWith(color: kBlue, fontWeight: FontWeight.w600)),
              children: [Text(z.rekomendasi, style: t.bodyMedium)],
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(sheet).pop();
              _focus(z.puncak, 12);
            },
            icon: const Icon(LucideIcons.mountain, size: 18),
            label: const Text('Lihat puncak di peta'),
          ),
          const SizedBox(height: 16),
          SourceStamp(meta: meta, now: widget.clock()),
        ];
      });

  void _pointSheet(SafePoint p) => _detail((sheet) {
        final t = Theme.of(sheet).textTheme;
        return [
          Text(p.name ?? 'Titik kumpul (OpenStreetMap)', style: titleStyle(24)),
          const SizedBox(height: 6),
          Text('${kindLabel(p.kind)} · ${distanceLabel(p.distanceM)} garis lurus', style: t.bodyMedium),
          const SizedBox(height: 10),
          Text(
            p.zones.isEmpty
                ? 'Zona MAGMA pada titik: tidak tercatat. Bukan jaminan aman, ikuti arahan petugas.'
                : 'Titik ini berada di zona: ${p.zones.map(zoneText).join('; ')}. Teks dari MAGMA.',
            style: t.bodyMedium,
          ),
          const SizedBox(height: 10),
          Text(_notEvacuation, style: t.bodySmall?.copyWith(color: kMuted)),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => widget.opener(directionsUri(widget.lat, widget.lng, p)),
            icon: const Icon(LucideIcons.navigation, size: 18),
            label: const Text('Buka arah di OpenStreetMap'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () {
              Navigator.of(sheet).pop();
              Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => SafePointsPage(controller: _points!, clock: widget.clock, opener: widget.opener),
              ));
            },
            child: const Text('Lihat daftar dan rute'),
          ),
          const SizedBox(height: 16),
          SourceStamp(meta: _points!.envelope!.meta, now: widget.clock()),
        ];
      });
}
