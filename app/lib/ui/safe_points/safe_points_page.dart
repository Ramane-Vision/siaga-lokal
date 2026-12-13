import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/safe_point.dart';
import '../../state/risk_controller.dart' show LoadStatus;
import '../../state/safe_points_controller.dart';
import '../../util/time_format.dart';
import '../motion/motion.dart';
import '../theme.dart';
import '../widgets/expandable_text.dart';
import '../widgets/source_stamp.dart';
import '../widgets/ui_kit.dart';
import 'safe_points_format.dart';

typedef UrlOpener = Future<bool> Function(Uri uri);

Future<bool> openExternally(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

enum _Filter { all, assembly, shelter, near }

/// Layar penuh titik kumpul terdekat: peta dengan penanda bernomor, rute ke titik terpilih,
/// dan daftar. Urutan mengikuti layanan (terdekat dulu); tidak ada skor atau peringkat buatan sendiri.
class SafePointsPage extends StatefulWidget {
  const SafePointsPage({
    super.key,
    required this.controller,
    this.clock = DateTime.now,
    this.opener = openExternally,
    this.showMap = true,
  });

  final SafePointsController controller;
  final DateTime Function() clock;
  final UrlOpener opener;

  /// Dimatikan oleh tes agar tidak memuat ubin dari jaringan.
  final bool showMap;

  @override
  State<SafePointsPage> createState() => _SafePointsPageState();
}

class _SafePointsPageState extends State<SafePointsPage> {
  _Filter _filter = _Filter.all;
  String? _selectedId;

  SafePointsController get c => widget.controller;

  bool _matches(SafePoint p) => switch (_filter) {
        _Filter.all => true,
        _Filter.assembly => p.kind == 'assembly_point',
        _Filter.shelter => p.kind == 'shelter',
        _Filter.near => p.distanceM <= 1000,
      };

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= kWide;
    final g = gutterFor(width);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: c,
          builder: (context, _) => SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: kMaxContent),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _topBar(context, g),
                    ..._content(context, wide, g),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context, double g) => Container(
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kLine))),
        padding: EdgeInsets.symmetric(horizontal: g),
        child: Row(
          children: [
            Semantics(
              button: true,
              label: 'Kembali',
              excludeSemantics: true,
              child: InkWell(
                onTap: () => Navigator.of(context).maybePop(),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56, minWidth: 48),
                  child: Align(
                    widthFactor: 1,
                    child: Text('←  KEMBALI', style: eyebrowStyle(size: 12)),
                  ),
                ),
              ),
            ),
            const Spacer(),
            const LogoMark(),
            if (MediaQuery.sizeOf(context).width >= 480 && MediaQuery.textScalerOf(context).scale(1) <= 1.2) ...[
              const SizedBox(width: 8),
              const Eyebrow('Siaga Lokal'),
            ],
          ],
        ),
      );

  List<Widget> _content(BuildContext context, bool wide, double g) {
    final stamp = c.envelope;
    final head = _head(context, wide, g);

    if (c.status == LoadStatus.idle || (c.status == LoadStatus.loading && stamp == null)) {
      return [head, _message(g, 'Mencari titik kumpul…')];
    }
    if (c.status == LoadStatus.error) {
      return [
        head,
        Cell(
          padding: EdgeInsets.fromLTRB(g, 24, g, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.error ?? 'Terjadi kesalahan.', style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 4),
              ArrowLink('Coba lagi', onTap: () {
                final lat = c.lat, lng = c.lng;
                if (lat != null && lng != null) c.load(lat, lng);
              }),
            ],
          ),
        ),
        _notice(context, g, stamp: null),
      ];
    }

    final data = stamp!.data;
    final shown = <({int n, SafePoint p})>[
      for (var i = 0; i < data.points.length; i++)
        if (_matches(data.points[i])) (n: i + 1, p: data.points[i]),
    ];
    final selected = shown.where((e) => e.p.id == _selectedId).firstOrNull ?? (shown.isEmpty ? null : shown.first);

    final map = widget.showMap ? _map(data, shown, selected, wide, g) : const SizedBox.shrink();
    final list = <Widget>[
      if (shown.isEmpty) ...[
        _message(g, data.isEmpty ? 'Tidak ada titik kumpul tercatat di OpenStreetMap dalam radius ${kSafePointsRadiusM ~/ 1000} km dari lokasi ini.' : 'Tidak ada titik untuk filter ini.'),
        if (!data.isEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(g, 0, g, 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ArrowLink('Tampilkan semua', onTap: () => setState(() => _filter = _Filter.all)),
            ),
          ),
      ] else
        for (final e in shown) _tile(context, e.n, e.p, data.origin, selected?.p.id == e.p.id, g),
    ];

    return [
      head,
      if (c.usingCache) _offlineNote(context, g, stamp.meta.fetchedAt),
      if (c.refreshing) _message(g, 'Memperbarui titik kumpul…'),
      if (wide)
        // Peta besar dan daftar sama tinggi; daftar bergulir sendiri agar peta tetap terlihat bersamanya.
        Builder(builder: (context) {
          final h = (MediaQuery.sizeOf(context).height - 120).clamp(640.0, 1000.0);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.showMap) Expanded(flex: 7, child: SizedBox(height: h, child: map)),
              Expanded(
                flex: 5,
                child: SizedBox(
                  height: h,
                  child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: list)),
                ),
              ),
            ],
          );
        })
      else ...[
        if (widget.showMap) SizedBox(height: 340, child: map),
        ...list,
      ],
      _notice(context, g, stamp: stamp, now: widget.clock()),
    ];
  }

  Widget _head(BuildContext context, bool wide, double g) {
    final n = c.points.length;
    final loaded = c.envelope != null;
    final km = kSafePointsRadiusM ~/ 1000;
    final title = !loaded
        ? 'Titik kumpul di sekitar Anda.'
        : n == 0
            ? 'Tidak ada titik tercatat dalam radius $km km.'
            : '${countWord(n)} titik dalam radius $km km.';
    return Padding(
      padding: EdgeInsets.fromLTRB(g, wide ? 56 : 40, g, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              const Eyebrow('Titik kumpul terdekat', color: kTeal),
              if (c.repository.isMock) const Eyebrow('Data tiruan', color: kAlert),
            ],
          ),
          const SizedBox(height: 14),
          Text(title, style: headlineStyle(wide ? 64 : 44)),
          if (loaded && n > 0) ...[
            const SizedBox(height: 24),
            // Wrap, bukan daftar geser: semua filter selalu terlihat di layar sempit.
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _chip('Semua', _Filter.all),
                _chip('Titik kumpul', _Filter.assembly),
                _chip('Shelter', _Filter.shelter),
                _chip('≤ 1 km', _Filter.near),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(String label, _Filter f) {
    final selected = _filter == f;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? kInk : Colors.white,
        shape: StadiumBorder(side: BorderSide(color: selected ? kInk : const Color(0xFFD4D4D8))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => setState(() => _filter = f),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label.toUpperCase(),
                    style: eyebrowStyle(color: selected ? Colors.white : kInk, weight: selected ? FontWeight.w700 : FontWeight.w500, size: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Permintaan gagal dan yang tampil adalah snapshot tersimpan: harus jelas bahwa ini data lama.
  Widget _offlineNote(BuildContext context, double g, DateTime fetchedAt) => Cell(
        padding: EdgeInsets.fromLTRB(g, 20, g, 20),
        child: Container(
          decoration: const BoxDecoration(border: Border(left: BorderSide(color: kAlert, width: 3))),
          padding: const EdgeInsets.only(left: 14),
          child: Text(
            'DATA LAMA. Tidak ada koneksi, ini titik tersimpan '
            '(diperbarui ${relativeAge(widget.clock(), fetchedAt)}, ${absoluteTime(fetchedAt)}). '
            'Bisa sudah tidak sesuai.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: kInk, height: 1.45),
          ),
        ),
      );

  Widget _message(double g, String text) => Cell(
        padding: EdgeInsets.fromLTRB(g, 24, g, 28),
        child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
      );

  Widget _map(SafePointsData data, List<({int n, SafePoint p})> shown, ({int n, SafePoint p})? sel, bool wide, double g) {
    final origin = data.origin;
    final pts = [origin, for (final e in shown) e.p.position];
    final route = sel?.p;

    // Tanpa rute dari layanan: garis lurus putus-putus, jelas bukan rute jalan.
    final routeLine = route == null ? null : (route.hasRoute ? route.route!.geometry : [origin, route.position]);
    final routeDashed = route != null && !route.hasRoute;
    final anyRoute = data.points.any((p) => p.hasRoute);

    return DecoratedBox(
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: kLine), bottom: BorderSide(color: kLine))),
      child: Semantics(
        label: 'Peta titik kumpul dengan penanda bernomor',
        child: FlutterMap(
          key: ValueKey('${_filter.name}/${shown.length}/${data.origin.latitude}/${data.origin.longitude}'),
          options: MapOptions(
            initialCenter: origin,
            initialZoom: 14,
            initialCameraFit: shown.isEmpty ? null : CameraFit.coordinates(coordinates: pts, padding: const EdgeInsets.all(56), maxZoom: 16),
            interactionOptions: InteractionOptions(
              flags: wide
                  ? InteractiveFlag.all & ~InteractiveFlag.rotate
                  : InteractiveFlag.pinchZoom | InteractiveFlag.pinchMove | InteractiveFlag.doubleTapZoom,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'id.siagalokal.siaga_lokal',
              maxNativeZoom: 19,
            ),
            // Garis rute digambar sendiri: PolylineLayer flutter_map 8.3 melempar assertion
            // "Infinite loop" saat melukis di web sehingga garisnya tidak tampil.
            if (routeLine != null) _RouteLayer(points: routeLine, dashed: routeDashed),
            MarkerLayer(markers: [
              Marker(point: origin, width: 36, height: 36, child: const _OriginDot()),
              for (final e in shown)
                Marker(
                  point: e.p.position,
                  width: 44,
                  height: 44,
                  child: _NumberPin(n: e.n, selected: sel?.p.id == e.p.id, label: e.p.name ?? kindLabel(e.p.kind), onTap: () => setState(() => _selectedId = e.p.id)),
                ),
            ]),
            // Atribusi OSM wajib (ODbL); rute dari OSRM disebut bila ada.
            Align(
              alignment: Alignment.bottomRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: const BoxDecoration(color: Color(0xE6FFFFFF), borderRadius: BorderRadius.only(topLeft: Radius.circular(8))),
                child: Text('© OpenStreetMap contributors${anyRoute ? ' · Rute: OSRM' : ''}', style: const TextStyle(fontSize: 11, color: kInk)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, int n, SafePoint p, LatLng origin, bool selected, double g) {
    final body = Theme.of(context).textTheme.bodyMedium?.copyWith(color: kMuted, height: 1.45);
    final route = p.route;
    final meta = p.hasRoute
        ? 'Rute ${distanceLabel(route!.distanceM)} · ${route.isWalking ? 'jalan kaki' : 'durasi rute'} ${durationLabel(route.durationS)}'
        : '${distanceLabel(p.distanceM)} · rute tidak tersedia (garis lurus)';
    final hasZone = p.zones.isNotEmpty;
    final zoneNote = hasZone
        ? 'Titik ini berada di zona: ${p.zones.map(zoneText).join('; ')}. Teks dari MAGMA.'
        : 'Zona MAGMA pada titik: tidak tercatat. Bukan jaminan aman, ikuti arahan petugas.';

    return Semantics(
      container: true,
      selected: selected,
      child: Cell(
        padding: EdgeInsets.zero,
        color: selected ? kSoft : null,
        child: InkWell(
          onTap: () => setState(() => _selectedId = p.id),
          child: Padding(
            padding: EdgeInsets.fromLTRB(g, 26, g, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Eyebrow('$n  ·  ${kindLabel(p.kind)}')),
                    const SizedBox(width: 12),
                    Semantics(
                      label: 'Jarak garis lurus ${distanceLabel(p.distanceM)}',
                      excludeSemantics: true,
                      child: Text(distanceLabel(p.distanceM), style: titleStyle(17, weight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(p.name ?? 'Titik kumpul (OpenStreetMap)', style: titleStyle(26)),
                const SizedBox(height: 8),
                Text(meta.toUpperCase(), style: eyebrowStyle(color: kMuted, weight: FontWeight.w500, size: 11)),
                const SizedBox(height: 14),
                Container(
                  decoration: BoxDecoration(border: Border(left: BorderSide(color: hasZone ? kAlert : kLine, width: 3))),
                  padding: const EdgeInsets.only(left: 14),
                  child: ExpandableText(zoneNote, style: body, maxLines: 2),
                ),
                const SizedBox(height: 6),
                ArrowLink('Buka navigasi', onTap: () => widget.opener(directionsUri(origin.latitude, origin.longitude, p))),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _notice(BuildContext context, double g, {required SafePointsEnvelope? stamp, DateTime? now}) {
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: kMuted, height: 1.5);
    return Cell(
      padding: EdgeInsets.fromLTRB(g, 26, g, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (stamp != null) ...[
            SourceStamp(meta: stamp.meta, now: now ?? widget.clock()),
            const SizedBox(height: 6),
            if (stamp.data.attribution.isNotEmpty) Padding(padding: const EdgeInsets.only(left: 18), child: Text(stamp.data.attribution.join(' · '), style: small)),
            const SizedBox(height: 6),
          ],
          Text(
            'Jarak: garis lurus. Rute: OSRM (perkiraan). Titik dari OpenStreetMap, belum tentu resmi BPBD. Ikuti arahan petugas.',
            style: small,
          ),
        ],
      ),
    );
  }
}

class _OriginDot extends StatelessWidget {
  const _OriginDot();

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        label: 'Lokasi Anda',
        child: Center(
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(shape: BoxShape.circle, color: kBlue.withValues(alpha: 0.18)),
            alignment: Alignment.center,
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(shape: BoxShape.circle, color: kBlue, border: Border.all(color: Colors.white, width: 2.5)),
            ),
          ),
        ),
      );
}

class _NumberPin extends StatelessWidget {
  const _NumberPin({required this.n, required this.selected, required this.label, required this.onTap});

  final int n;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        label: 'Titik $n, $label',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Center(
            child: Container(
              width: selected ? 38 : 32,
              height: selected ? 38 : 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? kInk : Colors.white,
                border: Border.all(color: kInk, width: 2),
              ),
              alignment: Alignment.center,
              child: Text('$n', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: selected ? Colors.white : kInk)),
            ),
          ),
        ),
      );
}

/// Garis rute di atas peta. Memakai kamera peta, jadi ikut bergeser dan zoom.
/// Garis tergambar dari lokasi pengguna ke titik kumpul, lalu sebuah titik berjalan di atasnya tiga kali.
/// Animasi berhenti sendiri dan dimatikan bila pengguna meminta gerak dikurangi.
class _RouteLayer extends StatefulWidget {
  const _RouteLayer({required this.points, required this.dashed});

  final List<LatLng> points;
  final bool dashed;

  @override
  State<_RouteLayer> createState() => _RouteLayerState();
}

class _RouteLayerState extends State<_RouteLayer> with SingleTickerProviderStateMixin {
  static const _drawSec = 1.4;
  static const _passSec = 2.4;
  static const _passes = 3;
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: ((_drawSec + _passSec * _passes) * 1000).round()));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void didUpdateWidget(_RouteLayer old) {
    super.didUpdateWidget(old);
    if (!listEquals(old.points, widget.points) && !reduceMotion(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final offsets = [for (final p in widget.points) camera.latLngToScreenOffset(p)];
    return IgnorePointer(
      child: SizedBox.expand(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final total = _drawSec + _passSec * _passes;
            final t = _c.value * total;
            final draw = (t / _drawSec).clamp(0.0, 1.0);
            final done = _c.isCompleted;
            final pass = t <= _drawSec || done ? null : ((t - _drawSec) % _passSec) / _passSec;
            return CustomPaint(painter: _RoutePainter(offsets, widget.dashed, draw: Curves.easeInOut.transform(draw), dot: pass == null ? null : Curves.easeInOut.transform(pass)));
          },
        ),
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  _RoutePainter(this.offsets, this.dashed, {this.draw = 1, this.dot});

  final List<Offset> offsets;
  final bool dashed;
  final double draw;
  final double? dot;

  @override
  void paint(Canvas canvas, Size size) {
    if (offsets.length < 2) return;
    final path = ui.Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (final o in offsets.skip(1)) {
      path.lineTo(o.dx, o.dy);
    }
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final metrics = path.computeMetrics().toList();
    final total = metrics.fold<double>(0, (a, m) => a + m.length);
    if (total == 0) return;
    var budget = total * draw;
    if (!dashed) {
      final shown = ui.Path();
      for (final m in metrics) {
        if (budget <= 0) break;
        shown.addPath(m.extractPath(0, budget.clamp(0.0, m.length).toDouble()), Offset.zero);
        budget -= m.length;
      }
      canvas.drawPath(shown, stroke(Colors.white, 9)); // tepi putih agar terbaca di atas peta ramai
      canvas.drawPath(shown, stroke(kBlue, 5));
    } else {
      final paint = stroke(kMuted, 3)..strokeCap = StrokeCap.butt;
      for (final m in metrics) {
        final end = budget.clamp(0.0, m.length).toDouble();
        for (double d = 0; d < end; d += 16) {
          canvas.drawPath(m.extractPath(d, (d + 8).clamp(0.0, end).toDouble()), paint);
        }
        budget -= m.length;
      }
    }
    if (dot != null) {
      var at = total * dot!;
      for (final m in metrics) {
        if (at <= m.length) {
          final pos = m.getTangentForOffset(at)?.position;
          if (pos != null) {
            canvas.drawCircle(pos, 11, Paint()..color = Colors.white);
            canvas.drawCircle(pos, 7, Paint()..color = dashed ? kMuted : kBlue);
          }
          break;
        }
        at -= m.length;
      }
    }
  }

  @override
  bool shouldRepaint(_RoutePainter old) => old.dashed != dashed || old.draw != draw || old.dot != dot || !listEquals(old.offsets, offsets);
}
