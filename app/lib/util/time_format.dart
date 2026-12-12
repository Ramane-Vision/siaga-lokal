const _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// "baru saja", "5 menit lalu", "2 jam lalu", "3 hari lalu".
String relativeAge(DateTime now, DateTime then) {
  final d = now.difference(then);
  if (d.isNegative || d.inSeconds < 60) return 'baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} menit lalu';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  return '${d.inDays} hari lalu';
}

/// "11 Des 2026, 18.05" (waktu perangkat; di Indonesia umumnya WIB/WITA/WIT).
String absoluteTime(DateTime t) {
  final l = t.toLocal();
  final hh = l.hour.toString().padLeft(2, '0');
  final mm = l.minute.toString().padLeft(2, '0');
  return '${l.day} ${_bulan[l.month - 1]} ${l.year}, $hh.$mm';
}

/// Waktu kejadian dari MAGMA, "2026-11-22 14:54:39" + "WIB" -> "22 Nov 2026, 14.54 WIB".
/// Nilainya sudah dalam zona waktu sumber, jadi tidak dikonversi ke zona perangkat.
String sourceLocalTime(String? raw, String? zone) {
  if (raw == null || raw.isEmpty) return '';
  final t = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
  if (t == null) return [raw, ?zone].join(' ');
  final hh = t.hour.toString().padLeft(2, '0');
  final mm = t.minute.toString().padLeft(2, '0');
  final base = '${t.day} ${_bulan[t.month - 1]} ${t.year}, $hh.$mm';
  return zone == null || zone.isEmpty ? base : '$base $zone';
}

/// Saat kejadian dari waktu lokal MAGMA dan zonanya; null bila tidak dikenali.
DateTime? sourceInstant(String? raw, String? zone) {
  final offset = const {'WIB': '+07:00', 'WITA': '+08:00', 'WIT': '+09:00'}[zone];
  if (raw == null || offset == null) return null;
  return DateTime.tryParse('${raw.replaceFirst(' ', 'T')}$offset');
}

/// Angka desimal gaya Indonesia: 5.4 -> "5,4"; 10.0 -> "10".
String decimalId(num v) {
  final s = v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  return s.replaceAll('.', ',');
}

/// Magnitudo selalu satu desimal: 5 -> "5,0", 5.4 -> "5,4".
String magnitudeId(num v) => v.toStringAsFixed(1).replaceAll('.', ',');

/// "2026-12-10" -> "10 Des 2026". Nilai yang tidak dikenali dikembalikan apa adanya.
String dateIdFromIso(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final t = DateTime.tryParse(iso);
  if (t == null) return iso;
  return '${t.day} ${_bulan[t.month - 1]} ${t.year}';
}
