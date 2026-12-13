import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Lebar isi maksimum di layar lebar (tablet, laptop). Pita latar tetap selebar layar.
const double kContentMax = 760;

/// Layar sangat lebar (laptop): isi dibuat dua kolom dan boleh lebih lebar.
const double kTwoColumnFrom = 1180;
const double kContentMaxWide = 1120;

double contentMaxFor(double width) => width >= kTwoColumnFrom ? kContentMaxWide : kContentMax;

/// Kepala teal gelap dengan garis kontur dan siluet gunung. Semua hiasan, tanpa arti data.
class HeaderBand extends StatelessWidget {
  const HeaderBand({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [kDeep, kDeepTeal, kTeal],
            stops: [0, 0.58, 1],
          ),
        ),
        // ClipRect: punggungan tidak boleh tergambar keluar pita (mis. ke menu samping).
        child: ClipRect(
          child: CustomPaint(
            painter: const _Ridges(),
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: 1,
              child: ConstrainedBox(constraints: BoxConstraints(maxWidth: contentMaxFor(MediaQuery.sizeOf(context).width)), child: child),
            ),
          ),
        ),
      );
}

class _Ridges extends CustomPainter {
  const _Ridges();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, k = math.min(w / 390, 1.8);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0x245EEAD4);
    for (final y in const [42.0, 76.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(-20, y)
          ..cubicTo(60 * k, y - 24, 130 * k, y + 30, 210 * k, y + 6)
          ..cubicTo(280 * k, y - 14, 340 * k, y + 14, w + 20, y - 8),
        line,
      );
    }
    final cross = Paint()
      ..strokeWidth = 1.2
      ..color = const Color(0x3D5EEAD4);
    for (final p in [Offset(36 * k, 32), Offset(210 * k, 92), Offset(348 * k, 48)]) {
      canvas.drawLine(p.translate(-4, 0), p.translate(4, 0), cross);
      canvas.drawLine(p.translate(0, -4), p.translate(0, 4), cross);
    }
    // Siluet diulang (selang-seling dibalik agar sambungannya mulus) sampai memenuhi lebar layar.
    Path ridge(List<Offset> pts) {
      final path = Path()..moveTo(-10, h - pts.first.dy);
      final tile = 400 * k;
      for (var t = 0; t * tile < w + tile; t++) {
        final flip = t.isOdd;
        for (final p in flip ? pts.reversed : pts) {
          final x = flip ? 400 - p.dx : p.dx;
          path.lineTo(x * k + t * tile, h - p.dy);
        }
      }
      return path
        ..lineTo(w + tile, h)
        ..lineTo(-10, h)
        ..close();
    }

    canvas.drawPath(ridge(const [Offset(0, 8), Offset(70, 62), Offset(135, 34), Offset(232, 106), Offset(315, 48), Offset(400, 82)]),
        Paint()..color = const Color(0x5A0D2B2E));
    canvas.drawPath(ridge(const [Offset(0, 4), Offset(95, 48), Offset(175, 22), Offset(268, 78), Offset(355, 34), Offset(400, 54)]),
        Paint()..color = const Color(0x730D2B2E));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Latar kertas peta: kisi survei bertanda silang dan garis kontur samar.
class MapPaper extends StatelessWidget {
  const MapPaper({super.key});

  @override
  Widget build(BuildContext context) => const IgnorePointer(
        child: ExcludeSemantics(
          child: RepaintBoundary(child: CustomPaint(painter: _Paper(), child: SizedBox.expand())),
        ),
      );
}

class _Paper extends CustomPainter {
  const _Paper();

  @override
  void paint(Canvas canvas, Size size) {
    const step = 48.0;
    final grid = Paint()..color = const Color(0x0D141413);
    final mark = Paint()..color = const Color(0x1F141413);
    for (var x = 0.0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = 0.0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
      for (var x = 0.0; x <= size.width; x += step) {
        canvas.drawLine(Offset(x - 3, y), Offset(x + 3, y), mark);
        canvas.drawLine(Offset(x, y - 3), Offset(x, y + 3), mark);
      }
    }
    final contour = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0x33B5B0A1);
    var i = 0;
    for (var y = 260.0; y < size.height; y += 70, i++) {
      contour.strokeWidth = i % 4 == 3 ? 1.8 : 1.1;
      final path = Path()..moveTo(-20, y);
      for (var x = -20.0; x <= size.width + 20; x += 12) {
        path.lineTo(x, y + 20 * math.sin(x / 62 + i * 0.35) - x * 0.04);
      }
      canvas.drawPath(path, contour);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
