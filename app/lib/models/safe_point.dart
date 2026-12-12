import 'package:latlong2/latlong.dart';

import 'envelope.dart';
import 'risk.dart' show HazardKind;

/// Titik kumpul/shelter terdekat dari `/api/safe-points` (kontrak: docs/layanan-titik-aman.md).
/// Teks zona (`label`, `level`) berasal dari MAGMA dan ditampilkan apa adanya.

HazardKind? hazardKindFromApi(String? type) => switch (type) {
      'volcano' => HazardKind.volcano,
      'ground_movement' => HazardKind.groundMovement,
      'earthquake' => HazardKind.earthquake,
      'tsunami' => HazardKind.tsunami,
      _ => null,
    };

/// Zona resmi MAGMA yang mencakup titik. Daftar kosong berarti TIDAK TERCATAT zona di titik itu,
/// bukan "aman".
class SafePointZone {
  const SafePointZone({required this.type, this.label, this.level});

  /// Nilai mentah dari API: volcano, ground_movement, earthquake, tsunami.
  final String type;
  final String? label;
  final String? level;

  HazardKind? get kind => hazardKindFromApi(type);

  factory SafePointZone.fromJson(Map<String, dynamic> j) => SafePointZone(
        type: j['type'] as String? ?? '',
        label: j['label'] as String?,
        level: j['level'] as String?,
      );

  Map<String, dynamic> toJson() => {'type': type, 'label': label, 'level': level};
}

/// Rute dari titik pengguna ke titik kumpul (OSRM). Bisa tidak ada (`route: null`).
/// Catatan: `durationS` adalah durasi menurut profil OSRM yang dipakai layanan; jangan memberi
/// label "jalan kaki" kecuali layanan memakai profil foot.
class SafeRoute {
  const SafeRoute({required this.distanceM, required this.durationS, required this.geometry, this.profile});

  final double distanceM;
  final double durationS;

  /// `foot` bila layanan yakin durasi adalah waktu jalan kaki; `unverified` atau kosong bila tidak.
  final String? profile;

  /// Klien TIDAK boleh menulis "jalan kaki" kecuali layanan menyatakan `foot` (docs/layanan-titik-aman.md).
  bool get isWalking => profile == 'foot';

  /// Titik garis rute. Kontrak memberi pasangan `[lat, lng]` (BUKAN GeoJSON `[lng, lat]`).
  final List<LatLng> geometry;

  factory SafeRoute.fromJson(Map<String, dynamic> j) => SafeRoute(
        distanceM: (j['distance_m'] as num).toDouble(),
        durationS: (j['duration_s'] as num).toDouble(),
        profile: j['profile'] as String?,
        geometry: [
          for (final p in (j['geometry'] as List? ?? const []))
            if (p is List && p.length >= 2) LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble()),
        ],
      );

  Map<String, dynamic> toJson() => {
        'distance_m': distanceM,
        'duration_s': durationS,
        'profile': profile,
        'geometry': [
          for (final p in geometry) [p.latitude, p.longitude]
        ],
      };
}

class SafePoint {
  const SafePoint({
    required this.id,
    required this.kind,
    required this.lat,
    required this.lng,
    required this.distanceM,
    this.name,
    this.zones = const [],
    this.route,
  });

  final String id;

  /// Nama dari tag OSM. Boleh kosong.
  final String? name;

  /// Nilai tag OSM: assembly_point, shelter, dan sebagainya.
  final String kind;
  final double lat;
  final double lng;

  /// Jarak garis lurus dari titik pengguna (meter).
  final double distanceM;
  final List<SafePointZone> zones;
  final SafeRoute? route;

  LatLng get position => LatLng(lat, lng);
  bool get hasRoute => route != null && route!.geometry.length >= 2;

  factory SafePoint.fromJson(Map<String, dynamic> j) => SafePoint(
        id: j['id'] as String,
        name: j['name'] as String?,
        kind: j['kind'] as String? ?? '',
        lat: (j['lat'] as num).toDouble(),
        lng: (j['lng'] as num).toDouble(),
        distanceM: (j['distance_m'] as num).toDouble(),
        zones: [
          for (final z in (j['zones'] as List? ?? const [])) SafePointZone.fromJson(Map<String, dynamic>.from(z as Map)),
        ],
        route: j['route'] is Map ? SafeRoute.fromJson(Map<String, dynamic>.from(j['route'] as Map)) : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'kind': kind,
        'lat': lat,
        'lng': lng,
        'distance_m': distanceM,
        'zones': [for (final z in zones) z.toJson()],
        'route': route?.toJson(),
      };
}

/// Isi `data` dari respons `/api/safe-points`.
class SafePointsData {
  const SafePointsData({
    required this.origin,
    required this.points,
    required this.attribution,
    required this.generatedAt,
  });

  final LatLng origin;

  /// Urutan dari layanan (terdekat dulu). Aplikasi TIDAK menyusun skor atau peringkat sendiri.
  final List<SafePoint> points;

  /// Atribusi wajib (OSM ODbL, OSRM). Tampilkan di UI.
  final List<String> attribution;
  final DateTime? generatedAt;

  bool get isEmpty => points.isEmpty;

  /// Satu titik rusak dilewati; tidak menjatuhkan seluruh daftar.
  factory SafePointsData.fromJson(Map<String, dynamic> j) {
    final o = j['origin'];
    final points = <SafePoint>[];
    for (final p in (j['points'] as List? ?? const [])) {
      try {
        points.add(SafePoint.fromJson(Map<String, dynamic>.from(p as Map)));
      } catch (_) {
        // dilewati
      }
    }
    return SafePointsData(
      origin: o is Map ? LatLng((o['lat'] as num).toDouble(), (o['lng'] as num).toDouble()) : const LatLng(0, 0),
      points: points,
      attribution: [for (final a in (j['attribution'] as List? ?? const [])) a.toString()],
      generatedAt: j['generated_at'] is String ? DateTime.tryParse(j['generated_at'] as String) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'origin': {'lat': origin.latitude, 'lng': origin.longitude},
        'points': [for (final p in points) p.toJson()],
        'attribution': attribution,
        'generated_at': generatedAt?.toUtc().toIso8601String(),
      };
}

typedef SafePointsEnvelope = Envelope<SafePointsData>;
