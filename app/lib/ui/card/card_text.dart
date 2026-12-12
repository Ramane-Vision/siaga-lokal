import '../../data/local_store.dart';
import '../../models/risk.dart';
import '../../util/time_format.dart';

/// Tautan `geo:` untuk dibuka aplikasi peta di ponsel.
String geoUri(SavedPlace p) => 'geo:${p.lat.toStringAsFixed(5)},${p.lng.toStringAsFixed(5)}';

String osmLink(SavedPlace p) =>
    'https://www.openstreetmap.org/?mlat=${p.lat.toStringAsFixed(5)}&mlon=${p.lng.toStringAsFixed(5)}'
    '#map=15/${p.lat.toStringAsFixed(5)}/${p.lng.toStringAsFixed(5)}';

/// Ringkasan teks untuk dibagikan lewat pesan. Isi zona diambil dari MAGMA tanpa ditafsirkan.
String cardText(SavedPlace place, RiskEnvelope env) {
  final d = env.data;
  final b = StringBuffer()
    ..writeln('KARTU SIAGA LOKAL')
    ..writeln('Lokasi: ${place.name} (${d.kabKota}, ${d.provinsi})')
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
  b
    ..writeln()
    ..writeln('Peta: ${osmLink(place)}')
    ..writeln()
    ..writeln('Sumber: ${env.meta.source}. Diperbarui ${absoluteTime(env.meta.fetchedAt)}.')
    ..write('Bukan kanal peringatan resmi PVMBG. Untuk keputusan keselamatan, rujuk magma.esdm.go.id dan arahan BPBD setempat.');
  return b.toString();
}
