import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../theme.dart';

/// Pita proporsi satu baris. Warnanya warna baku status gunung api Indonesia
/// (Normal hijau, Waspada kuning, Siaga oranye, Awas merah), bukan penilaian sendiri.
class LevelRibbon extends StatelessWidget {
  const LevelRibbon({super.key, required this.title, required this.parts});

  final String title;

  /// Dari level terendah ke tertinggi: (label, jumlah).
  final List<(String, int)> parts;

  static const _ramp = kLevelColors;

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
              _FlowBar(weights: [for (final p in parts) p.$2], colors: [for (var i = 0; i < parts.length; i++) color(i)]),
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
          GeserMendatar(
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
                                color: i == peakAt ? kTeal : Colors.white,
                                border: Border.all(color: kTeal, width: i == peakAt ? 0 : 1.5),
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

/// Baris yang bisa digeser ke samping dengan jari maupun mouse, dengan batang geser yang selalu terlihat.
/// Bawaan Flutter di browser hanya menerima roda mouse, jadi isi di luar layar tidak terjangkau lewat tarik-geser.
class GeserMendatar extends StatefulWidget {
  const GeserMendatar({super.key, required this.child});

  final Widget child;

  @override
  State<GeserMendatar> createState() => _GeserMendatarState();
}

class _GeserMendatarState extends State<GeserMendatar> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false, dragDevices: PointerDeviceKind.values.toSet()),
        child: RawScrollbar(
          controller: _scroll,
          thumbVisibility: true,
          thickness: 5,
          radius: const Radius.circular(99),
          thumbColor: kTeal.withAlpha(0x99),
          padding: EdgeInsets.zero, // bawaannya ikut tinggi menu bawah sehingga batang menimpa lingkaran
          child: SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(bottom: 14),
            child: widget.child,
          ),
        ),
      );
}

/// Pita proporsi yang mengalir: warna level menyatu halus, dengan gelombang pelan di atasnya.
/// Lebar tiap warna tetap sebanding dengan jumlahnya. Gelombang hanya hiasan dan berhenti sendiri.
class _FlowBar extends StatefulWidget {
  const _FlowBar({required this.weights, required this.colors});

  final List<int> weights;
  final List<Color> colors;

  @override
  State<_FlowBar> createState() => _FlowBarState();
}

class _FlowBarState extends State<_FlowBar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 5200));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, _) => SizedBox(
          height: 26,
          width: double.infinity,
          child: CustomPaint(painter: _FlowPainter(widget.weights, widget.colors, _c.value)),
        ),
      );
}

class _FlowPainter extends CustomPainter {
  _FlowPainter(this.weights, this.colors, this.t);

  final List<int> weights;
  final List<Color> colors;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final total = weights.fold<int>(0, (a, b) => a + b);
    if (total == 0) return;
    final w = size.width, h = size.height;
    final reveal = Curves.easeOutCubic.transform((t * 5200 / 1000).clamp(0.0, 1.0));
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w * reveal, h), const Radius.circular(13)));
    final pill = RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, h), const Radius.circular(13));
    canvas.clipRRect(pill);

    final cols = <Color>[], stops = <double>[];
    var acc = 0.0;
    final live = [for (var i = 0; i < weights.length; i++) if (weights[i] > 0) i];
    for (var n = 0; n < live.length; n++) {
      final i = live[n], share = weights[i] / total;
      final b = (share / 3).clamp(0.0, 0.05);
      final start = acc, end = acc + share;
      cols.add(colors[i]);
      stops.add(n == 0 ? 0 : start + b);
      cols.add(colors[i]);
      stops.add(n == live.length - 1 ? 1 : end - b);
      acc = end;
    }
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..shader = LinearGradient(colors: cols, stops: stops).createShader(Offset.zero & size));

    final phase = t < 1 ? t * 2 * 3.14159 * 2 : 0.0;
    for (final (amp, shift, alpha) in const [(3.5, 0.0, 0.34), (2.5, 2.1, 0.2)]) {
      final path = Path()..moveTo(0, h);
      for (var x = 0.0; x <= w; x += 3) {
        final y = h * 0.52 + amp * math.sin(x / w * 2 * 3.14159 * 1.7 - phase + shift);
        path.lineTo(x, y);
      }
      path
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(path, Paint()..color = Colors.white.withValues(alpha: alpha * 0.55));
      final line = Path();
      for (var x = 0.0; x <= w; x += 3) {
        final y = h * 0.52 + amp * math.sin(x / w * 2 * 3.14159 * 1.7 - phase + shift);
        x == 0 ? line.moveTo(x, y) : line.lineTo(x, y);
      }
      canvas.drawPath(line, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.6..color = Colors.white.withValues(alpha: alpha + 0.12));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FlowPainter old) => old.t != t || old.weights != weights;
}
