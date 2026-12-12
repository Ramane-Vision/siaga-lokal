import '../../models/safe_point.dart';
import '../../util/time_format.dart';

/// "850 m" di bawah 1 km, selebihnya "1,4 km".
String distanceLabel(double meters) {
  if (meters < 1000) return '${(meters / 10).round() * 10} m';
  return '${decimalId((meters / 100).round() / 10)} km';
}

/// Durasi pembulatan menit: "18 mnt", "1 j 5 mnt".
String durationLabel(double seconds) {
  final m = (seconds / 60).round();
  if (m < 60) return '${m < 1 ? 1 : m} mnt';
  final h = m ~/ 60, r = m % 60;
  return r == 0 ? '$h j' : '$h j $r mnt';
}

/// Nilai tag OSM menjadi istilah Indonesia. Jenis lain ditampilkan apa adanya.
String kindLabel(String kind) => switch (kind) {
      'assembly_point' => 'Titik kumpul',
      'shelter' => 'Shelter',
      '' => 'Titik',
      _ => kind.replaceAll('_', ' '),
    };

const _angka = ['nol', 'satu', 'dua', 'tiga', 'empat', 'lima', 'enam', 'tujuh', 'delapan', 'sembilan', 'sepuluh'];

/// "Lima" untuk 5; angka biasa di atas sepuluh.
String countWord(int n) {
  if (n < 0 || n >= _angka.length) return '$n';
  final w = _angka[n];
  return w[0].toUpperCase() + w.substring(1);
}

String zoneTypeName(String type) => switch (type) {
      'volcano' => 'Gunung api',
      'ground_movement' => 'Gerakan tanah',
      'earthquake' => 'Gempabumi',
      'tsunami' => 'Tsunami',
      _ => 'Zona',
    };

/// Teks zona dari MAGMA apa adanya ("label (level)"). Label kosong diganti nama jenis zonanya.
String zoneText(SafePointZone z) {
  final label = (z.label == null || z.label!.trim().isEmpty) ? zoneTypeName(z.type) : z.label!.trim();
  final level = z.level?.trim();
  return level == null || level.isEmpty ? label : '$label ($level)';
}

/// Tautan arah di openstreetmap.org (mesin OSRM pejalan kaki), dibuka atas ketukan pengguna.
Uri directionsUri(double fromLat, double fromLng, SafePoint to) => Uri.https('www.openstreetmap.org', '/directions', {
      'engine': 'fossgis_osrm_foot',
      'route': '$fromLat,$fromLng;${to.lat},${to.lng}',
    });
