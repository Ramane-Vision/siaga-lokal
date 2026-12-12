import 'package:flutter/material.dart';

import '../theme.dart';

/// Pita proporsi satu baris. Warna hanya skala abu-abu netral (makin gelap makin tinggi levelnya)
/// supaya tidak menambah palet tingkat bahaya sendiri (aturan 8.3).
class LevelRibbon extends StatelessWidget {
  const LevelRibbon({super.key, required this.title, required this.parts});

  final String title;

  /// Dari level terendah ke tertinggi: (label, jumlah).
  final List<(String, int)> parts;

  static const _ramp = [Color(0xFFD9D9D4), Color(0xFFA9A9A3), Color(0xFF6B6B66), Color(0xFF141413)];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final total = parts.fold<int>(0, (a, p) => a + p.$2);
    if (total == 0) return const SizedBox.shrink();
    Color color(int i) => _ramp[(i * (_ramp.length - 1) / (parts.length <= 1 ? 1 : parts.length - 1)).round().clamp(0, _ramp.length - 1)];
    return Semantics(
      container: true,
      label: '$title: ${parts.map((p) => '${p.$1} ${p.$2}').join(', ')}',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: t.bodySmall?.copyWith(color: kInk, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 14,
                  child: Row(
                    children: [
                      for (var i = 0; i < parts.length; i++)
                        if (parts[i].$2 > 0)
                          Expanded(
                            flex: parts[i].$2,
                            child: Container(margin: EdgeInsets.only(right: i == parts.length - 1 ? 0 : 2), color: color(i)),
                          ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < parts.length; i++)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(width: 10, height: 10, decoration: BoxDecoration(color: color(i), borderRadius: BorderRadius.circular(3))),
                        const SizedBox(width: 6),
                        Text('${parts[i].$1} · ${parts[i].$2}', style: t.bodySmall?.copyWith(fontFeatures: kTabular)),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Jalur gelembung: tiap kejadian satu lingkaran, ukurannya mengikuti angka dan angkanya tertulis di dalamnya.
/// Gelembung tertinggi diberi isian penuh, sisanya garis tipis.
class BubbleStrip extends StatelessWidget {
  const BubbleStrip({super.key, required this.title, required this.items, this.minValue = 1});

  final String title;

  /// (keterangan di bawah gelembung, nilai). Nilai null berarti sumber tidak memberi angka.
  final List<(String, num?)> items;
  final num minValue;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final vals = [for (final i in items) i.$2 ?? 0];
    final peak = vals.fold<num>(0, (a, b) => b > a ? b : a);
    final top = peak > minValue ? peak : minValue;
    final peakAt = peak > 0 ? vals.indexOf(peak) : -1;
    double size(num v) => 30 + 34 * (v / top).clamp(0, 1).toDouble();
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: t.bodySmall?.copyWith(color: kInk, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < items.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: 68,
                          child: Center(
                            child: Container(
                              width: size(vals[i]),
                              height: size(vals[i]),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i == peakAt ? kInk : Colors.white,
                                border: Border.all(color: kInk, width: i == peakAt ? 0 : 1),
                              ),
                              child: Text(
                                items[i].$2 == null ? '-' : '${items[i].$2}'.replaceAll('.', ','),
                                style: TextStyle(fontFamily: kFont, fontSize: 12, fontWeight: FontWeight.w700, color: i == peakAt ? Colors.white : kInk, fontFeatures: kTabular),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(items[i].$1, style: t.bodySmall?.copyWith(color: kMuted, fontSize: 11)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
