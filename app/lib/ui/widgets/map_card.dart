import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../theme.dart';

/// Peta dasar OpenStreetMap (diizinkan panitia sebagai basemap). Atribusi OSM wajib (ODbL).
/// Lapisan WMS KRB ditambahkan terpisah setelah layer resmi dikonfirmasi.
class MapCard extends StatelessWidget {
  const MapCard({super.key, required this.lat, required this.lng});

  final double lat;
  final double lng;

  @override
  Widget build(BuildContext context) {
    final point = LatLng(lat, lng);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(color: kYellow, shape: BoxShape.circle),
                child: const Icon(Icons.map_outlined, size: 20, color: kInk),
              ),
              const SizedBox(width: 12),
              Text('Peta lokasi', style: Theme.of(context).textTheme.titleMedium),
            ]),
          ),
          SizedBox(
            height: 220,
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
                      child: const Text(
                        '© OpenStreetMap contributors',
                        style: TextStyle(fontSize: 11, color: kInk),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
