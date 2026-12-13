import 'package:flutter/material.dart';

import '../../app_info.dart';
import '../theme.dart';
import '../widgets/header_band.dart';
import '../widgets/ui_kit.dart';

/// Animasi pembuka singkat di atas halaman utama. Dilewati bila animasi perangkat dimatikan.
class Intro extends StatefulWidget {
  const Intro({super.key, required this.child});
  final Widget child;

  @override
  State<Intro> createState() => _IntroState();
}

class _IntroState extends State<Intro> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2300))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) setState(() {});
    })
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _part(double from, double to, [Curve curve = Curves.easeOutCubic]) => Interval(from, to, curve: curve).transform(_c.value);

  @override
  Widget build(BuildContext context) {
    final skip = _c.isCompleted || MediaQuery.of(context).disableAnimations;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!skip)
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _c.animateTo(1, duration: const Duration(milliseconds: 180)),
              child: Opacity(
                opacity: 1 - _part(0.86, 1, Curves.easeIn),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Opacity(
                      opacity: _part(0, 0.3),
                      child: Transform.translate(
                        offset: Offset(0, 70 * (1 - _part(0, 0.55))),
                        child: HeaderBand(child: SizedBox(width: double.infinity, height: MediaQuery.sizeOf(context).height + 80)),
                      ),
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Opacity(
                          opacity: _part(0.12, 0.32),
                          child: Transform.scale(scale: 0.6 + 0.4 * _part(0.12, 0.5, Curves.easeOutBack), child: Container(
                              width: 124,
                              height: 124,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(32)),
                              child: const LogoMark(size: 74),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Opacity(
                          opacity: _part(0.32, 0.55),
                          child: Transform.translate(
                            offset: Offset(0, 12 * (1 - _part(0.32, 0.6))),
                            child: Text(kAppName, style: headlineStyle(34, color: Colors.white).copyWith(decoration: TextDecoration.none)),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Opacity(
                          opacity: _part(0.55, 0.78),
                          child: Transform.translate(
                            offset: Offset(0, 8 * (1 - _part(0.55, 0.8))),
                            child: const Text(
                              'Data resmi MAGMA. Tetap berguna tanpa sinyal.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontFamily: 'Inter', color: Color(0xFFD7F3EE), fontSize: 15, fontWeight: FontWeight.w500, decoration: TextDecoration.none),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
