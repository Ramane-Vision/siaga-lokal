import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../models/risk.dart';
import '../theme.dart';

/// Diagram hero: titik pengguna di tengah, empat jenis bahaya di sekelilingnya.
/// Setiap simpul hanya menunjukkan apakah MAGMA MENCATAT zona jenis itu di titik pengguna.
/// Cincin murni dekorasi: tidak menggambarkan jarak, dan tidak ada angka atau label buatan sendiri.
class HazardOrbit extends StatelessWidget {
  const HazardOrbit({super.key, required this.zones, required this.loaded});

  final List<HazardZone> zones;

  /// False saat belum ada data (memuat/galat): simpul netral tanpa keterangan.
  final bool loaded;

  static const _kinds = [
    (HazardKind.volcano, 'Gunung api', LucideIcons.mountain, Alignment(-0.92, -0.78)),
    (HazardKind.groundMovement, 'Gerakan tanah', Icons.landslide, Alignment(0.92, -0.78)),
    (HazardKind.earthquake, 'Gempa bumi', LucideIcons.activity, Alignment(-0.92, 0.82)),
    (HazardKind.tsunami, 'Tsunami', LucideIcons.waves, Alignment(0.92, 0.82)),
  ];

  @override
  Widget build(BuildContext context) {
    final present = {for (final z in zones) if (!z.modelOverlay) z.kind}..remove(null);
    final summary = !loaded
        ? 'Ringkasan jenis bahaya belum tersedia.'
        : present.isEmpty
            ? 'Tidak ada zona rawan tercatat di titik ini.'
            : 'Zona tercatat di titik ini: ${[
                for (final k in _kinds)
                  if (present.contains(k.$1)) k.$2
              ].join(', ')}.';
    return Semantics(
      label: summary,
      container: true,
      child: ExcludeSemantics(
        child: AspectRatio(
          aspectRatio: 1.08,
          child: Stack(
            children: [
              const Positioned.fill(child: CustomPaint(painter: _RingsPainter())),
              Align(
                alignment: const Alignment(0, 0.2),
                child: Text('ANDA', style: eyebrowStyle(color: kBlue, size: 10)),
              ),
              for (final k in _kinds)
                Align(
                  alignment: k.$4,
                  child: _Node(
                    icon: k.$3,
                    label: k.$2,
                    state: !loaded ? _NodeState.unknown : (present.contains(k.$1) ? _NodeState.present : _NodeState.absent),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _NodeState { unknown, present, absent }

class _Node extends StatelessWidget {
  const _Node({required this.icon, required this.label, required this.state});
  final IconData icon;
  final String label;
  final _NodeState state;

  @override
  Widget build(BuildContext context) {
    final on = state == _NodeState.present;
    return SizedBox(
      width: 104,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on ? kInk : kSoft,
              border: Border.all(color: on ? kInk : kLine),
              boxShadow: on
                  ? const [BoxShadow(color: Color(0x33000000), blurRadius: 14, offset: Offset(0, 6))]
                  : const [BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, 4))],
            ),
            child: Icon(icon, size: 22, color: on ? Colors.white : kMuted),
          ),
          const SizedBox(height: 8),
          Text(label.toUpperCase(), textAlign: TextAlign.center, style: eyebrowStyle(size: 10)),
          if (state != _NodeState.unknown) ...[
            const SizedBox(height: 3),
            Text(
              on ? 'TERCATAT' : 'TIDAK TERCATAT',
              textAlign: TextAlign.center,
              style: eyebrowStyle(color: on ? kAlert : kMuted, weight: FontWeight.w600, size: 9.5),
            ),
          ],
        ],
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height / 2);
    final r = math.min(s.width, s.height);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFFD2D2D7);
    for (final f in const [0.17, 0.29, 0.41]) {
      canvas.drawCircle(c, r * f, line);
    }
    for (final deg in const [-26.0, 32.0]) {
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..rotate(deg * math.pi / 180)
        ..drawOval(Rect.fromCenter(center: Offset.zero, width: r * 0.84, height: r * 0.3), line)
        ..restore();
    }
    canvas.drawCircle(c, 13, Paint()..color = kBlue.withValues(alpha: 0.16));
    canvas.drawCircle(c, 5.5, Paint()..color = kBlue);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
