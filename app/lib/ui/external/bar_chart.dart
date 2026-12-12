import 'package:flutter/material.dart';

import '../theme.dart';

/// Grafik batang satu seri, satu sumbu mulai dari nol. Ketuk batang untuk membaca nilainya;
/// hanya nilai tertinggi yang diberi label langsung.
class MiniBarChart extends StatelessWidget {
  const MiniBarChart({super.key, required this.title, required this.bars, this.unit = '', this.minMax = 1});

  final String title;

  /// (label sumbu, nilai). Nilai null berarti sumber tidak memberi angka.
  final List<(String, num?)> bars;
  final String unit;

  /// Skala atas minimum, supaya angka yang sangat kecil tidak tampak penuh.
  final num minMax;

  static const double _plot = 88;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final values = [for (final b in bars) b.$2 ?? 0];
    final peak = values.fold<num>(0, (a, b) => b > a ? b : a);
    final top = peak > minMax ? peak : minMax;
    final peakIndex = peak > 0 ? values.indexOf(peak) : -1;
    Widget small(String s) => SizedBox(
          height: 18,
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(s, style: t.bodySmall?.copyWith(color: kMuted))),
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: t.bodySmall?.copyWith(color: kInk, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < bars.length; i++)
                Expanded(
                  child: Tooltip(
                    message: '${bars[i].$1}: ${bars[i].$2 ?? '-'}${bars[i].$2 == null ? '' : unit}',
                    triggerMode: TooltipTriggerMode.tap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        children: [
                          SizedBox(
                            height: _plot + 18,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (i == peakIndex) small('$peak$unit'),
                                Container(
                                  width: 22,
                                  height: values[i] <= 0 ? 0 : (_plot * values[i] / top).clamp(2, _plot).toDouble(),
                                  decoration: const BoxDecoration(
                                    color: kBlue,
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(height: 1, color: kLine),
                          small(bars[i].$1),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
