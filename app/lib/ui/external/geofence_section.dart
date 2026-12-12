import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../data/external_repository.dart';
import '../../models/envelope.dart';
import '../../models/geofence.dart';
import '../theme.dart';
import '../widgets/map_card.dart';
import 'external_block.dart';

/// Peta tab Peta dengan lingkaran bahaya. Tanpa data lingkaran, petanya tetap tampil.
class ZoneMap extends StatefulWidget {
  const ZoneMap({super.key, required this.repository, required this.lat, required this.lng});

  final ExternalRepository? repository;
  final double lat;
  final double lng;

  @override
  State<ZoneMap> createState() => _ZoneMapState();
}

class _ZoneMapState extends State<ZoneMap> {
  late final Future<Envelope<List<VolcanoZone>>>? _zones = widget.repository?.fetchZones(widget.lat, widget.lng);

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _zones,
        builder: (context, snap) {
          final zones = snap.data?.data ?? const <VolcanoZone>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MapCard(lat: widget.lat, lng: widget.lng, tall: true, zones: zones),
              if (zones.any((z) => z.radiusKm != null))
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Text(
                    'Lingkaran merah: jarak terjauh dalam rekomendasi MAGMA untuk gunung api berlevel II ke atas. '
                    'Bahaya sebenarnya bisa mengikuti sungai dan sektor tertentu. Di luar lingkaran bukan berarti aman.',
                    style: TextStyle(fontSize: 12, color: kMuted, height: 1.4),
                  ),
                ),
            ],
          );
        },
      );
}

/// Daftar lingkaran bahaya di sekitar titik dan posisi titik terhadapnya.
class GeofenceSection extends StatefulWidget {
  const GeofenceSection({
    super.key,
    required this.repository,
    required this.lat,
    required this.lng,
    required this.followGps,
    required this.now,
  });

  final ExternalRepository repository;
  final double lat;
  final double lng;

  /// Lokasi dari GPS: ikuti pergerakan selama aplikasi terbuka.
  final bool followGps;
  final DateTime now;

  @override
  State<GeofenceSection> createState() => _GeofenceSectionState();
}

class _GeofenceSectionState extends State<GeofenceSection> {
  late double _lat = widget.lat;
  late double _lng = widget.lng;
  StreamSubscription<Position>? _sub;

  @override
  void initState() {
    super.initState();
    if (widget.followGps && !kIsWeb) {
      _sub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, distanceFilter: 100),
      ).listen(
        (p) {
          if (!mounted) return;
          setState(() {
            _lat = p.latitude;
            _lng = p.longitude;
          });
        },
        onError: (_) {}, // Tanpa pembaruan posisi: titik awal tetap dipakai.
      );
    }
  }

  @override
  void didUpdateWidget(GeofenceSection old) {
    super.didUpdateWidget(old);
    if (old.lat != widget.lat || old.lng != widget.lng) {
      _lat = widget.lat;
      _lng = widget.lng;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExternalBlock<List<VolcanoZone>>(
        key: ValueKey('zona:${widget.lat},${widget.lng}'),
        title: 'Lingkaran bahaya gunung api',
        load: () => widget.repository.fetchZones(widget.lat, widget.lng),
        now: widget.now,
        builder: (context, zones) {
          final t = Theme.of(context).textTheme;
          if (zones.isEmpty) {
            return Text(
              'Tidak ada gunung api berlevel II ke atas dalam 100 km dari titik ini. Ini bukan jaminan keamanan.',
              style: t.bodyMedium,
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final z in zones) _ZoneRow(zone: z, lat: _lat, lng: _lng),
              Text(
                'Lingkaran dibuat aplikasi dari jarak terjauh dalam rekomendasi MAGMA. Bahaya sebenarnya bisa '
                'mengikuti sungai dan sektor tertentu. Di luar lingkaran bukan berarti aman.',
                style: t.bodySmall?.copyWith(color: kMuted),
              ),
            ],
          );
        },
      );
}

class _ZoneRow extends StatelessWidget {
  const _ZoneRow({required this.zone, required this.lat, required this.lng});

  final VolcanoZone zone;
  final double lat;
  final double lng;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final inside = zone.contains(lat, lng);
    final distance = zone.distanceKm(lat, lng).toStringAsFixed(1);
    final radius = zone.radiusKm;
    final level = const ['', 'I', 'II', 'III', 'IV'][zone.level.clamp(1, 4)];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      decoration: BoxDecoration(
        border: Border.all(color: inside ? kAlert : kLine, width: inside ? 2 : 1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${zone.nama}, Level $level', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          if (inside)
            Text('Titik ini DI DALAM lingkaran $radius km.',
                style: t.bodyMedium?.copyWith(color: kAlert, fontWeight: FontWeight.w700)),
          Text(
            'Jarak ke puncak $distance km. ${radius == null ? 'Rekomendasi tidak menyebut jarak.' : 'Lingkaran $radius km.'}',
            style: t.bodySmall,
          ),
          if (zone.rekomendasi.isNotEmpty)
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 12),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                title: Text('Rekomendasi MAGMA${zone.tanggal == null ? '' : ' (${zone.tanggal})'}',
                    style: t.bodySmall?.copyWith(color: kBlue, fontWeight: FontWeight.w600)),
                children: [Text(zone.rekomendasi, style: t.bodySmall)],
              ),
            ),
        ],
      ),
    );
  }
}
