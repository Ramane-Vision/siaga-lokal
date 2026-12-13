/// Ambang data dianggap kedaluwarsa. Selaras dengan STALE_AFTER di backend (30 menit).
const Duration kStaleAfter = Duration(minutes: 30);

class Meta {
  const Meta({
    required this.source,
    required this.fetchedAt,
    required this.stale,
    required this.disclaimer,
    this.archive = false,
  });

  final String source;
  final DateTime fetchedAt;

  /// Ditandai backend (upstream gagal atau data tua) atau oleh aplikasi saat memakai cache offline.
  final bool stale;
  final String disclaimer;

  /// True bila ini snapshot arsip bawaan aplikasi (server tidak terjangkau), bukan jawaban server.
  /// Selalu bersama stale=true dan wajib diberi label di UI.
  final bool archive;

  /// Data dianggap lama bila ditandai stale ATAU umurnya melewati ambang.
  /// Aturan 8.4: data lama tidak boleh tampil sebagai data terkini.
  bool isStale(DateTime now, {Duration threshold = kStaleAfter}) =>
      stale || now.difference(fetchedAt) > threshold;

  Meta copyWith({bool? stale}) => Meta(
        source: source,
        fetchedAt: fetchedAt,
        stale: stale ?? this.stale,
        disclaimer: disclaimer,
        archive: archive,
      );

  factory Meta.fromJson(Map<String, dynamic> j) => Meta(
        source: j['source'] as String? ?? 'MAGMA Indonesia, PVMBG',
        fetchedAt: DateTime.parse(j['fetched_at'] as String).toLocal(),
        stale: j['stale'] as bool? ?? false,
        disclaimer: j['disclaimer'] as String? ?? kDefaultDisclaimer,
        archive: j['archive'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'source': source,
        'fetched_at': fetchedAt.toUtc().toIso8601String(),
        'stale': stale,
        'disclaimer': disclaimer,
        if (archive) 'archive': true,
      };
}

const String kDefaultDisclaimer =
    'Siaga Lokal bukan kanal peringatan resmi PVMBG. Untuk keputusan keselamatan, rujuk magma.esdm.go.id dan arahan BPBD setempat.';

class Envelope<T> {
  const Envelope({required this.data, required this.meta});
  final T data;
  final Meta meta;

  Envelope<T> markStale() => Envelope(data: data, meta: meta.copyWith(stale: true));
}
