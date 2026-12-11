import 'package:flutter/material.dart';

import '../theme.dart';

/// Tempat panduan tindakan. Isi akhir HARUS berasal dari field `rekomendasi` MAGMA dan
/// pedoman resmi BNPB/PVMBG, bukan karangan tim. Saat ini hanya kerangka.
class GuidanceCard extends StatelessWidget {
  const GuidanceCard({super.key, required this.isMock});

  final bool isMock;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(color: kYellow, shape: BoxShape.circle),
                child: Icon(Icons.menu_book_outlined, size: 20, color: cs.onPrimaryContainer),
              ),
              const SizedBox(width: 12),
              Text('Panduan tindakan', style: t.titleMedium),
            ]),
            const SizedBox(height: 12),
            Text(
              isMock
                  ? '[Contoh tiruan] Panduan resmi akan tampil di sini, diambil dari rekomendasi '
                      'MAGMA dan pedoman BNPB/PVMBG, lengkap dengan sumbernya. '
                      'Teks ini tersimpan di perangkat sehingga tetap bisa dibaca tanpa sinyal.'
                  : 'Panduan resmi belum dimuat.',
              style: t.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
