import 'package:flutter/material.dart';

import '../../models/envelope.dart';
import '../../util/time_format.dart';

enum BannerKind { mock, offline, stale }

class StatusBanner extends StatelessWidget {
  const StatusBanner({super.key, required this.kind, required this.message});

  final BannerKind kind;
  final String message;

  /// Menyusun banner yang relevan untuk satu data. Mengembalikan daftar kosong bila data terkini.
  static List<Widget> forData({
    required bool isMock,
    required bool usingCache,
    required Meta? meta,
    required DateTime now,
  }) {
    return [
      if (isMock)
        const StatusBanner(
          kind: BannerKind.mock,
          message: 'MODE DATA TIRUAN. Informasi di bawah bukan data resmi MAGMA.',
        ),
      if (usingCache)
        const StatusBanner(
          kind: BannerKind.offline,
          message: 'Tidak ada koneksi ke server. Menampilkan data yang tersimpan di perangkat.',
        ),
      if (meta != null && meta.isStale(now))
        StatusBanner(
          kind: BannerKind.stale,
          message: 'DATA LAMA. Terakhir diperbarui ${relativeAge(now, meta.fetchedAt)}. '
              'Kondisi sebenarnya mungkin sudah berubah.',
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (bg, fg, icon) = switch (kind) {
      BannerKind.mock => (cs.tertiaryContainer, cs.onTertiaryContainer, Icons.science_outlined),
      BannerKind.offline => (cs.secondaryContainer, cs.onSecondaryContainer, Icons.cloud_off_outlined),
      BannerKind.stale => (cs.errorContainer, cs.onErrorContainer, Icons.history_toggle_off),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: fg, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: fg, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}
