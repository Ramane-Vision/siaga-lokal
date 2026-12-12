import 'package:flutter/material.dart';

import '../theme.dart';

/// Grafik garis tipis satu seri dengan isian pucat dan satu titik di nilai tertinggi.
/// Nilai null digambar sebagai nol. Dekorasi saja: angkanya dibaca dari teks di sebelahnya.
class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, this.minTop = 1, this.height = 56, this.color = kInk});

  final Color color;

  final List<num?> values;

  /// Skala atas minimum, supaya angka sangat kecil tidak tampak penuh.
  final num minTop;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(painter: _SparkPainter([for (final v in values) (v ?? 0).toDouble()], minTop.toDouble(), color)),
        ),
      );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.v, this.minTop, this.color);
  final Color color;
  final List<double> v;
  final double minTop;

  @override
  void paint(Canvas canvas, Size size) {
    if (v.length < 2) return;
    final peak = v.reduce((a, b) => a > b ? a : b);
    final top = peak > minTop ? peak : minTop;
    const pad = 6.0;
    Offset pt(int i) => Offset(pad + (size.width - 2 * pad) * i / (v.length - 1), size.height - pad - (size.height - 2 * pad) * v[i] / top);

    final base = Paint()
      ..color = kLine
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, size.height - pad), Offset(size.width, size.height - pad), base);

    final line = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < v.length; i++) {
      final a = pt(i - 1), b = pt(i), mx = (a.dx + b.dx) / 2;
      line.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }
    final area = Path.from(line)
      ..lineTo(pt(v.length - 1).dx, size.height - pad)
      ..lineTo(pt(0).dx, size.height - pad)
      ..close();
    canvas.drawPath(area, Paint()..color = color.withValues(alpha: 0.16));
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    if (peak > 0) {
      final p = pt(v.indexOf(peak));
      canvas.drawCircle(p, 4.5, Paint()..color = Colors.white);
      canvas.drawCircle(p, 3, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _SparkPainter o) => o.v != v || o.minTop != minTop || o.color != color;
}
