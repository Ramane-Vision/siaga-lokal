import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/external_repository.dart';
import '../../models/external.dart';
import '../theme.dart';
import 'external_block.dart';
import 'sparkline.dart';

/// Prakiraan 24 jam dari model Open-Meteo. Angka ditampilkan apa adanya, tanpa tafsiran bahaya.
class WeatherSection extends StatelessWidget {
  const WeatherSection({super.key, required this.repository, required this.lat, required this.lng, required this.now});

  final ExternalRepository repository;
  final double lat;
  final double lng;
  final DateTime now;

  static String _n(num? n) => n == null ? '-' : '$n'.replaceAll('.', ',');
  static String _clock(WeatherHour h) => h.waktuLokal.split('T').last.replaceAll(':', '.');

  @override
  Widget build(BuildContext context) => ExternalBlock<Weather>(
        key: ValueKey('weather:$lat,$lng'),
        title: 'Prakiraan hujan dan angin',
        load: () => repository.fetchWeather(lat, lng),
        now: now,
        builder: (context, data) {
          final t = Theme.of(context).textTheme;
          final jam = data.jam;
          WeatherHour? peakOf(num? Function(WeatherHour) f) {
            WeatherHour? best;
            for (final h in jam) {
              if (f(h) != null && (best == null || f(h)! > f(best)!)) best = h;
            }
            return best;
          }

          final rain = peakOf((h) => h.hujanMm);
          final wind = peakOf((h) => h.anginKmh);
          Widget tile({required IconData icon, required String label, required String value, required String unit, required String note, required List<num?> series, required Color color, num minTop = 1}) =>
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(icon, size: 16, color: color),
                      const SizedBox(width: 6),
                      Text(label.toUpperCase(), style: eyebrowStyle(color: kMuted, weight: FontWeight.w600, size: 10.5)),
                    ]),
                    const SizedBox(height: 10),
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(text: value, style: headlineStyle(30).copyWith(fontFeatures: kTabular)),
                        TextSpan(text: ' $unit', style: titleStyle(14, color: kMuted)),
                      ]),
                    ),
                    const SizedBox(height: 6),
                    Text(note, style: t.bodySmall?.copyWith(color: kMuted)),
                    const SizedBox(height: 10),
                    Sparkline(values: series, minTop: minTop, color: color),
                    if (jam.length >= 3)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (final h in [jam.first, jam[jam.length ~/ 2], jam.last])
                              Text(_clock(h), style: t.bodySmall?.copyWith(color: kMuted, fontSize: 11, fontFeatures: kTabular)),
                          ],
                        ),
                      ),
                  ],
                ),
              );

          final tiles = [
            tile(
              icon: LucideIcons.droplet,
              label: 'Hujan',
              value: _n(rain?.hujanMm),
              unit: 'mm',
              note: rain == null ? 'Tidak ada angka dari sumber.' : 'Tertinggi sekitar ${_clock(rain)}, peluang ${_n(rain.peluangPersen)}%.',
              series: [for (final h in jam) h.hujanMm],
              color: kBlue,
            ),
            tile(
              icon: LucideIcons.wind,
              label: 'Angin',
              value: _n(wind?.anginKmh),
              unit: 'km/j',
              note: wind == null ? 'Tidak ada angka dari sumber.' : 'Tertinggi sekitar ${_clock(wind)}, arah ${_n(wind.arahDerajat)}°.',
              series: [for (final h in jam) h.anginKmh],
              color: kTeal,
              minTop: 10,
            ),
          ];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(builder: (context, box) {
                final two = box.maxWidth >= 280 && MediaQuery.textScalerOf(context).scale(10) <= 12;
                return two
                    ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: tiles[0]),
                        const SizedBox(width: 10),
                        Expanded(child: tiles[1]),
                      ])
                    : Column(children: [tiles[0], const SizedBox(height: 10), tiles[1]]);
              }),
              const SizedBox(height: 4),
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: EdgeInsets.zero,
                  title: Text('Angka per jam', style: titleStyle(14, weight: FontWeight.w600)),
                  children: [
                    for (final h in jam)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(width: 52, child: Text(_clock(h), style: t.bodySmall?.copyWith(color: kInk, fontWeight: FontWeight.w600, fontFeatures: kTabular))),
                            Expanded(
                              child: Text(
                                'Hujan ${_n(h.hujanMm)} mm (peluang ${_n(h.peluangPersen)}%) · angin ${_n(h.anginKmh)} km/j, arah ${_n(h.arahDerajat)}°',
                                style: t.bodySmall?.copyWith(fontFeatures: kTabular),
                              ),
                            ),
                          ],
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
