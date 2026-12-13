import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'motion.dart';

/// Isian cair di dasar kartu: permukaannya bergelombang pelan dan naik sampai `fraction` (0 sampai 1).
/// Tinggi isian hanya menggambarkan bagian dari total yang sudah diberikan sumber; gelombang berhenti sendiri.
class LiquidFill extends StatefulWidget {
  const LiquidFill({super.key, required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  State<LiquidFill> createState() => _LiquidFillState();
}

class _LiquidFillState extends State<LiquidFill> with SingleTickerProviderStateMixin {
  static const _ms = 4200;
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: _ms));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    reduceMotion(context) ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(painter: _LiquidPainter(widget.fraction, widget.color, _c.value)),
        ),
      );
}

class _LiquidPainter extends CustomPainter {
  _LiquidPainter(this.fraction, this.color, this.t);

  final double fraction;
  final Color color;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (fraction <= 0) return;
    final rise = Curves.easeOutCubic.transform((t * _LiquidFillState._ms / 1100).clamp(0.0, 1.0));
    final phase = t < 1 ? t * 2 * math.pi * 2.5 : 0.0;
    final top = size.height * (1 - fraction * rise);
    for (final (amp, shift, alpha) in [(4.0, 0.0, 0.20), (3.0, 1.9, 0.12)]) {
      final path = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width; x += 3) {
        path.lineTo(x, top + amp * math.sin(x / size.width * 2 * math.pi * 1.4 - phase + shift));
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: alpha));
    }
  }

  @override
  bool shouldRepaint(_LiquidPainter old) => old.t != t || old.fraction != fraction || old.color != color;
}

/// Jalur lengkung dari lokasi pengguna ke titik tujuan, tergambar sekali dengan titik yang meluncur.
/// Hanya hiasan: panjang jalur tidak mewakili jarak.
class FlowPath extends StatefulWidget {
  const FlowPath({super.key, this.height = 34});

  final double height;

  @override
  State<FlowPath> createState() => _FlowPathState();
}

class _FlowPathState extends State<FlowPath> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    reduceMotion(context) ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: widget.height,
        width: double.infinity,
        child: AnimatedBuilder(animation: _c, builder: (_, _) => CustomPaint(painter: _PathPainter(_c.value))),
      );
}

class _PathPainter extends CustomPainter {
  _PathPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final route = Path()
      ..moveTo(8, h / 2)
      ..cubicTo(w * 0.3, h * 0.02, w * 0.7, h * 0.98, w - 8, h / 2);
    canvas.drawPath(route, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..strokeCap = StrokeCap.round..color = kLine);
    final metric = route.computeMetrics().first;
    final p = Curves.easeInOutCubic.transform(t);
    final len = metric.length * p;
    canvas.drawPath(
      metric.extractPath(0, len),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(colors: [kInk, kTeal]).createShader(Offset.zero & size),
    );
    canvas.drawCircle(Offset(8, h / 2), 5, Paint()..color = kInk);
    canvas.drawCircle(Offset(w - 8, h / 2), 5, Paint()..color = kTeal);
    if (t < 1) {
      final tip = metric.getTangentForOffset(len)!.position;
      canvas.drawCircle(tip, 8, Paint()..color = kTeal.withValues(alpha: 0.25));
      canvas.drawCircle(tip, 4, Paint()..color = kTeal);
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) => old.t != t;
}
