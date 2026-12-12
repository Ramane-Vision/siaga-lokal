import 'package:flutter/material.dart';

import '../../data/external_repository.dart';
import '../../models/external.dart';
import '../theme.dart';
import 'bar_chart.dart';
import 'external_block.dart';

/// Prakiraan 24 jam. Angka model ditampilkan apa adanya, tanpa tafsiran bahaya.
class WeatherSection extends StatelessWidget {
  const WeatherSection({super.key, required this.repository, required this.lat, required this.lng, required this.now});

  final ExternalRepository repository;
  final double lat;
  final double lng;
  final DateTime now;

  @override
  Widget build(BuildContext context) => ExternalBlock<Weather>(
        key: ValueKey('weather:$lat,$lng'),
        title: 'Prakiraan hujan dan angin',
        load: () => repository.fetchWeather(lat, lng),
        now: now,
        builder: (context, data) {
          final t = Theme.of(context).textTheme;
          String v(num? n, String unit) => n == null ? '-' : '$n$unit';
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MiniBarChart(
                title: 'Hujan (mm)',
                unit: ' mm',
                bars: [for (final h in data.jam) (h.waktuLokal.split('T').last.split(':').first, h.hujanMm)],
              ),
              MiniBarChart(
                title: 'Kecepatan angin (km/j)',
                unit: ' km/j',
                minMax: 10,
                bars: [for (final h in data.jam) (h.waktuLokal.split('T').last.split(':').first, h.anginKmh)],
              ),
              for (final h in data.jam)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 56, child: Text(h.waktuLokal.split('T').last, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700))),
                      Expanded(
                        child: Text(
                          'Hujan ${v(h.hujanMm, ' mm')} (peluang ${v(h.peluangPersen, '%')}) · '
                          'angin ${v(h.anginKmh, ' km/j')}, arah ${v(h.arahDerajat, '°')}',
                          style: t.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              Text('Waktu setempat${data.zonaWaktu == null ? '' : ' (${data.zonaWaktu})'}.', style: t.bodySmall?.copyWith(color: kMuted)),
            ],
          );
        },
      );
}
