import 'package:flutter/material.dart';

import '../../app_info.dart';
import '../theme.dart';
import '../widgets/ui_kit.dart';

/// Animasi pembuka singkat di atas halaman utama. Dilewati bila animasi perangkat dimatikan.
class Intro extends StatefulWidget {
  const Intro({super.key, required this.child});
  final Widget child;

  @override
  State<Intro> createState() => _IntroState();
}

class _IntroState extends State<Intro> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))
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
            builder: (context, _) => Opacity(
              opacity: 1 - _part(0.8, 1, Curves.easeIn),
              child: ColoredBox(
                color: kCanvas,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Opacity(
                      opacity: _part(0, 0.25),
                      child: Transform.scale(scale: 0.6 + 0.4 * _part(0, 0.45, Curves.easeOutBack), child: const LogoMark(size: 112)),
                    ),
                    const SizedBox(height: 20),
                    Opacity(
                      opacity: _part(0.3, 0.55),
                      child: Transform.translate(
                        offset: Offset(0, 12 * (1 - _part(0.3, 0.6))),
                        child: Text(kAppName, style: headlineStyle(32).copyWith(decoration: TextDecoration.none)),
                      ),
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
