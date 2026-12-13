import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

/// Jarak maksimum (km) dari lokasi yang diminta ke lokasi contoh agar arsipnya boleh dipakai.
/// Lebih jauh dari ini, arsip tidak dipakai: lebih jujur menampilkan galat daripada data tempat lain.
const double kArsipMaksKm = 30;

const String kArsipAsset = 'assets/snapshot/snapshot.json';

/// Snapshot arsip: jawaban asli server yang diambil sekali dan dibundel di aplikasi
/// (lihat scripts/capture-snapshot.mjs). Hanya untuk dipakai saat server tidak terjangkau.
class ArchiveSnapshot {
  ArchiveSnapshot(this._json);

  final Map<String, dynamic> _json;

  static Future<ArchiveSnapshot> fromAsset() async =>
      ArchiveSnapshot(jsonDecode(await rootBundle.loadString(kArsipAsset)) as Map<String, dynamic>);

  DateTime get capturedAt => DateTime.parse(_json['captured_at'] as String).toLocal();

  /// Jawaban arsip untuk satu permintaan GET `/api/...`, atau null bila tidak ada yang cocok.
  /// Isinya sudah diberi penanda `stale: true` dan `archive: true`; waktu ambil aslinya dipertahankan.
  String? lookup(Uri uri) {
    final path = uri.path;
    Object? found;
    final global = _json['global'] as Map<String, dynamic>;
    if (global.containsKey(path)) {
      found = global[path];
    } else if (path == '/api/volcano/report') {
      final nama = uri.queryParameters['nama']?.toLowerCase();
      found = nama == null ? null : (_json['reports'] as Map<String, dynamic>)[nama];
    } else {
      final lat = double.tryParse(uri.queryParameters['lat'] ?? '');
      final lng = double.tryParse(uri.queryParameters['lng'] ?? '');
      if (lat == null || lng == null) return null;
      Map<String, dynamic>? best;
      var bestKm = double.infinity;
      for (final p in _json['places'] as List) {
        final km = _km(lat, lng, (p['lat'] as num).toDouble(), (p['lng'] as num).toDouble());
        if (km < bestKm) {
          bestKm = km;
          best = p as Map<String, dynamic>;
        }
      }
      if (best == null || bestKm > kArsipMaksKm) return null;
      found = (best['responses'] as Map<String, dynamic>)[path];
    }
    if (found == null) return null;
    return jsonEncode(_tandai(found));
  }

  static Object? _tandai(Object? v) {
    if (v is Map) {
      final m = <String, dynamic>{for (final e in v.entries) e.key as String: _tandai(e.value)};
      final meta = m['meta'];
      if (meta is Map<String, dynamic> && meta.containsKey('fetched_at')) {
        m['meta'] = {...meta, 'stale': true, 'archive': true};
      }
      return m;
    }
    if (v is List) return [for (final e in v) _tandai(e)];
    return v;
  }

  static double _km(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - lat1), dLng = rad(lng2 - lng1);
    final a = math.pow(math.sin(dLat / 2), 2) + math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
    return 2 * r * math.asin(math.sqrt(a));
  }
}

/// Klien HTTP yang jatuh ke snapshot arsip bila server tidak terjangkau.
/// Hanya GET ke `$baseUrl/api/...`. Jawaban server selalu diutamakan; arsip dipakai hanya saat
/// permintaan gagal (tidak ada jaringan, waktu habis, 5xx, atau 429) DAN ada arsip yang cocok.
/// Kode 4xx lain (mis. 400 untuk koordinat salah) diteruskan apa adanya.
class ArchiveClient extends http.BaseClient {
  ArchiveClient(this._inner, this.baseUrl, this._snapshot);

  final http.Client _inner;
  final String baseUrl;
  final Future<ArchiveSnapshot> Function() _snapshot;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final url = request.url;
    if (request.method != 'GET' || !url.toString().startsWith('$baseUrl/api/')) return _inner.send(request);
    // Sedikit lebih pendek dari batas waktu pemanggil, supaya arsip sempat dipakai sebelum pemanggil menyerah.
    final limit = switch (url.path) {
      '/api/safe-points' => const Duration(seconds: 27),
      '/api/volcano/report' || '/api/volcano/distances' => const Duration(seconds: 17),
      _ => const Duration(seconds: 12),
    };
    http.StreamedResponse? res;
    Object? galat;
    StackTrace? jejak;
    try {
      res = await _inner.send(request).timeout(limit);
      if (res.statusCode == 200 || (res.statusCode < 500 && res.statusCode != 429)) return res;
    } catch (e, st) {
      galat = e;
      jejak = st;
    }
    final body = await _arsip(url);
    if (body == null) {
      if (res != null) return res;
      Error.throwWithStackTrace(galat!, jejak!); // pemanggil menerima galat aslinya
    }
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      200,
      headers: {'content-type': 'application/json; charset=utf-8', 'x-siaga-arsip': '1'},
      request: request,
    );
  }

  Future<String?> _arsip(Uri url) async {
    try {
      return (await _snapshot()).lookup(url);
    } catch (_) {
      return null;
    }
  }
}
