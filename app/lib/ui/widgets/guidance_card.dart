import 'package:flutter/material.dart';

import '../theme.dart';
import 'ui_kit.dart';

/// Tempat panduan tindakan. Isi akhir HARUS berasal dari field `rekomendasi` MAGMA dan
/// pedoman resmi BNPB/PVMBG, bukan karangan tim. Saat ini hanya kerangka.
class GuidanceCard extends StatelessWidget {
  const GuidanceCard({super.key, required this.isMock, this.top = true, this.left = false});

  final bool isMock;
  final bool top;
  final bool left;

  @override
  Widget build(BuildContext context) {
    return Cell(
      top: top,
      left: left,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Eyebrow('Panduan tindakan', color: kMuted, weight: FontWeight.w500),
          const SizedBox(height: 12),
          Semantics(header: true, child: Text('Yang perlu Anda ketahui', style: titleStyle(21))),
          const SizedBox(height: 12),
          Text(
            isMock
                ? '[Contoh tiruan] Panduan resmi akan tampil di sini, diambil dari rekomendasi '
                    'MAGMA dan pedoman BNPB/PVMBG, lengkap dengan sumbernya. '
                    'Teks ini tersimpan di perangkat sehingga tetap bisa dibaca tanpa sinyal.'
                : 'Panduan resmi belum dimuat.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: kMuted),
          ),
        ],
      ),
    );
  }
}
