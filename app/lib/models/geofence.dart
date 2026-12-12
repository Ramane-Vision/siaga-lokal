import 'package:latlong2/latlong.dart';

/// Lingkaran bahaya satu gunung api dari `/api/geofence`.
class VolcanoZone {
  const VolcanoZone({
    required this.kode,
    required this.nama,
    required this.level,
    required this.lat,
    required this.lng,
    this.radiusKm,
    this.rekomendasi = '',
    this.tanggal,
  });

  final String kode;
  final String nama;
  final int level;
  final double lat;
  final double lng;

  /// Jarak terjauh yang disebut MAGMA; null bila teksnya tidak menyebut jarak.
  final double? radiusKm;
  final String rekomendasi;
  final String? tanggal;

  LatLng get puncak => LatLng(lat, lng);

  double distanceKm(double fromLat, double fromLng) =>
      const Distance().as(LengthUnit.Meter, LatLng(fromLat, fromLng), puncak) / 1000;

  bool contains(double atLat, double atLng) => radiusKm != null && distanceKm(atLat, atLng) <= radiusKm!;

  factory VolcanoZone.fromJson(Map<String, dynamic> j) => VolcanoZone(
        kode: j['kode'] as String,
        nama: j['nama'] as String,
        level: (j['level'] as num).toInt(),
        lat: (j['lat'] as num).toDouble(),
        lng: (j['lng'] as num).toDouble(),
        radiusKm: (j['radius_km'] as num?)?.toDouble(),
        rekomendasi: j['rekomendasi'] as String? ?? '',
        tanggal: j['tanggal'] as String?,
      );

  static List<VolcanoZone> listFromJson(Map<String, dynamic> j) =>
      [for (final e in j['zona'] as List? ?? const []) VolcanoZone.fromJson(Map<String, dynamic>.from(e as Map))];
}

/// Kode gunung yang baru dimasuki sejak pemeriksaan sebelumnya.
List<VolcanoZone> newlyEntered(List<VolcanoZone> zones, double lat, double lng, Set<String> wasInside) =>
    [for (final z in zones) if (z.contains(lat, lng) && !wasInside.contains(z.kode)) z];
