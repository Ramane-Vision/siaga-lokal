import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../models/envelope.dart';
import '../models/safe_point.dart';
import 'repository.dart' show RepositoryException;

/// Layanan titik aman belum tersedia (backend menjawab 503). Pesannya boleh langsung ditampilkan.
class SafePointsUnavailable extends RepositoryException {
  SafePointsUnavailable([super.message = 'Data titik kumpul belum tersedia saat ini.']);
}

abstract class SafePointsRepository {
  /// True bila data tiruan, bukan OpenStreetMap/MAGMA. UI wajib menampilkannya.
  bool get isMock;

  Future<SafePointsEnvelope> fetchSafePoints(double lat, double lng, {int radiusM = 3000, int limit = 5});
}

/// Memanggil backend Node `/api/safe-points`. Filter zona (`exclude`) diatur di backend
/// (SAFE_POINTS_EXCLUDE), bukan di klien.
class HttpSafePointsRepository implements SafePointsRepository {
  HttpSafePointsRepository(this.baseUrl, {http.Client? client}) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  @override
  bool get isMock => false;

  @override
  Future<SafePointsEnvelope> fetchSafePoints(double lat, double lng, {int radiusM = 3000, int limit = 5}) async {
    final uri = Uri.parse('$baseUrl/api/safe-points').replace(queryParameters: {
      'lat': lat.toStringAsFixed(5),
      'lng': lng.toStringAsFixed(5),
      'radius_m': '$radiusM',
      'limit': '$limit',
    });
    // Layanan di belakangnya memanggil Overpass dan OSRM, jadi batas waktu lebih longgar.
    final res = await _client.get(uri).timeout(const Duration(seconds: 30));
    if (res.statusCode == 503) throw SafePointsUnavailable();
    if (res.statusCode != 200) throw RepositoryException('Server menjawab ${res.statusCode}');

    final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return Envelope(
      data: SafePointsData.fromJson(Map<String, dynamic>.from(json['data'] as Map)),
      meta: Meta.fromJson(Map<String, dynamic>.from(json['meta'] as Map)),
    );
  }
}

/// Data TIRUAN untuk pengembangan layar. Titik dibangkitkan di sekitar lokasi yang diminta,
/// jadi selalu tampak dekat dengan tempat mana pun yang dipilih. Bukan data OpenStreetMap/MAGMA.
class MockSafePointsRepository implements SafePointsRepository {
  MockSafePointsRepository({this.failing = false, this.unavailable = false, this.delay = const Duration(milliseconds: 400)});

  /// Simulasi jaringan mati.
  bool failing;

  /// Simulasi layanan titik aman belum aktif (503).
  bool unavailable;
  final Duration delay;

  @override
  bool get isMock => true;

  // (selisih lintang, selisih bujur, jenis, nama, zona, rute tersedia)
  static const _specs = <(double, double, String, String?, bool, bool)>[
    (0.0070, 0.0040, 'assembly_point', 'CONTOH titik kumpul A', false, true),
    (-0.0120, 0.0090, 'shelter', null, true, true),
    (0.0160, -0.0130, 'assembly_point', 'CONTOH lapangan B', false, false),
    (-0.0180, -0.0150, 'shelter', 'CONTOH balai C', true, true),
    (0.0190, 0.0160, 'assembly_point', 'CONTOH titik kumpul D', false, true),
  ];

  @override
  Future<SafePointsEnvelope> fetchSafePoints(double lat, double lng, {int radiusM = 3000, int limit = 5}) async {
    await Future<void>.delayed(delay);
    if (unavailable) throw SafePointsUnavailable();
    if (failing) throw RepositoryException('Simulasi: tidak ada koneksi');

    const dist = Distance();
    final origin = LatLng(lat, lng);
    final points = <SafePoint>[];
    for (var i = 0; i < _specs.length; i++) {
      final s = _specs[i];
      final pos = LatLng(lat + s.$1, lng + s.$2);
      final straight = dist.as(LengthUnit.Meter, origin, pos).toDouble();
      if (straight > radiusM) continue;
      points.add(SafePoint(
        id: 'mock/${i + 1}',
        name: s.$4,
        kind: s.$3,
        lat: pos.latitude,
        lng: pos.longitude,
        distanceM: straight,
        zones: s.$5 ? const [SafePointZone(type: 'earthquake', label: 'CONTOH teks dari MAGMA', level: 'Rendah')] : const [],
        route: s.$6 ? _route(origin, pos, straight, walking: i == 0) : null,
      ));
    }
    points.sort((a, b) => a.distanceM.compareTo(b.distanceM));

    return Envelope(
      data: SafePointsData(
        origin: origin,
        points: points.take(limit).toList(),
        attribution: const ['DATA TIRUAN (bukan OpenStreetMap/MAGMA)'],
        generatedAt: DateTime.now(),
      ),
      meta: Meta(
        source: 'DATA TIRUAN (bukan OpenStreetMap/MAGMA)',
        fetchedAt: DateTime.now(),
        stale: false,
        disclaimer: kDefaultDisclaimer,
      ),
    );
  }

  /// Garis dengan satu tekukan agar tampak seperti jalan, bukan garis lurus.
  SafeRoute _route(LatLng a, LatLng b, double straight, {required bool walking}) {
    final bend = LatLng(a.latitude + (b.latitude - a.latitude) * 0.3, a.longitude + (b.longitude - a.longitude) * 0.8);
    final len = straight * 1.25;
    // Titik pertama memakai profil kaki, sisanya belum terverifikasi, agar kedua tampilan teruji.
    return SafeRoute(distanceM: len, durationS: len / 1.4, profile: walking ? 'foot' : 'unverified', geometry: [a, bend, b]);
  }
}
