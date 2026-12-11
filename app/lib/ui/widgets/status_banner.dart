import 'package:flutter/material.dart';

import '../../models/envelope.dart';
import '../../util/time_format.dart';
import '../theme.dart';

enum BannerKind { mock, offline, stale }

/// Pita tipis selebar layar di bawah bar atas. Hitam untuk mode tiruan/offline, merah untuk data lama.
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
    final (bg, icon) = switch (kind) {
      BannerKind.mock => (kInk, Icons.science_outlined),
      BannerKind.offline => (kInk, Icons.cloud_off_outlined),
      BannerKind.stale => (kAlert, Icons.history_toggle_off),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: bg,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, color: Colors.white, size: 16)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
