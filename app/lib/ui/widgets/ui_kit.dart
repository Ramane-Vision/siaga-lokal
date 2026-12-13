import 'package:flutter/material.dart';

import '../theme.dart';

/// Label kecil huruf kapital berjarak lebar.
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color = kInk, this.weight = FontWeight.w700});
  final String text;
  final Color color;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: eyebrowStyle(color: color, weight: weight));
}

/// Tautan biru berhuruf kapital dengan panah. Area ketuk minimal 48 px.
class ArrowLink extends StatelessWidget {
  const ArrowLink(this.label, {super.key, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: 1,
              child: Text('${label.toUpperCase()}  →', style: eyebrowStyle(color: kBlue)),
            ),
          ),
        ),
      );
}

/// Sel berpembatas garis tipis seperti tata letak kolom di referensi (bukan kartu berbayang).
class Cell extends StatelessWidget {
  const Cell({
    super.key,
    required this.child,
    this.top = true,
    this.left = false,
    this.padding,
    this.color,
  });

  final Widget child;
  final bool top;
  final bool left;
  final EdgeInsetsGeometry? padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final g = gutterFor(width);
    // Ponsel: tiap blok jadi kartu bergaris tipis dengan jarak antar-blok, bukan garis penuh selebar layar.
    if (width < kWide) {
      // Material (bukan DecoratedBox) agar ListTile/ExpansionTile di dalamnya tetap menggambar efek ketuk dengan benar.
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
        child: Material(
          color: color ?? Colors.white,
          elevation: 3,
          shadowColor: const Color(0x33141413),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: kLine)),
          clipBehavior: Clip.antiAlias,
          child: Padding(padding: padding ?? const EdgeInsets.fromLTRB(18, 20, 18, 20), child: child),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: color,
        border: Border(
          top: top ? const BorderSide(color: kLine) : BorderSide.none,
          left: left ? const BorderSide(color: kLine) : BorderSide.none,
        ),
      ),
      padding: padding ?? EdgeInsets.symmetric(horizontal: g, vertical: 28),
      child: child,
    );
  }
}

/// Perisai kecil sebagai tanda aplikasi. Murni dekorasi.
/// Warna alas ikon aplikasi (sama dengan ikon peluncur Android dan ikon web).
const Color kLogoDark = Color(0xFF0B0B0C);

/// Logo seperti ikon di ponsel: alas hitam bersudut, perisai putih, puncak hitam, titik biru.
class LogoTile extends StatelessWidget {
  const LogoTile({super.key, this.size = 34});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: kLogoDark, borderRadius: BorderRadius.circular(size * 0.28)),
        child: LogoMark(size: size * 0.62),
      );
}

/// Perisai tanpa alas. Hanya terlihat di atas warna gelap; pakai [LogoTile] untuk tampilan lain.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 22});
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(width: size * 0.9, height: size, child: CustomPaint(painter: _MarkPainter())),
      );
}

class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final shield = Path()
      ..moveTo(w / 2, 0)
      ..lineTo(w, h * 0.16)
      ..lineTo(w, h * 0.55)
      ..cubicTo(w, h * 0.78, w * 0.74, h * 0.93, w / 2, h)
      ..cubicTo(w * 0.26, h * 0.93, 0, h * 0.78, 0, h * 0.55)
      ..lineTo(0, h * 0.16)
      ..close();
    canvas.drawPath(shield, Paint()..color = Colors.white);
    final peak = Path()
      ..moveTo(w * 0.24, h * 0.74)
      ..lineTo(w / 2, h * 0.40)
      ..lineTo(w * 0.76, h * 0.74)
      ..close();
    canvas.drawPath(peak, Paint()..color = kLogoDark);
    canvas.drawCircle(Offset(w / 2, h * 0.21), w * 0.075, Paint()..color = kBlue);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Pil kecil bergaris untuk tingkat/zona.
class LevelTag extends StatelessWidget {
  const LevelTag(this.text, {super.key, this.color = kAlert});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(text.toUpperCase(), style: eyebrowStyle(color: color, size: 10.5)),
      );
}
