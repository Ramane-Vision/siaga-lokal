import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../models/envelope.dart';
import '../../util/time_format.dart';
import '../theme.dart';

enum BannerKind { mock, offline, stale, archive }

/// Pita status selebar halaman: tipis, datar, dan selalu terlihat di atas konten.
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
      if (meta != null && meta.archive)
        StatusBanner(
          kind: BannerKind.archive,
          message: 'DATA ARSIP, BUKAN DATA TERKINI. Server tidak dapat dihubungi, jadi aplikasi menampilkan '
              'snapshot bawaan yang diambil ${absoluteTime(meta.fetchedAt)}. Kondisi sebenarnya mungkin sudah berubah. '
              'Rujuk magma.esdm.go.id dan arahan BPBD setempat.',
        ),
      if (usingCache && !(meta?.archive ?? false))
        const StatusBanner(
          kind: BannerKind.offline,
          message: 'Tidak ada koneksi ke server. Menampilkan data yang tersimpan di perangkat.',
        ),
      if (meta != null && !meta.archive && meta.isStale(now))
        StatusBanner(
          kind: BannerKind.stale,
          message: 'DATA LAMA. Terakhir diperbarui ${relativeAge(now, meta.fetchedAt)}. '
              'Kondisi sebenarnya mungkin sudah berubah.',
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (kind) {
      BannerKind.mock => (kInk, Colors.white, LucideIcons.flaskConical),
      BannerKind.offline => (kSoft, kInk, LucideIcons.cloudOff),
      BannerKind.stale => (const Color(0xFFFFF1EA), const Color(0xFF8A2D08), LucideIcons.clock),
      BannerKind.archive => (const Color(0xFFFFF1EA), const Color(0xFF8A2D08), LucideIcons.archive),
    };
    final g = gutterFor(MediaQuery.sizeOf(context).width);
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(color: bg, border: const Border(bottom: BorderSide(color: kLine))),
        padding: EdgeInsets.symmetric(horizontal: g, vertical: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, color: fg, size: 17)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(fontSize: 12.5, height: 1.45, color: fg, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
