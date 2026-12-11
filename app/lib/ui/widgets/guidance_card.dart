import 'package:flutter/material.dart';

import '../theme.dart';

/// Isi panduan tindakan. Isi akhir HARUS berasal dari field `rekomendasi` MAGMA dan
/// pedoman resmi BNPB/PVMBG, bukan karangan tim. Saat ini hanya kerangka.
class GuidanceCard extends StatelessWidget {
  const GuidanceCard({super.key, required this.isMock});

  final bool isMock;

  @override
  Widget build(BuildContext context) {
    return Text(
      isMock
          ? '[Contoh tiruan] Panduan resmi akan tampil di sini, diambil dari rekomendasi '
              'MAGMA dan pedoman BNPB/PVMBG, lengkap dengan sumbernya. '
              'Teks ini tersimpan di perangkat sehingga tetap bisa dibaca tanpa sinyal.'
          : 'Panduan resmi belum dimuat.',
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: kMuted, height: 1.6),
    );
  }
}
