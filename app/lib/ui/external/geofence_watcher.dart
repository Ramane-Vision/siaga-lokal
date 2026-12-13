import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../data/external_repository.dart';
import '../../models/geofence.dart';
import '../../services/event_notifier.dart';

/// Selama aplikasi terbuka dan lokasinya dari GPS: beri tahu saat masuk lingkaran bahaya,
/// di tab mana pun pengguna berada. Hanya aktif di Android bila notifikasi dinyalakan.
class GeofenceWatcher extends StatefulWidget {
  const GeofenceWatcher({super.key, required this.repository, required this.gps, required this.child});

  final ExternalRepository? repository;

  /// Titik GPS saat ini; null bila lokasi dipilih manual atau belum ada.
  final ({double lat, double lng})? gps;
  final Widget child;

  @override
  State<GeofenceWatcher> createState() => _GeofenceWatcherState();
}

class _GeofenceWatcherState extends State<GeofenceWatcher> {
  StreamSubscription<Position>? _sub;
  List<VolcanoZone> _zones = const [];
  ({double lat, double lng})? _loadedAt;

  @override
  void initState() {
    super.initState();
    _update();
  }

  @override
  void didUpdateWidget(GeofenceWatcher old) {
    super.didUpdateWidget(old);
    if (old.gps != widget.gps) _update();
  }

  void _update() {
    final gps = widget.gps;
    if (gps == null || widget.repository == null || !notificationsSupported) {
      _sub?.cancel();
      _sub = null;
      return;
    }
    _check(gps.lat, gps.lng);
    _sub ??= Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 100),
    ).listen((p) => _check(p.latitude, p.longitude), onError: (_) {});
  }

  Future<void> _check(double lat, double lng) async {
    final at = _loadedAt;
    // Daftar lingkaran dimuat ulang bila sudah bergeser sekitar 20 km.
    if (at == null || (at.lat - lat).abs() > 0.2 || (at.lng - lng).abs() > 0.2) {
      try {
        final env = await widget.repository!.fetchZones(lat, lng);
        // Arsip bukan kondisi terkini: jangan pernah memicu notifikasi dari data arsip.
        if (env.meta.archive) return;
        _zones = env.data;
        _loadedAt = (lat: lat, lng: lng);
      } catch (_) {
        return; // Tanpa jaringan: coba lagi pada posisi berikutnya.
      }
    }
    if (mounted) await notifyGeofence(_zones, lat, lng);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
