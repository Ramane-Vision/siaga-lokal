import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../data/map_layers.dart';
import '../../util/time_format.dart';
import '../theme.dart';
import 'civic_components.dart';
import 'ui_kit.dart';

/// Peta dasar OpenStreetMap (diizinkan panitia sebagai basemap; atribusi OSM wajib, ODbL)
/// dengan lapisan resmi MAGMA (WMS publik) yang bisa dinyalakan satu per satu.
class MapCard extends StatefulWidget {
  const MapCard({
    super.key,
    required this.lat,
    required this.lng,
    this.clock = DateTime.now,
    this.top = true,
    this.left = false,
    this.tall = false,
    this.onPick,
  });

  final double lat;
  final double lng;
  final DateTime Function() clock;
  final bool top;
  final bool left;

  /// Tinggi lebih besar untuk tab Peta, tempat peta adalah isi utama.
  final bool tall;

  /// Dipanggil saat pengguna menekan lama di peta untuk memindahkan titik.
  final void Function(double lat, double lng)? onPick;

  @override
  State<MapCard> createState() => _MapCardState();
}

class _MapCardState extends State<MapCard> {
  MapLayerDef? _layer;
  DateTime? _layerLoadedAt;
  bool _showLegend = false;
  bool _topo = false;
  final _mapController = MapController();

  void _zoom(double delta) {
    final cam = _mapController.camera;
    _mapController.move(cam.center, (cam.zoom + delta).clamp(3.0, 18.0));
  }

  List<MapLayerDef> get _layers => [...kStaticLayers, forecastLayer(widget.clock())];

  void _select(MapLayerDef? l) {
    setState(() {
      _layer = l;
      _layerLoadedAt = l == null ? null : widget.clock();
      _showLegend = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final point = LatLng(widget.lat, widget.lng);
    final layer = _layer;
    final wide = MediaQuery.sizeOf(context).width >= kWide;
    final g = gutterFor(MediaQuery.sizeOf(context).width);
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
          Padding(padding: EdgeInsets.symmetric(horizontal: g), child: _layerButton(context, layer)),
          const SizedBox(height: 8),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: g),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: DecoratedBox(
                decoration: BoxDecoration(border: Border.all(color: kLine), borderRadius: BorderRadius.circular(14)),
                child: SizedBox(
                  height: wide ? (widget.tall ? 520 : 340) : (widget.tall ? (MediaQuery.sizeOf(context).height * 0.5).clamp(300.0, 560.0) : 260),
                  child: Semantics(
                    label: 'Peta lokasi terpilih',
                    child: FlutterMap(
                      key: ValueKey('${widget.lat},${widget.lng}'),
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: point,
                        initialZoom: 11,
                        // Warna netral bila ubin belum termuat atau sedang offline.
                        backgroundColor: const Color(0xFFEFECE6),
                        onLongPress: widget.onPick == null ? null : (_, p) => widget.onPick!(p.latitude, p.longitude),
                        interactionOptions: InteractionOptions(
                          // Di layar sentuh, geser satu jari dimatikan agar halaman tetap bisa digulir lewat peta.
                          // Di desktop (mouse) semua gerakan dibolehkan.
                          flags: (wide || widget.tall)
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
                            opacity: 0.75,
                            child: TileLayer(
                              key: ValueKey(layer.wmsName),
                              wmsOptions: WMSTileLayerOptions(baseUrl: '$kWmsBaseUrl?', layers: [layer.wmsName]),
                              userAgentPackageName: 'id.siagalokal.siaga_lokal',
                              // Satu permintaan per ubin; hindari ubin cadangan agar tidak menambah beban ke server MAGMA.
                              keepBuffer: 0,
                              panBuffer: 0,
                            ),
                          ),
                        // Cincin jarak netral abu-abu: hanya skala, tidak mewarnai atau menafsirkan zona.
                        _ScaleRings(center: point),
                        MarkerLayer(markers: [
                          Marker(point: point, width: 56, height: 56, child: const PulsingDot()),
                        ]),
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
                                _mapButton(Icons.add, 'Perbesar peta', () => _zoom(1)),
                                const SizedBox(height: 6),
                                _mapButton(Icons.remove, 'Perkecil peta', () => _zoom(-1)),
                                const SizedBox(height: 6),
                                _mapButton(Icons.my_location_outlined, 'Kembali ke lokasi', () => _mapController.move(point, 13)),
                                const SizedBox(height: 6),
                                _mapButton(_topo ? Icons.map_outlined : Icons.terrain_outlined, _topo ? 'Peta jalan' : 'Peta topografi', () => setState(() => _topo = !_topo)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (widget.onPick != null)
            Padding(
              padding: EdgeInsets.fromLTRB(g, 8, g, 0),
              child: Text(
                'Tekan lama di peta untuk memindahkan titik. Tombol kanan atas: zoom, kembali ke lokasi, dan ganti ke peta topografi.',
                style: const TextStyle(fontSize: 12, color: kMuted, height: 1.4),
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
                  const Icon(Icons.layers_outlined, size: 20, color: kInk),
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
                  const Icon(Icons.expand_more, size: 22, color: kInk),
                ],
              ),
            ),
          ),
        ),
      );

  Future<void> _openSheet(BuildContext context, MapLayerDef? current) async {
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
                      child: Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 22, color: selected ? kInk : kMuted),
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
                        'Lapisan resmi dari MAGMA Indonesia, PVMBG. Ditampilkan apa adanya, tidak diprediksi ulang.',
                        style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(color: kMuted),
                      ),
                    ],
                  ),
                ),
                option(null, 'Tanpa lapisan', 'Hanya peta dasar OpenStreetMap.'),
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
            'Sumber: MAGMA Indonesia, PVMBG. Lapisan dimuat langsung dari server MAGMA'
            '${loaded == null ? '' : ' (${absoluteTime(loaded)})'}.\n'
            'Bukan kanal peringatan resmi PVMBG.',
            style: small,
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: () => setState(() => _showLegend = !_showLegend),
            icon: Icon(_showLegend ? Icons.expand_less : Icons.expand_more),
            label: Text(_showLegend ? 'Sembunyikan legenda' : 'Lihat legenda'),
          ),
          if (_showLegend)
            Image.network(
              layer.legendUrl,
              errorBuilder: (context, error, stack) => Text('Legenda tidak dapat dimuat saat ini.', style: small),
              loadingBuilder: (_, child, p) => p == null ? child : const LinearProgressIndicator(),
            ),
        ],
      ),
    );
  }
}


/// Cincin 3, 5, dan 10 km dari titik. Digambar sendiri karena PolylineLayer dan lapisan bentuk flutter_map 8.3
/// bermasalah di web (lihat catatan di safe_points_page.dart).
class _ScaleRings extends StatelessWidget {
  const _ScaleRings({required this.center});
  final LatLng center;

  @override
  Widget build(BuildContext context) {
    final cam = MapCamera.of(context);
    final mPerPx = 156543.03392 * math.cos(center.latitude * math.pi / 180) / math.pow(2, cam.zoom);
    return IgnorePointer(
      child: SizedBox.expand(
        child: CustomPaint(painter: _RingsPainter(cam.latLngToScreenOffset(center), mPerPx)),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter(this.c, this.mPerPx);
  final Offset c;
  final double mPerPx;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = const Color(0x99575653)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final km in const [3, 5, 10]) {
      final r = km * 1000 / mPerPx;
      if (r < 24 || r > size.longestSide * 2) continue;
      const dashes = 72;
      for (var i = 0; i < dashes; i += 2) {
        final a0 = 2 * math.pi * i / dashes;
        final a1 = 2 * math.pi * (i + 1) / dashes;
        canvas.drawArc(Rect.fromCircle(center: c, radius: r), a0, a1 - a0, false, line);
      }
      final tp = TextPainter(
        text: TextSpan(text: '$km km', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF575653))),
        textDirection: TextDirection.ltr,
      )..layout();
      final pos = c + Offset(-tp.width / 2, -r - tp.height - 1);
      if (pos.dy > 0 && pos.dy < size.height && pos.dx > 0 && pos.dx < size.width - tp.width) tp.paint(canvas, pos);
    }
  }

  @override
  bool shouldRepaint(covariant _RingsPainter o) => o.c != c || o.mPerPx != mPerPx;
}
