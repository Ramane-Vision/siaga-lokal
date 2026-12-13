import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb, listEquals;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../config.dart';
import '../../data/map_layers.dart';
import '../../data/repository.dart';
import '../../models/geofence.dart';
import '../../util/tile_probe.dart';
import '../../util/time_format.dart';
import '../motion/motion.dart';
import '../theme.dart';
import 'civic_components.dart';
import 'ui_kit.dart';

/// Peta dasar OpenStreetMap (diizinkan panitia sebagai basemap; atribusi OSM wajib, ODbL)
/// dengan pilihan lapisan MAGMA dan baseline InaRISK BNPB yang sumbernya dibedakan jelas.
class MapCard extends StatefulWidget {
  const MapCard({
    super.key,
    required this.lat,
    required this.lng,
    this.clock = DateTime.now,
    this.top = true,
    this.left = false,
    this.tall = false,
    this.zones = const [],
    this.otherPeaks = const [],
    this.fill = false,
    this.showLayers = kShowMagmaLayers,
    this.controller,
    this.initialCenter,
    this.initialZoom = 11,
    this.markers = const [],
    this.onZoneTap,
    this.savedLayerStatus = fetchSavedLayerStatus,
  });

  /// Peta memenuhi ruang induknya; tombol lapisan dan legenda mengambang di atas peta.
  final bool fill;

  /// Tombol pemilih lapisan WMS.
  final bool showLayers;

  /// Untuk menggerakkan peta dari luar.
  final MapController? controller;

  /// Pusat kamera awal, misalnya tampilan nasional untuk marker kejadian.
  final LatLng? initialCenter;
  final double initialZoom;

  /// Penanda tambahan, mis. titik kumpul.
  final List<Marker> markers;

  /// Bila diisi, puncak gunung tampil sebagai pil nama yang bisa diketuk.
  final ValueChanged<VolcanoZone>? onZoneTap;

  /// Menanyakan ke server apakah lapisan MAGMA ini baru saja dilayani dari ubin tersimpan (dan kapan diambil).
  /// Dapat diganti untuk pengujian.
  final Future<DateTime?> Function(String wmsLayer) savedLayerStatus;

  final double lat;
  final double lng;
  final DateTime Function() clock;
  final bool top;
  final bool left;

  /// Lingkaran bahaya gunung api di sekitar titik.
  final List<VolcanoZone> zones;

  /// Gunung lain dalam 100 km (mis. level Normal) yang hanya diberi garis jarak, tanpa lingkaran bahaya.
  final List<VolcanoDistance> otherPeaks;

  /// Tinggi lebih besar untuk tab Peta, tempat peta adalah isi utama.
  final bool tall;

  @override
  State<MapCard> createState() => _MapCardState();
}

/// Waktu ambil ubin tersimpan bila lapisan MAGMA [wmsLayer] baru saja dilayani dari simpanan server karena MAGMA
/// tidak menjawab; null bila tidak (atau server tidak terjangkau). Label ini memberi tahu pengguna bahwa peta bukan data terkini.
Future<DateTime?> fetchSavedLayerStatus(String wmsLayer) async {
  if (kApiBase.isEmpty) return null;
  try {
    final uri = Uri.parse('$kApiBase/api/map-layer/saved-status').replace(queryParameters: {'layer': wmsLayer});
    final res = await http.get(uri).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) return null;
    final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (json['saved'] != true || json['fetched_at'] is! String) return null;
    return DateTime.parse(json['fetched_at'] as String).toLocal();
  } catch (_) {
    return null;
  }
}

/// Penyedia ubin yang melapor saat satu ubin berhasil termuat, agar kita tahu lapisan benar-benar tergambar.
class _ProbeTileProvider extends NetworkTileProvider {
  _ProbeTileProvider(this.onTile);

  /// Dipanggil tiap ubin termuat; [hasData] false bila ubinnya transparan penuh.
  final void Function(bool hasData) onTile;

  @override
  ImageProvider getImageWithCancelLoadingSupport(TileCoordinates coordinates, TileLayer options, Future<void> cancelLoading) {
    final image = super.getImageWithCancelLoadingSupport(coordinates, options, cancelLoading);
    image.resolve(ImageConfiguration.empty).addListener(ImageStreamListener((info, _) {
      info.image.toByteData().then(
            (bytes) => onTile(bytes == null || rgbaHasVisiblePixels(bytes.buffer.asUint8List())),
            onError: (_) => onTile(true),
          );
    }, onError: (_, _) {}));
    return image;
  }

  @override
  String getTileUrl(TileCoordinates coordinates, TileLayer options) {
    final service = options.additionalOptions['inariskService'];
    if (service != null) {
      return inaRiskProxyTileUrl(service, coordinates.z, coordinates.x, coordinates.y) ??
          inaRiskTileUrl(service, coordinates.z, coordinates.x, coordinates.y, tileSize: options.tileDimension);
    }
    return super.getTileUrl(coordinates, options);
  }

  /// Bila cache backend tidak menjawab, coba langsung ke BNPB.
  @override
  String? getTileFallbackUrl(TileCoordinates coordinates, TileLayer options) {
    final service = options.additionalOptions['inariskService'];
    if (service != null && inaRiskProxyTileUrl(service, coordinates.z, coordinates.x, coordinates.y) != null) {
      return inaRiskTileUrl(service, coordinates.z, coordinates.x, coordinates.y, tileSize: options.tileDimension);
    }
    final wms = options.wmsOptions;
    if (!kIsWeb && wms != null && kApiBase.isNotEmpty) {
      return WMSTileLayerOptions(baseUrl: '$kWmsDirectUrl?', layers: wms.layers).getUrl(coordinates, options.tileDimension, options.resolvedRetinaMode != RetinaMode.disabled);
    }
    return super.getTileFallbackUrl(coordinates, options);
  }
}

/// Pesan saat semua ubin lapisan yang termuat transparan: dibedakan dari lapisan yang gagal dimuat.
String emptyLayerMessage(MapLayerDef layer) {
  const volcano = {'inarisk_gunungapi', 'krb_gunungapi', 'zona_rekomendasi'};
  return 'Tidak ada data lapisan ini di bagian peta yang terlihat. '
      '${volcano.contains(layer.id) ? 'Lapisan ini hanya tampil di sekitar gunung api; geser atau perbesar ke sana.' : 'Coba geser atau perbesar peta.'}';
}

/// Batas tunggu sebelum lapisan dianggap belum dapat dimuat (server yang tidak menjawab tidak memicu galat).
const Duration kLayerTimeout = Duration(seconds: 15);

/// Di bawah zoom ini peta memperlihatkan satu pulau atau lebih, sehingga label per gunung saling menutupi.
const double kZoomLabel = 8;

class _ZoomSwitch extends StatelessWidget {
  const _ZoomSwitch({required this.near, this.far});

  final Widget near;
  final Widget? far;

  @override
  Widget build(BuildContext context) => MapCamera.of(context).zoom >= kZoomLabel ? near : far ?? const SizedBox.shrink();
}

class _MapCardState extends State<MapCard> {
  Timer? _layerTimer;
  Timer? _emptyTimer;
  Timer? _savedTimer;
  /// Waktu ambil ubin tersimpan bila lapisan yang tampil dilayani dari simpanan server; null bila segar.
  DateTime? _savedAt;
  final LayerDataProbe _data = LayerDataProbe();
  bool _layerEmpty = false;
  bool _tileLoaded = false;
  late _ProbeTileProvider _probe = _newProbe();

  /// Satu penyedia per lapisan: TileLayer menutup koneksi penyedianya saat dibuang, sehingga penyedia yang dipakai
  /// bersama membuat lapisan kedua dan seterusnya tidak pernah mengambil ubin.
  _ProbeTileProvider _newProbe() {
    late final _ProbeTileProvider probe;
    probe = _ProbeTileProvider((hasData) {
      if (identical(probe, _probe)) _tileOk(hasData); // ubin lapisan sebelumnya yang datang terlambat diabaikan
    });
    return probe;
  }

  MapLayerDef? _layer;
  DateTime? _layerLoadedAt;
  bool _showLegend = false;
  bool _topo = true;
  bool _layerFailed = false;
  /// Lapisan MAGMA terakhir gagal dimuat dan belum ada ubin MAGMA yang berhasil sesudahnya.
  bool _magmaDown = false;
  bool _legendHidden = false;
  late final MapController _mapController = widget.controller ?? MapController();

  void _zoom(double delta) {
    final cam = _mapController.camera;
    _mapController.move(cam.center, (cam.zoom + delta).clamp(3.0, 18.0));
  }

  List<MapLayerDef> get _layers => [...kStaticLayers, forecastLayer(widget.clock())];

  void _scheduleSavedCheck(Duration after) {
    _savedTimer?.cancel();
    final layer = _layer;
    if (layer == null || layer.isInaRisk) return;
    _savedTimer = Timer(after, () async {
      final at = await widget.savedLayerStatus(layer.wmsName);
      if (!mounted || _layer != layer) return;
      if (at != _savedAt) setState(() => _savedAt = at);
    });
  }

  void _tileOk(bool hasData) {
    if (!mounted) return;
    _scheduleSavedCheck(const Duration(seconds: 2));
    _data.record(hasData);
    if (hasData) {
      if (_layerEmpty) setState(() => _layerEmpty = false);
    } else {
      // Ubin tiba satu per satu; tunggu sebentar sebelum menyimpulkan semuanya kosong.
      _emptyTimer?.cancel();
      _emptyTimer = Timer(const Duration(milliseconds: 1500), () {
        if (mounted && _data.looksEmpty && !_layerEmpty) setState(() => _layerEmpty = true);
      });
    }
    final first = !_tileLoaded;
    _tileLoaded = true;
    _layerTimer?.cancel();
    if ((_layerFailed || first || _magmaDown) && mounted) {
      setState(() {
        _layerFailed = false;
        if (!(_layer?.isInaRisk ?? true)) _magmaDown = false;
      });
    }
  }

  @override
  void didUpdateWidget(MapCard old) {
    super.didUpdateWidget(old);
    // Lokasi baru membangun ulang seluruh peta, jadi penyedia lama ikut ditutup.
    if (old.lat != widget.lat || old.lng != widget.lng) _probe = _newProbe();
  }

  @override
  void dispose() {
    _layerTimer?.cancel();
    _emptyTimer?.cancel();
    _savedTimer?.cancel();
    super.dispose();
  }

  void _select(MapLayerDef? l) {
    _layerTimer?.cancel();
    _emptyTimer?.cancel();
    _data.reset();
    _layerEmpty = false;
    _tileLoaded = false;
    if (l != null) {
      _layerTimer = Timer(kLayerTimeout, () {
        if (mounted && !_tileLoaded) {
          setState(() {
            _layerFailed = true;
            if (!l.isInaRisk) _magmaDown = true;
          });
        }
      });
    }
    setState(() {
      _probe = _newProbe();
      _layer = l;
      _layerLoadedAt = l == null ? null : widget.clock();
      _showLegend = false;
      _layerFailed = false;
      _legendHidden = false;
      _savedAt = null;
    });
    _scheduleSavedCheck(const Duration(seconds: 3));
  }

  void _tileFailed() {
    if (_layerFailed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _layerFailed = true;
        if (!(_layer?.isInaRisk ?? true)) _magmaDown = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final point = LatLng(widget.lat, widget.lng);
    final layer = _layer;
    final wide = MediaQuery.sizeOf(context).width >= kWide;
    final g = gutterFor(MediaQuery.sizeOf(context).width);
    final map = Semantics(
                    label: 'Peta lokasi terpilih',
                    child: FlutterMap(
                      key: ValueKey('${widget.lat},${widget.lng}'),
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: widget.initialCenter ?? point,
                        initialZoom: widget.initialZoom,
                        // Warna netral bila ubin belum termuat atau sedang offline.
                        backgroundColor: const Color(0xFFEFECE6),
                        interactionOptions: InteractionOptions(
                          // Di layar sentuh, geser satu jari dimatikan agar halaman tetap bisa digulir lewat peta.
                          // Di desktop (mouse) semua gerakan dibolehkan.
                          flags: (wide || widget.tall || widget.fill)
                              ? InteractiveFlag.all & ~InteractiveFlag.rotate
                              : InteractiveFlag.pinchZoom | InteractiveFlag.pinchMove | InteractiveFlag.doubleTapZoom,
                        ),
                      ),
                      children: [
                        TileLayer(
                          key: ValueKey(_topo),
                          urlTemplate: _topo ? 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png' : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          subdomains: _topo ? const ['a', 'b', 'c'] : const [],
                          userAgentPackageName: 'id.siagalokal.siaga_lokal',
                          maxNativeZoom: _topo ? 17 : 19,
                        ),
                        if (layer != null)
                          Opacity(
                            opacity: layer.isInaRisk ? 0.65 : 0.75,
                            child: layer.isInaRisk
                                ? TileLayer(
                                    key: ObjectKey(_probe),
                                    tileProvider: _probe,
                                    urlTemplate: 'https://gis.bnpb.go.id/server/rest/services/inarisk/{service}/ImageServer/exportImage',
                                    additionalOptions: {'inariskService': layer.inariskService!},
                                    userAgentPackageName: 'id.siagalokal.siaga_lokal',
                                    keepBuffer: 0,
                                    panBuffer: 0,
                                    errorTileCallback: (_, _, _) => _tileFailed(),
                                  )
                                : TileLayer(
                                    key: ObjectKey(_probe),
                                    tileProvider: _probe,
                                    // MAGMA's WMS rejects browser-origin requests. On web, fetch through
                                    // our same-origin backend proxy; native apps can reach MAGMA directly.
                                    wmsOptions: WMSTileLayerOptions(baseUrl: '${kApiBase.isEmpty ? kWmsDirectUrl : kWmsBaseUrl}?', layers: [layer.wmsName]),
                                    userAgentPackageName: 'id.siagalokal.siaga_lokal',
                                    keepBuffer: 0,
                                    panBuffer: 0,
                                    errorTileCallback: (_, _, _) => _tileFailed(),
                                  ),
                          ),
                        // Digambar sendiri: CircleLayer flutter_map 8.3 melempar 'Infinite loop' saat dilukis di web.
                        _ZoneCircles(zones: widget.zones),
                        if (widget.otherPeaks.isNotEmpty) ...[
                          PolylineLayer(polylines: [
                            for (final d in widget.otherPeaks)
                              Polyline(
                                points: [point, LatLng(d.lat!, d.lng!)],
                                strokeWidth: 1.3,
                                color: kMuted.withAlpha(0x99),
                                pattern: StrokePattern.dashed(segments: const [5, 6]),
                              ),
                          ]),
                          _ZoomSwitch(near: MarkerLayer(markers: [for (final d in widget.otherPeaks) _peakTag(d)])),
                        ],
                        if (widget.zones.isNotEmpty) ...[
                          PolylineLayer(polylines: [
                            for (final z in widget.zones)
                              Polyline(
                                points: [point, z.puncak],
                                strokeWidth: 2.2,
                                color: kInk.withAlpha(0xB0),
                                pattern: StrokePattern.dashed(segments: const [9, 7]),
                              ),
                          ]),
                        ],
                        MarkerLayer(markers: [
                          if (widget.onZoneTap == null)
                            for (final z in widget.zones)
                              Marker(point: z.puncak, width: 28, height: 28, child: const Icon(LucideIcons.mountain, size: 28, color: kInk)),
                          ...widget.markers,
                          Marker(point: point, width: 56, height: 56, child: const IgnorePointer(child: PulsingDot())),
                        ]),
                        if (widget.onZoneTap != null)
                          _ZoomSwitch(
                            near: MarkerLayer(markers: [for (final z in widget.zones) _zonePill(z)]),
                            far: MarkerLayer(markers: [for (final z in widget.zones.reversed) _zoneDot(z)]),
                          ),
                        // Atribusi OSM wajib (ODbL). Label sendiri agar tidak memuat awalan "flutter_map".
                        Align(
                          alignment: Alignment.bottomRight,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: const BoxDecoration(
                              color: Color(0xE6FFFFFF),
                              borderRadius: BorderRadius.only(topLeft: Radius.circular(8)),
                            ),
                            child: Text(
                              _topo ? '© OpenStreetMap contributors, SRTM | © OpenTopoMap (CC-BY-SA)' : '© OpenStreetMap contributors',
                              style: const TextStyle(fontSize: 11, color: kInk),
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment.topRight,
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _mapButton(LucideIcons.plus, 'Perbesar peta', () => _zoom(1)),
                                const SizedBox(height: 6),
                                _mapButton(LucideIcons.minus, 'Perkecil peta', () => _zoom(-1)),
                                if (!widget.fill) ...[
                                  const SizedBox(height: 6),
                                  _mapButton(LucideIcons.locateFixed, 'Kembali ke lokasi', () => _mapController.move(point, 13)),
                                ],
                                const SizedBox(height: 6),
                                _mapButton(_topo ? LucideIcons.map : LucideIcons.mountain, _topo ? 'Peta jalan' : 'Peta topografi', () => setState(() => _topo = !_topo)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
    if (widget.fill) return _filled(context, layer, map);
    return Cell(
      top: widget.top,
      left: widget.left,
      padding: EdgeInsets.fromLTRB(0, 28, 0, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: g),
            child: const Eyebrow('Peta lokasi', color: kMuted, weight: FontWeight.w500),
          ),
          const SizedBox(height: 12),
          if (widget.showLayers) Padding(padding: EdgeInsets.symmetric(horizontal: g), child: _layerButton(context, layer)),
          const SizedBox(height: 8),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: g),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: DecoratedBox(
                decoration: BoxDecoration(border: Border.all(color: kLine), borderRadius: BorderRadius.circular(14)),
                child: SizedBox(
                  height: wide ? (widget.tall ? 520 : 340) : (widget.tall ? (MediaQuery.sizeOf(context).height * 0.5).clamp(300.0, 560.0) : 260),
                  child: map,
                ),
              ),
            ),
          ),
          if (layer != null) _layerInfo(context, layer, g),
        ],
      ),
    );
  }

  Widget _mapButton(IconData icon, String label, VoidCallback onTap) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: Colors.white,
          shape: const CircleBorder(side: BorderSide(color: kLine)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: 44, height: 44, child: Icon(icon, size: 20, color: kInk)),
          ),
        ),
      );

  Marker _peakTag(VolcanoDistance d) => Marker(
        point: LatLng(d.lat!, d.lng!),
        width: 190,
        height: 28,
        child: IgnorePointer(
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: Colors.white.withAlpha(0xE6), borderRadius: BorderRadius.circular(99), border: Border.all(color: kLine)),
              child: Text(
                '${d.nama} · ${decimalId((d.km * 10).round() / 10)} km',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: kMuted),
              ),
            ),
          ),
        ),
      );

  /// Tampilan jauh: pil nama akan bertumpuk, jadi cukup ikon gunung yang tetap bisa diketuk.
  Marker _zoneDot(VolcanoZone z) => Marker(
        point: z.puncak,
        width: 40,
        height: 40,
        child: Semantics(
          button: true,
          label: 'Gunung ${z.nama}, level ${z.level}. Ketuk untuk rincian.',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onZoneTap!(z),
            child: Center(
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: kAlert, width: 1.5)),
                child: const Icon(LucideIcons.mountain, size: 14, color: kInk),
              ),
            ),
          ),
        ),
      );

  Marker _zonePill(VolcanoZone z) => Marker(
        point: z.puncak,
        width: 215,
        height: 48,
        alignment: Alignment.topCenter,
        child: Center(
          child: Semantics(
            button: true,
            label: 'Gunung ${z.nama}, level ${z.level}. Ketuk untuk rincian.',
            excludeSemantics: true,
            child: Material(
              color: Colors.white,
              shape: const StadiumBorder(side: BorderSide(color: kAlert, width: 1.5)),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => widget.onZoneTap!(z),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(LucideIcons.mountain, size: 16, color: kInk),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '${z.nama} · ${_roman[z.level.clamp(1, 4)]} · ${decimalId((z.distanceKm(widget.lat, widget.lng) * 10).round() / 10)} km',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textScaler: TextScaler.noScaling,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kInk),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  static const _roman = ['', 'I', 'II', 'III', 'IV'];

  Widget _filled(BuildContext context, MapLayerDef? layer, Widget map) => Stack(
        children: [
          Positioned.fill(child: map),
          if (widget.showLayers)
            Positioned(top: 8, left: 12, right: 64, child: Align(alignment: Alignment.topLeft, child: _layerButton(context, layer))),
          if (layer != null) Positioned(left: 8, bottom: 40, child: _legendCard(context, layer)),
        ],
      );

  /// Legenda ringkas di sudut peta, langsung tampil saat lapisan dinyalakan.
  Widget _legendCard(BuildContext context, MapLayerDef layer) {
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: kMuted, fontSize: 11);
    final size = MediaQuery.sizeOf(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: (size.width * 0.62).clamp(0.0, 300.0), maxHeight: size.height * 0.28),
      child: Material(
        color: const Color(0xF2FFFFFF),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: kLine)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(10, 2, 10, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => setState(() => _legendHidden = !_legendHidden),
                icon: Icon(_legendHidden ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 18),
                label: Text(_legendHidden ? 'Tampilkan legenda' : 'Sembunyikan legenda'),
              ),
              if (_savedAt != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    'Lapisan tersimpan, diambil ${absoluteTime(_savedAt!)}. Server MAGMA belum menjawab, jadi ini bukan data terkini.',
                    key: const ValueKey('catatan-lapisan-tersimpan'),
                    style: small?.copyWith(color: kAlert, fontWeight: FontWeight.w600),
                  ),
                ),
              if (_layerEmpty && !_layerFailed) Text(emptyLayerMessage(layer), style: small),
              if (_layerFailed) Text('Lapisan belum dapat dimuat dari server ${layer.isInaRisk ? 'InaRISK BNPB' : 'MAGMA'}. Peta dasar tetap tampil.', style: small?.copyWith(color: kAlert)),
              if (_layerFailed)
                Wrap(spacing: 4, children: [
                  TextButton(
                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 40)),
                    onPressed: () => _select(layer),
                    child: const Text('Coba lagi'),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 40)),
                    onPressed: () => _select(layer.isInaRisk ? kStaticLayers.first : kInaRiskLayers.first),
                    child: Text(layer.isInaRisk ? 'Coba lapisan MAGMA' : 'Coba cadangan InaRISK'),
                  ),
                ]),
              if (!_legendHidden) ...[
                if (layer.isInaRisk)
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        width: 18,
                        height: 70,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [for (final c in kInaRiskRamp) Color(c)]),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 70,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Indeks tinggi (1)', style: small),
                              Text('Indeks rendah (0)', style: small),
                            ],
                          ),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 6),
                    Text('Gradasi warna dan skala 0 sampai 1 mengikuti legenda resmi layanan BNPB. Area tanpa warna berarti tidak ada nilai indeks. Bukan klasifikasi MAGMA, zona operasional, atau peringatan real-time.', style: small),
                  ])
                else if (!_tileLoaded)
                  Text(_layerFailed ? 'Legenda disembunyikan karena lapisan belum tampil di peta.' : 'Menunggu lapisan tampil di peta…', style: small)
                else
                  Image.network(
                    layer.legendUrl,
                    errorBuilder: (context, error, stack) => Text('Legenda tidak dapat dimuat saat ini.', style: small),
                    loadingBuilder: (_, child, p) => p == null
                        ? child
                        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('Memuat legenda dari MAGMA…', style: small),
                            const SizedBox(height: 6),
                            const LinearProgressIndicator(),
                          ]),
                  ),
                const SizedBox(height: 6),
              ],
              if (!layer.isInaRisk && _tileLoaded) ...[
                if (layer.legendNote != null) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(layer.legendNote!, style: small)),
                Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('Bila peta tidak berwarna di lokasi ini, berarti tidak ada data zona di area tersebut.', style: small)),
              ],
              Text(
                layer.isInaRisk
                    ? 'Sumber: InaRISK, BNPB. Indeks bahaya dasar; bukan data operasional atau peringatan real-time.'
                    : 'Sumber: MAGMA Indonesia, PVMBG. Bukan kanal peringatan resmi PVMBG.',
                style: small,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Satu tombol menggantikan deretan kapsul yang terpotong di layar sempit.
  Widget _layerButton(BuildContext context, MapLayerDef? layer) => Semantics(
        button: true,
        label: 'Lapisan peta: ${layer?.label ?? 'tanpa lapisan'}. Ketuk untuk mengganti.',
        excludeSemantics: true,
        child: Material(
          color: Colors.white,
          shape: const StadiumBorder(side: BorderSide(color: Color(0xFFD4D4D8))),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => _openSheet(context, layer),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.fromLTRB(18, 8, 12, 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(LucideIcons.layers, size: 20, color: kInk),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      layer?.label ?? 'Tanpa lapisan',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kInk),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(LucideIcons.chevronDown, size: 22, color: kInk),
                ],
              ),
            ),
          ),
        ),
      );

  Future<void> _openSheet(BuildContext context, MapLayerDef? current) async {
    final magmaDown = _magmaDown;
    final choice = await showModalBottomSheet<({MapLayerDef? layer})>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) {
        final g = gutterFor(MediaQuery.sizeOf(sheetContext).width);
        Widget option(MapLayerDef? l, String label, String about) {
          final selected = current?.id == l?.id;
          return Semantics(
            button: true,
            selected: selected,
            label: label,
            excludeSemantics: true,
            child: InkWell(
              onTap: () => Navigator.of(sheetContext).pop((layer: l)),
              child: Container(
                constraints: const BoxConstraints(minHeight: 56),
                padding: EdgeInsets.symmetric(horizontal: g, vertical: 12),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: kLine))),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(selected ? LucideIcons.circleDot : LucideIcons.circle, size: 22, color: selected ? kInk : kMuted),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label, style: TextStyle(fontSize: 16, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: kInk)),
                          if (about.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(about, style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(color: kMuted)),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(g, 0, g, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Eyebrow('Lapisan peta', color: kTeal),
                      const SizedBox(height: 6),
                      Text(
                        'Gempa BMKG tampil sebagai penanda. Pilih lapisan referensi gunung api atau gerakan tanah.',
                        style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(color: kMuted),
                      ),
                    ],
                  ),
                ),
                option(null, 'Tanpa lapisan', 'Hanya peta dasar OpenStreetMap.'),
                Padding(
                  padding: EdgeInsets.fromLTRB(g, 18, g, 8),
                  child: Text(
                    'Alternatif InaRISK BNPB · indeks bahaya dasar, bukan peringatan langsung.',
                    style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(color: kTeal, fontWeight: FontWeight.w700),
                  ),
                ),
                for (final l in kInaRiskLayers) option(l, l.label, l.about),
                Padding(
                  padding: EdgeInsets.fromLTRB(g, 18, g, 8),
                  child: Text(
                    'Lapisan operasional MAGMA Indonesia, PVMBG.',
                    style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(color: kTeal, fontWeight: FontWeight.w700),
                  ),
                ),
                if (magmaDown)
                  Padding(
                    padding: EdgeInsets.fromLTRB(g, 0, g, 10),
                    child: Text(
                      'Server MAGMA belum menjawab dari jaringan ini, jadi lapisan di bawah mungkin tidak tampil. Lapisan InaRISK di atas tetap bisa dipakai. Pilih lagi untuk mencoba ulang.',
                      key: const ValueKey('catatan-magma-tak-menjawab'),
                      style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(color: kMuted),
                    ),
                  ),
                for (final l in _layers) option(l, l.label, l.about),
              ],
            ),
          ),
        );
      },
    );
    if (choice != null) _select(choice.layer);
  }

  /// Keterangan wajib untuk informasi kebencanaan: sumber, waktu, dan bukan kanal resmi.
  Widget _layerInfo(BuildContext context, MapLayerDef layer, double g) {
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: kMuted);
    final loaded = _layerLoadedAt;
    return Padding(
      padding: EdgeInsets.fromLTRB(g, 18, g, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(layer.label, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(layer.about, style: small),
          const SizedBox(height: 8),
          Text(
            layer.isInaRisk
                ? 'Sumber: InaRISK, BNPB${loaded == null ? '' : ' (${absoluteTime(loaded)})'}. Indeks bahaya dasar, bukan peringatan real-time.'
                : 'Sumber: MAGMA Indonesia, PVMBG${loaded == null ? '' : ' (${absoluteTime(loaded)})'}. Bukan kanal peringatan resmi PVMBG.',
            style: small,
          ),
          if (_savedAt != null) ...[
            const SizedBox(height: 6),
            Text(
              'Lapisan tersimpan, diambil ${absoluteTime(_savedAt!)}. Server MAGMA belum menjawab, jadi ini bukan data terkini.',
              key: const ValueKey('catatan-lapisan-tersimpan'),
              style: small?.copyWith(color: kAlert, fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 4),
          if (!layer.isInaRisk) ...[
            TextButton.icon(
              onPressed: () => setState(() => _showLegend = !_showLegend),
              icon: Icon(_showLegend ? LucideIcons.chevronUp : LucideIcons.chevronDown),
              label: Text(_showLegend ? 'Sembunyikan legenda' : 'Lihat legenda'),
            ),
            if (_showLegend)
              Image.network(
                layer.legendUrl,
                errorBuilder: (context, error, stack) => Text('Legenda tidak dapat dimuat saat ini.', style: small),
                loadingBuilder: (_, child, p) => p == null ? child : const LinearProgressIndicator(),
              ),
          ],
        ],
      ),
    );
  }
}

/// Lingkaran bahaya gunung api. Radius dihitung dalam piksel dari jarak meter di lintang puncak.
/// Saat muncul, lingkaran melebar dari puncak ke radius sebenarnya lalu beriak tiga kali di dalamnya,
/// kemudian diam. Riak tidak pernah melewati garis lingkaran dan tidak menandakan penyebaran apa pun.
class _ZoneCircles extends StatefulWidget {
  const _ZoneCircles({required this.zones});

  final List<VolcanoZone> zones;

  @override
  State<_ZoneCircles> createState() => _ZoneCirclesState();
}

class _ZoneCirclesState extends State<_ZoneCircles> with SingleTickerProviderStateMixin {
  static const _reveal = 1100, _ripple = 1800, _ripples = 3;
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: _reveal + _ripple * _ripples));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    const dist = Distance();
    final circles = <_Circle>[];
    for (final z in widget.zones) {
      final km = z.radiusKm;
      if (km == null) continue;
      final c = camera.latLngToScreenOffset(z.puncak);
      final edge = camera.latLngToScreenOffset(dist.offset(z.puncak, km * 1000, 90));
      circles.add(_Circle(c, (edge.dx - c.dx).abs()));
    }
    return IgnorePointer(
      child: SizedBox.expand(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(painter: _CirclesPainter(circles, _c.value)),
        ),
      ),
    );
  }
}

class _Circle {
  const _Circle(this.center, this.radius);
  final Offset center;
  final double radius;

  @override
  bool operator ==(Object o) => o is _Circle && o.center == center && o.radius == radius;
  @override
  int get hashCode => Object.hash(center, radius);
}

class _CirclesPainter extends CustomPainter {
  _CirclesPainter(this.circles, this.t);

  final List<_Circle> circles;

  /// Kemajuan animasi 0..1; 1 berarti selesai (lingkaran penuh, tanpa riak).
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const total = _ZoneCirclesState._reveal + _ZoneCirclesState._ripple * _ZoneCirclesState._ripples;
    final ms = t * total;
    final grow = t >= 1 ? 1.0 : Curves.easeOutCubic.transform((ms / _ZoneCirclesState._reveal).clamp(0.0, 1.0));
    final fill = Paint()..color = kAlert.withValues(alpha: 0.14 * grow);
    final line = Paint()
      ..color = kAlert
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final c in circles) {
      final r = c.radius * grow;
      canvas.drawCircle(c.center, r, fill);
      canvas.drawCircle(c.center, r, line);
      if (t < 1 && ms > _ZoneCirclesState._reveal) {
        final p = ((ms - _ZoneCirclesState._reveal) % _ZoneCirclesState._ripple) / _ZoneCirclesState._ripple;
        canvas.drawCircle(
          c.center,
          c.radius * p,
          Paint()
            ..color = kAlert.withValues(alpha: 0.35 * (1 - p))
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CirclesPainter old) => old.t != t || !listEquals(old.circles, circles);
}
