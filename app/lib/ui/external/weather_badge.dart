import 'package:flutter/material.dart';

import '../../data/external_repository.dart';
import '../../models/envelope.dart';
import '../../models/external.dart';
import '../theme.dart';
import 'weather_animation.dart';
import 'weather_section.dart';

/// Cuaca jam ini di samping judul lokasi. Ketuk untuk grafik, rincian, dan sumbernya.
class WeatherBadge extends StatefulWidget {
  const WeatherBadge({super.key, required this.repository, required this.lat, required this.lng, required this.now});

  final ExternalRepository repository;
  final double lat;
  final double lng;
  final DateTime now;

  @override
  State<WeatherBadge> createState() => _WeatherBadgeState();
}

class _WeatherBadgeState extends State<WeatherBadge> {
  late Future<Envelope<Weather>> _future = widget.repository.fetchWeather(widget.lat, widget.lng);

  @override
  void didUpdateWidget(WeatherBadge old) {
    super.didUpdateWidget(old);
    if (old.lat != widget.lat || old.lng != widget.lng) {
      _future = widget.repository.fetchWeather(widget.lat, widget.lng);
    }
  }

  void _open() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: Colors.white,
        builder: (_) => SingleChildScrollView(
          child: WeatherSection(repository: widget.repository, lat: widget.lat, lng: widget.lng, now: widget.now),
        ),
      );

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _future,
        builder: (context, snap) {
          final hours = snap.data?.data.jam;
          if (snap.connectionState != ConnectionState.done || hours == null || hours.isEmpty) {
            return const SizedBox.shrink();
          }
          final h = hours.first;
          final sky = skyFrom(h.kodeCuaca, day: h.siang, rain: h.hujanMm);
          final small = Theme.of(context).textTheme.bodySmall;
          return Semantics(
            button: true,
            label: 'Prakiraan cuaca jam ini: ${skyLabel(sky)}. Ketuk untuk rincian.',
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: _open,
              child: Container(
                width: 92,
                padding: const EdgeInsets.all(4),
                child: Column(
                  children: [
                    WeatherAnimation(sky: sky),
                    Text(skyLabel(sky), textAlign: TextAlign.center, style: small?.copyWith(color: kInk, fontWeight: FontWeight.w700)),
                    if (h.peluangPersen != null)
                      Text('peluang ${h.peluangPersen}%', textAlign: TextAlign.center, style: small?.copyWith(color: kMuted)),
                    Text('Open-Meteo', style: small?.copyWith(color: kMuted, fontSize: 10)),
                  ],
                ),
              ),
            ),
          );
        },
      );
}
