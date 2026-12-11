import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Peta dasar OpenStreetMap (diizinkan panitia sebagai basemap). Atribusi OSM wajib (ODbL).
/// Lapisan WMS KRB ditambahkan terpisah setelah layer resmi dikonfirmasi.
class MapCard extends StatelessWidget {
  const MapCard({super.key, required this.lat, required this.lng});

  final double lat;
  final double lng;

  @override
  Widget build(BuildContext context) {
    final point = LatLng(lat, lng);
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 260,
        child: Semantics(
          label: 'Peta lokasi terpilih',
          child: FlutterMap(
            key: ValueKey('$lat,$lng'),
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
              MarkerLayer(markers: [
                Marker(
                  point: point,
                  width: 40,
                  height: 40,
                  child: Icon(Icons.location_on, size: 40, color: Theme.of(context).colorScheme.error),
                ),
              ]),
              const RichAttributionWidget(
                attributions: [TextSourceAttribution('© OpenStreetMap contributors')],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
