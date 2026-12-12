import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../theme.dart';

enum Sky { cerah, malamCerah, berawan, kabut, gerimis, hujan, petir }

/// Kode cuaca WMO dari model diterjemahkan ke gambar; tidak ada tafsiran bahaya.
Sky skyFrom(int? code, {bool? day, num? rain}) {
  if (code != null && code >= 95) return Sky.petir;
  if (code != null && code >= 51 && code <= 57) return Sky.gerimis;
  if (code != null && ((code >= 61 && code <= 67) || (code >= 80 && code <= 82))) return Sky.hujan;
  if (code == 45 || code == 48) return Sky.kabut;
  if (code == 2 || code == 3) return Sky.berawan;
  if (code == null && (rain ?? 0) > 0) return Sky.hujan;
  return day == false ? Sky.malamCerah : Sky.cerah;
}

String skyLabel(Sky s) => switch (s) {
      Sky.cerah || Sky.malamCerah => 'Cerah',
      Sky.berawan => 'Berawan',
      Sky.kabut => 'Berkabut',
      Sky.gerimis => 'Gerimis',
      Sky.hujan => 'Hujan',
      Sky.petir => 'Hujan petir',
    };

/// Gambar cuaca bergerak. Diam bila perangkat meminta "kurangi animasi".
class WeatherAnimation extends StatefulWidget {
  const WeatherAnimation({super.key, required this.sky, this.size = 64});

  final Sky sky;
  final double size;

  @override
  State<WeatherAnimation> createState() => _WeatherAnimationState();
}

class _WeatherAnimationState extends State<WeatherAnimation> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 4));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(size: Size.square(widget.size), painter: _SkyPainter(widget.sky, _c)),
        ),
      );
}

class _SkyPainter extends CustomPainter {
  _SkyPainter(this.sky, this.t) : super(repaint: t);

  final Sky sky;
  final Animation<double> t;

  static const _sun = Color(0xFFF2A900);
  static const _moon = Color(0xFF7C8199);
  static const _cloud = Color(0xFF9AA1AC);
  static const _storm = Color(0xFF5F6673);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64);
    final v = t.value;
    final wave = math.sin(v * 2 * math.pi);
    switch (sky) {
      case Sky.cerah:
        final ray = Paint()
          ..color = _sun
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4 + v * math.pi / 2;
          final d = Offset(math.cos(a), math.sin(a));
          canvas.drawLine(const Offset(32, 32) + d * 20, const Offset(32, 32) + d * (26 + wave), ray);
        }
        canvas.drawCircle(const Offset(32, 32), 14, Paint()..color = _sun);
      case Sky.malamCerah:
        final crescent = Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: const Offset(30, 32), radius: 18)),
          Path()..addOval(Rect.fromCircle(center: const Offset(40, 25), radius: 16)),
        );
        canvas.drawPath(crescent, Paint()..color = _moon);
        for (final (i, p) in const [Offset(48, 16), Offset(52, 38), Offset(40, 52)].indexed) {
          final glow = 0.5 + 0.5 * math.sin((v + i / 3) * 2 * math.pi);
          canvas.drawCircle(p, 1.2 + glow, Paint()..color = _moon.withValues(alpha: 0.35 + 0.65 * glow));
        }
      case Sky.berawan:
        _drawCloud(canvas, Offset(wave * 3, 6), _cloud);
      case Sky.kabut:
        _drawCloud(canvas, const Offset(0, -4), _cloud);
        final line = Paint()
          ..color = _cloud
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 3; i++) {
          final dx = math.sin((v + i / 3) * 2 * math.pi) * 5;
          canvas.drawLine(Offset(16 + dx, 44.0 + i * 7), Offset(48 + dx, 44.0 + i * 7), line);
        }
      case Sky.gerimis:
      case Sky.hujan:
      case Sky.petir:
        _drawCloud(canvas, const Offset(0, -6), sky == Sky.petir ? _storm : _cloud);
        final drop = Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < (sky == Sky.gerimis ? 2 : 4); i++) {
          final f = (v * 4 + i * 0.27) % 1;
          final p = Offset((sky == Sky.gerimis ? 26.0 : 20.0) + i * (sky == Sky.gerimis ? 12 : 8), 40 + f * 18);
          drop.color = kBlue.withValues(alpha: 1 - f * 0.8);
          canvas.drawLine(p, p + const Offset(-2, 5), drop);
        }
        // Satu kilat singkat tiap putaran (4 detik), jauh di bawah batas kedip 3 kali per detik.
        if (sky == Sky.petir && v > 0.5 && v < 0.62) {
          final bolt = Path()..addPolygon(const [Offset(34, 34), Offset(27, 47), Offset(33, 47), Offset(29, 60), Offset(41, 43), Offset(34, 43), Offset(39, 34)], true);
          canvas.drawPath(bolt, Paint()..color = _sun);
        }
    }
  }

  void _drawCloud(Canvas canvas, Offset shift, Color color) {
    final p = Path()
      ..addOval(Rect.fromCircle(center: const Offset(22, 30) + shift, radius: 11))
      ..addOval(Rect.fromCircle(center: const Offset(35, 25) + shift, radius: 14))
      ..addOval(Rect.fromCircle(center: const Offset(46, 31) + shift, radius: 10))
      ..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(12 + shift.dx, 28 + shift.dy, 42, 14), const Radius.circular(7)));
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.sky != sky;
}
