import 'package:flutter/material.dart';

import '../theme.dart';

/// Garis kontur topografi tipis di sudut kanan atas kartu. Murni dekorasi, tanpa aset dan tanpa warna tingkat KRB.
class TopographicContourPainter extends CustomPainter {
  const TopographicContourPainter({this.color = const Color(0x14141413)});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 1; i <= 4; i++) {
      final s = i * 34.0;
      final path = Path()
        ..moveTo(size.width - s * 1.45, 0)
        ..cubicTo(size.width - s * 1.35, s * 0.55, size.width - s * 0.65, s * 0.85, size.width, s * 1.05);
      canvas.drawPath(path, line);
    }
    final cross = Paint()
      ..color = color
      ..strokeWidth = 1;
    final cx = size.width - 24;
    canvas.drawLine(Offset(cx - 5, 24), Offset(cx + 5, 24), cross);
    canvas.drawLine(Offset(cx, 19), Offset(cx, 29), cross);
  }

  @override
  bool shouldRepaint(covariant TopographicContourPainter old) => old.color != color;
}

/// Ikon dalam kotak 36 px berbingkai, agar semua ikon kartu seragam.
class CivicIconBadge extends StatelessWidget {
  const CivicIconBadge({super.key, required this.icon, this.color = kInk, this.border = kLine});
  final IconData icon;
  final Color color;
  final Color border;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: kSoft,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border),
          ),
          child: Icon(icon, size: 19, color: color),
        ),
      );
}

/// Pemisah putus-putus bergaya sobekan tiket.
class DashedDivider extends StatelessWidget {
  const DashedDivider({super.key});

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
        child: SizedBox(height: 1, width: double.infinity, child: CustomPaint(painter: _DashPainter())),
      );
}

class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFC8C8C2)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, 0), Offset((x + 5).clamp(0, size.width), 0), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
