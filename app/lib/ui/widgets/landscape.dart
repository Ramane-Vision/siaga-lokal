import 'package:flutter/material.dart';

/// Siluet gunung, gelombang, dan retakan berwarna abu-abu sebagai penutup halaman,
/// terinspirasi gaya materi kegiatan. Murni dekorasi, tanpa makna data.
class Landscape extends StatelessWidget {
  const Landscape({super.key});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(height: 96, width: double.infinity, child: CustomPaint(painter: _LandscapePainter())),
    );
  }
}

class _LandscapePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final far = Paint()..color = const Color(0xFFE3E1D6);
    final near = Paint()..color = const Color(0xFFD2CFC1);
    final w = s.width, h = s.height;

    // Gunung api di kiri (puncak terpotong).
    canvas.drawPath(
      Path()
        ..moveTo(0, h)
        ..lineTo(0, h * 0.55)
        ..lineTo(w * 0.10, h * 0.30)
        ..lineTo(w * 0.14, h * 0.38)
        ..lineTo(w * 0.26, h * 0.62)
        ..lineTo(w * 0.40, h * 0.78)
        ..lineTo(w * 0.40, h)
        ..close(),
      far,
    );
    // Perbukitan di kanan.
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.35, h)
        ..quadraticBezierTo(w * 0.55, h * 0.55, w * 0.72, h * 0.72)
        ..quadraticBezierTo(w * 0.86, h * 0.35, w, h * 0.45)
        ..lineTo(w, h)
        ..close(),
      far,
    );
    // Gelombang depan.
    final wave = Path()..moveTo(0, h * 0.82);
    for (var i = 0; i < 4; i++) {
      final x0 = w * i / 4;
      wave.quadraticBezierTo(x0 + w * 0.0625, h * 0.62, x0 + w * 0.125, h * 0.82);
      wave.quadraticBezierTo(x0 + w * 0.1875, h * 1.0, x0 + w * 0.25, h * 0.82);
    }
    wave
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(wave, near);
    // Retakan.
    final crack = Paint()
      ..color = const Color(0xFFB5B2A3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.42, h)
        ..lineTo(w * 0.46, h * 0.9)
        ..lineTo(w * 0.44, h * 0.82)
        ..lineTo(w * 0.50, h * 0.72),
      crack,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
