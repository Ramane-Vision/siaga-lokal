import 'package:flutter/material.dart';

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
      elevation: 0,
      color: cs.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.shield_outlined, color: cs.primary),
              const SizedBox(width: 8),
              Text('Panduan tindakan', style: t.titleMedium),
            ]),
            const SizedBox(height: 8),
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
