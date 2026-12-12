import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/envelope.dart';
import '../models/latest.dart';
import '../models/risk.dart';
import '../models/safe_point.dart';
import '../models/volcano_status.dart';

class SavedPlace {
  const SavedPlace(this.name, this.lat, this.lng);
  final String name;
  final double lat;
  final double lng;

  Map<String, dynamic> toJson() => {'name': name, 'lat': lat, 'lng': lng};
  factory SavedPlace.fromJson(Map<String, dynamic> j) =>
      SavedPlace(j['name'] as String, (j['lat'] as num).toDouble(), (j['lng'] as num).toDouble());
}

/// Penyimpanan lokal di perangkat: snapshot data terakhir (untuk mode semi-offline)
/// dan lokasi tersimpan. Tanpa akun, tidak ada data yang dikirim ke server.
class LocalStore {
  static const maxPlaces = 3;
  static const _placesKey = 'saved_places';
  static const _lastPlaceKey = 'last_place';

  /// Lokasi terakhir, agar data tersimpannya langsung tampil saat aplikasi dibuka tanpa jaringan.
  Future<void> saveLastPlace(SavedPlace place) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_lastPlaceKey, jsonEncode(place.toJson()));
  }

  Future<SavedPlace?> loadLastPlace() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_lastPlaceKey);
    if (raw == null) return null;
    try {
      return SavedPlace.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      return null;
    }
  }

  String _riskKey(double lat, double lng) => 'risk:${lat.toStringAsFixed(3)},${lng.toStringAsFixed(3)}';

  Future<void> saveRisk(double lat, double lng, RiskEnvelope e) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _riskKey(lat, lng),
      jsonEncode({'data': e.data.toJson(), 'meta': e.meta.toJson()}),
    );
  }

  Future<RiskEnvelope?> loadRisk(double lat, double lng) async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_riskKey(lat, lng));
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return Envelope(
        data: RiskData.fromJson(Map<String, dynamic>.from(j['data'] as Map)),
        meta: Meta.fromJson(Map<String, dynamic>.from(j['meta'] as Map)),
      );
    } catch (_) {
      return null; // snapshot rusak dianggap tidak ada
    }
  }

  // Titik kumpul disimpan per lokasi (dibulatkan 3 desimal, sekitar 110 m), seperti snapshot zona.
  String _safePointsKey(double lat, double lng) => 'safe:${lat.toStringAsFixed(3)},${lng.toStringAsFixed(3)}';

  Future<void> saveSafePoints(double lat, double lng, SafePointsEnvelope e) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_safePointsKey(lat, lng), jsonEncode({'data': e.data.toJson(), 'meta': e.meta.toJson()}));
  }

  Future<SafePointsEnvelope?> loadSafePoints(double lat, double lng) async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_safePointsKey(lat, lng));
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final data = SafePointsData.fromJson(Map<String, dynamic>.from(j['data'] as Map));
      // Daftar kosong tidak berguna sebagai cadangan offline.
      if (data.isEmpty) return null;
      return Envelope(data: data, meta: Meta.fromJson(Map<String, dynamic>.from(j['meta'] as Map)));
    } catch (_) {
      return null; // snapshot rusak dianggap tidak ada
    }
  }

  static const _latestKey = 'latest_events';

  Future<void> saveLatest(LatestEvents e) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_latestKey, jsonEncode(e.raw));
  }

  Future<LatestEvents?> loadLatest() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_latestKey);
    if (raw == null) return null;
    try {
      final e = LatestEvents.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
      return e.isEmpty ? null : e;
    } catch (_) {
      return null;
    }
  }

  static const _volcanoKey = 'volcano_status';

  Future<void> saveVolcanoStatus(VolcanoStatusEnvelope e) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_volcanoKey, jsonEncode({'data': e.data.toJson(), 'meta': e.meta.toJson()}));
  }

  Future<VolcanoStatusEnvelope?> loadVolcanoStatus() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_volcanoKey);
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final data = VolcanoStatusData.fromJson(Map<String, dynamic>.from(j['data'] as Map));
      if (data.isEmpty) return null;
      return Envelope(data: data, meta: Meta.fromJson(Map<String, dynamic>.from(j['meta'] as Map)));
    } catch (_) {
      return null;
    }
  }

  Future<List<SavedPlace>> loadPlaces() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_placesKey);
    if (raw == null) return [];
    try {
      return [
        for (final j in jsonDecode(raw) as List) SavedPlace.fromJson(Map<String, dynamic>.from(j as Map))
      ];
    } catch (_) {
      return [];
    }
  }

  /// Mengembalikan false bila sudah mencapai batas [maxPlaces].
  Future<bool> addPlace(SavedPlace place) async {
    final places = await loadPlaces();
    if (places.length >= maxPlaces) return false;
    places.add(place);
    await _savePlaces(places);
    return true;
  }

  Future<void> removePlace(int index) async {
    final places = await loadPlaces();
    if (index < 0 || index >= places.length) return;
    places.removeAt(index);
    await _savePlaces(places);
  }

  Future<void> _savePlaces(List<SavedPlace> places) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_placesKey, jsonEncode([for (final s in places) s.toJson()]));
  }
}
