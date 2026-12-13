import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../theme.dart';

/// Judul bagian dengan ikon berlatar gradien dan satu kalimat pengantar buatan kami sendiri.
/// Teks resmi MAGMA tidak pernah lewat sini; ini hanya bingkai agar bagian mudah dikenali.
class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.icon, required this.title, this.subtitle, this.color = kTeal});

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Semantics(
      header: true,
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: IconChip(icon: icon, color: color)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 2),
                Text(title, style: titleStyle(19, weight: FontWeight.w700)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: t.bodySmall?.copyWith(color: kMuted, height: 1.35)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class IconChip extends StatelessWidget {
  const IconChip({super.key, required this.icon, this.color = kTeal, this.size = 40});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.36),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color.withAlpha(0x2E), color.withAlpha(0x0F)],
          ),
          border: Border.all(color: color.withAlpha(0x33)),
        ),
        child: Icon(icon, size: size * 0.5, color: color),
      );
}

/// Pembungkus teks panjang: latar berwarna lembut dengan garis aksen di kiri, agar blok teks terasa
/// sebagai satu kesatuan dan bukan dinding kata.
class SoftPanel extends StatelessWidget {
  const SoftPanel({super.key, required this.child, this.color = kTeal, this.label, this.icon});

  final Widget child;
  final Color color;
  final String? label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Pressable(scale: 0.985, child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color.withAlpha(0x14), color.withAlpha(0x06)],
          ),
          border: Border.all(color: color.withAlpha(0x26)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              Positioned(left: 0, top: 0, bottom: 0, width: 4, child: ColoredBox(color: color.withAlpha(0xB0))),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (label != null) ...[
                      Row(
                        children: [
                          if (icon != null) ...[Icon(icon, size: 15, color: color), const SizedBox(width: 6)],
                          Flexible(child: Text(label!.toUpperCase(), style: eyebrowStyle(color: color, size: 11))),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                    child,
                  ],
                ),
              ),
            ],
          ),
        ),
      ));
}
