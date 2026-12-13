import '../../data/local_store.dart';
import '../../models/risk.dart';
import '../../models/safe_point.dart';
import '../../util/time_format.dart';
import '../safe_points/safe_points_format.dart';

/// Tautan `geo:` untuk dibuka aplikasi peta di ponsel.
String geoUri(SavedPlace p) => 'geo:${p.lat.toStringAsFixed(5)},${p.lng.toStringAsFixed(5)}';

String osmLink(SavedPlace p) =>
    'https://www.openstreetmap.org/?mlat=${p.lat.toStringAsFixed(5)}&mlon=${p.lng.toStringAsFixed(5)}'
    '#map=15/${p.lat.toStringAsFixed(5)}/${p.lng.toStringAsFixed(5)}';

/// Jenis zona dan tingkat resminya saja; uraian panjang MAGMA tetap ada di layar titik kumpul.
String _shortZone(SafePointZone z) {
  final level = z.level?.trim();
  return level == null || level.isEmpty ? zoneTypeName(z.type) : '${zoneTypeName(z.type)} ($level)';
}

/// Titik kumpul terdekat (urutan dari layanan) sebagai baris siap cetak; kosong bila tidak ada.
List<String> safePointLines(SafePointsEnvelope? safe, DateTime now) {
  final points = safe?.data.points ?? const <SafePoint>[];
  if (points.isEmpty) return const [];
  final p = points.first;
  final old = safe!.meta.isStale(now) ? 'DATA LAMA. ' : '';
  return [
    'Titik kumpul terdekat: ${p.name ?? 'tanpa nama'} (${kindLabel(p.kind)}), ${distanceLabel(p.distanceM)} garis lurus.',
    p.zones.isEmpty
        ? 'Zona MAGMA pada titik itu: tidak tercatat.'
        : 'Titik itu berada di zona: ${p.zones.map(_shortZone).join('; ')}.',
    '${old}Data OpenStreetMap, diambil ${absoluteTime(safe.meta.fetchedAt)}. Bukan rekomendasi evakuasi resmi.',
  ];
}

/// Ringkasan teks untuk dibagikan lewat pesan. Isi zona diambil dari MAGMA tanpa ditafsirkan.
String cardText(SavedPlace place, RiskEnvelope env, {SafePointsEnvelope? safe, DateTime? now}) {
  final d = env.data;
  final b = StringBuffer()
    ..writeln('KARTU SIAGA LOKAL')
    ..writeln('Lokasi: ${place.name} (wilayah menurut MAGMA: ${d.kabKota}, ${d.provinsi})')
    ..writeln('Koordinat: ${place.lat.toStringAsFixed(5)}, ${place.lng.toStringAsFixed(5)}')
    ..writeln();
  if (d.recordedZones.isEmpty) {
    b.writeln('Tidak ada zona rawan tercatat MAGMA di titik ini. Ini bukan jaminan keamanan.');
  } else {
    b.writeln('Zona tercatat MAGMA di titik ini:');
    for (final z in d.recordedZones) {
      b.writeln('- ${z.title}${z.level == null ? '' : ' (${z.level})'}');
    }
  }
  for (final z in d.overlays) {
    b.writeln('- Pemodelan, bukan tingkat KRB: ${z.title}');
  }
  final lines = safePointLines(safe, now ?? DateTime.now());
  if (lines.isNotEmpty) {
    final at = safe!.data.points.first;
    b.writeln();
    lines.forEach(b.writeln);
    b.writeln('Peta titik kumpul: ${osmLink(SavedPlace('', at.lat, at.lng))}');
  }
  b
    ..writeln()
    ..writeln('Peta: ${osmLink(place)}')
    ..writeln()
    ..writeln('Sumber: ${env.meta.source}. Diperbarui ${absoluteTime(env.meta.fetchedAt)}.')
    ..write('Bukan kanal peringatan resmi PVMBG. Untuk keputusan keselamatan, rujuk magma.esdm.go.id dan arahan BPBD setempat.');
  return b.toString();
}
