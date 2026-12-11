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
