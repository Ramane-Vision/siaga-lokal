import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../data/map_layers.dart';
import '../../util/time_format.dart';
import '../theme.dart';

/// Peta dasar OpenStreetMap (diizinkan panitia sebagai basemap; atribusi OSM wajib, ODbL)
/// dengan lapisan resmi MAGMA (WMS publik) yang bisa dinyalakan satu per satu.
class MapCard extends StatefulWidget {
  const MapCard({super.key, required this.lat, required this.lng, this.clock = DateTime.now});

  final double lat;
  final double lng;
  final DateTime Function() clock;

  @override
  State<MapCard> createState() => _MapCardState();
}

class _MapCardState extends State<MapCard> {
  MapLayerDef? _layer;
  DateTime? _layerLoadedAt;
  bool _showLegend = false;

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _chip('Tanpa lapisan', layer == null, () => _select(null)),
              for (final l in _layers) _chip(l.label, layer?.id == l.id, () => _select(l)),
            ],
          ),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 240,
            child: Semantics(
              label: 'Peta lokasi terpilih',
              child: FlutterMap(
                key: ValueKey('${widget.lat},${widget.lng}'),
                options: MapOptions(
                  initialCenter: point,
                  initialZoom: 11,
                  interactionOptions: const InteractionOptions(
                    // Geser satu jari dimatikan agar halaman tetap bisa digulir lewat area peta.
                    flags: InteractiveFlag.pinchZoom | InteractiveFlag.pinchMove | InteractiveFlag.doubleTapZoom,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'id.siagalokal.siaga_lokal',
                    maxNativeZoom: 19,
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
                  MarkerLayer(markers: [
                    Marker(
                      point: point,
                      width: 44,
                      height: 44,
                      alignment: Alignment.topCenter,
                      child: const Icon(Icons.location_on, size: 44, color: kAlert),
                    ),
                  ]),
                  // Atribusi OSM wajib (ODbL). Label sendiri agar tidak memuat awalan "flutter_map".
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: const BoxDecoration(
                        color: Color(0xE6FFFFFF),
                        borderRadius: BorderRadius.only(topLeft: Radius.circular(8)),
                      ),
                      child: const Text('© OpenStreetMap contributors', style: TextStyle(fontSize: 11, color: kInk)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (layer != null) _layerInfo(context, layer),
      ],
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
          showCheckmark: false,
          backgroundColor: Colors.white,
          selectedColor: kYellow,
          side: BorderSide(color: selected ? kInk : kLine, width: 1.5),
          shape: const StadiumBorder(),
          labelStyle: const TextStyle(color: kInk, fontWeight: FontWeight.w600),
        ),
      );

  /// Keterangan wajib untuk informasi kebencanaan: sumber, waktu, dan bukan kanal resmi.
  Widget _layerInfo(BuildContext context, MapLayerDef layer) {
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: kMuted);
    final loaded = _layerLoadedAt;
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(layer.label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, letterSpacing: -0.3, color: kInk)),
          const SizedBox(height: 4),
          Text(layer.about, style: small),
          const SizedBox(height: 10),
          Text(
            'Sumber: MAGMA Indonesia, PVMBG. Lapisan dimuat langsung dari server MAGMA'
            '${loaded == null ? '' : ' (${absoluteTime(loaded)})'}.\n'
            'Bukan kanal peringatan resmi PVMBG.',
            style: small,
          ),
          TextButton(
            onPressed: () => setState(() => _showLegend = !_showLegend),
            style: TextButton.styleFrom(
              foregroundColor: kBlue,
              minimumSize: const Size(48, 48),
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
              textStyle: linkStyle(),
            ),
            child: Text(_showLegend ? 'SEMBUNYIKAN LEGENDA ↑' : 'LIHAT LEGENDA →'),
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
