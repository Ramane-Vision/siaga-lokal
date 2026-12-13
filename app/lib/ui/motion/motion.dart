import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Semua gerakan mengikuti pengaturan "kurangi animasi" di perangkat.
bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Memudar dan naik sedikit saat pertama tampil. `index` memberi jeda bertahap antar elemen.
/// Memakai satu pengendali animasi berbasis ticker (tanpa Timer), jadi aman untuk tes.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  static const _step = 60;
  static const _dur = 320;
  late final AnimationController _c;
  late final Animation<double> _t;

  @override
  void initState() {
    super.initState();
    final delay = (widget.index.clamp(0, 6)) * _step;
    _c = AnimationController(vsync: this, duration: Duration(milliseconds: _dur + delay));
    _t = CurvedAnimation(
      parent: _c,
      curve: Interval(delay / (_dur + delay), 1, curve: Curves.easeOutCubic),
    );
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return widget.child;
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (_, child) => Opacity(
        opacity: _t.value,
        child: Transform.translate(offset: Offset(0, 14 * (1 - _t.value)), child: child),
      ),
    );
  }
}

/// Angka yang menghitung naik ke nilai sebenarnya dan menyesuaikan bila nilai berubah.
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, required this.style});

  final int value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return Text('$value', style: style);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => Text('${v.round()}', style: style),
    );
  }
}

/// Kerangka muat berkilau. Hanya dipakai saat benar-benar memuat dari jaringan tanpa data tersimpan.
class SkeletonLines extends StatefulWidget {
  const SkeletonLines({super.key, this.lines = 3, this.semanticsLabel = 'Memuat'});

  final int lines;
  final String semanticsLabel;

  @override
  State<SkeletonLines> createState() => _SkeletonLinesState();
}

class _SkeletonLinesState extends State<SkeletonLines> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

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
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: widget.semanticsLabel,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) {
            final x = -1.0 + 3 * _c.value;
            return ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (r) => LinearGradient(
                begin: Alignment(x - 1, 0),
                end: Alignment(x + 1, 0),
                colors: const [Color(0xFFE3E3E6), Color(0xFFF3F3F4), Color(0xFFE3E3E6)],
              ).createShader(r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < widget.lines; i++)
                    Padding(
                      padding: EdgeInsets.only(bottom: i == widget.lines - 1 ? 0 : 10),
                      child: FractionallySizedBox(
                        widthFactor: i == widget.lines - 1 ? 0.6 : 1,
                        child: Container(height: 14, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(7))),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Transisi halaman: pudar dan geser sedikit. Tanpa gerakan bila animasi dikurangi.
Route<T> softRoute<T>(WidgetBuilder builder) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 260),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (context, _, _) => builder(context),
      transitionsBuilder: (context, anim, _, child) {
        if (reduceMotion(context)) return child;
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved), child: child),
        );
      },
    );

/// Kotak mengecil saat disentuh lalu memantul kembali, sebagai tanda aplikasi merespons sentuhan.
/// Tanpa `onTap`, kotak tetap bereaksi (hanya animasi); dengan `onTap`, ketukan juga memberi getar ringan.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.95});

  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (mounted && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: widget.onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                widget.onTap!();
              },
        child: AnimatedScale(
          scale: _down && !still ? widget.scale : 1,
          duration: Duration(milliseconds: still ? 0 : (_down ? 90 : 320)),
          curve: _down ? Curves.easeOut : Curves.easeOutBack,
          child: widget.child,
        ),
      ),
    );
  }
}
