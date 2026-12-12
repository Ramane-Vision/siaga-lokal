import 'dart:math' as math;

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

/// Titik lokasi berdenyut. Berhenti berdenyut bila pengguna meminta kurangi animasi.
class PulsingDot extends StatefulWidget {
  const PulsingDot({super.key, this.color = kInk});
  final Color color;

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  int _pulses = 0;

  /// Berdenyut beberapa kali lalu diam, supaya tidak menguras baterai dan tidak mengganggu tes.
  Future<void> _pulse() async {
    while (mounted && _pulses < 4) {
      _pulses++;
      await _c.forward(from: 0).orCancel.catchError((_) {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.stop();
    } else if (!_c.isAnimating && _pulses == 0) {
      _pulse();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        label: 'Lokasi terpilih',
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 18 + 30 * _c.value,
                height: 18 + 30 * _c.value,
                decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color.withValues(alpha: 0.22 * (1 - _c.value))),
              ),
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color, border: Border.all(color: Colors.white, width: 3)),
              ),
            ],
          ),
        ),
      );
}

/// Latar tipis di bagian atas layar: gradasi hangat dan garis kontur seperti lereng gunung yang memudar ke bawah.
/// Murni dekorasi (tanpa warna zona, tanpa aset), tidak menerima ketukan dan tidak dibaca pembaca layar.
class ContourBackdrop extends StatelessWidget {
  const ContourBackdrop({super.key, this.height = 420});
  final double height;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ExcludeSemantics(
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white, Color(0x00FFFFFF)],
            ).createShader(r),
            child: SizedBox(
              height: height,
              width: double.infinity,
              child: DecoratedBox(
                decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [kCanvas, Colors.white])),
                child: const CustomPaint(painter: _ContourFieldPainter()),
              ),
            ),
          ),
        ),
      );
}

class _ContourFieldPainter extends CustomPainter {
  const _ContourFieldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x12141413)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final c = Offset(size.width * 0.82, size.height * 0.22);
    for (var i = 1; i <= 9; i++) {
      final r = 26.0 * i;
      final path = Path();
      for (var a = 0; a <= 360; a += 6) {
        final t = a * math.pi / 180;
        final wobble = 1 + 0.07 * math.sin(3 * t + i * 0.7) + 0.04 * math.sin(5 * t - i);
        final p = c + Offset(math.cos(t) * r * 1.35 * wobble, math.sin(t) * r * wobble);
        a == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      path.close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Siluet pegunungan berlapis di dasar layar, seperti lereng gunung api dari jauh. Sangat pucat, hanya dekorasi.
class RidgeBackdrop extends StatelessWidget {
  const RidgeBackdrop({super.key, this.height = 230});
  final double height;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ExcludeSemantics(
          child: SizedBox(height: height, width: double.infinity, child: const CustomPaint(painter: _RidgePainter())),
        ),
      );
}

class _RidgePainter extends CustomPainter {
  const _RidgePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // (puncak x, tinggi puncak 0..1, lebar kaki, alfa, ada kawah)
    final layers = <(double, double, double, double, bool)>[
      (0.78, 0.62, 0.95, 0.035, true),
      (0.28, 0.46, 0.8, 0.05, false),
      (0.62, 0.3, 0.7, 0.07, false),
    ];
    for (final (cx, peak, base, alpha, crater) in layers) {
      final path = Path()..moveTo(0, h);
      final x0 = w * (cx - base / 2), x1 = w * (cx + base / 2);
      final py = h * (1 - peak);
      path.lineTo(x0.clamp(-w, w), h);
      path.cubicTo(w * (cx - base * 0.22), h, w * (cx - base * 0.1), py + (h - py) * 0.2, w * (cx - 0.03), py);
      if (crater) {
        path.lineTo(w * cx, py + 7);
        path.lineTo(w * (cx + 0.03), py);
      } else {
        path.lineTo(w * cx, py - 2);
      }
      path.cubicTo(w * (cx + base * 0.1), py + (h - py) * 0.2, w * (cx + base * 0.22), h, x1.clamp(-w, 2 * w), h);
      path.lineTo(w, h);
      path.close();
      canvas.drawPath(path, Paint()..color = const Color(0xFF141413).withValues(alpha: alpha));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
