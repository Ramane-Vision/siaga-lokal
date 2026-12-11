import 'package:flutter/material.dart';

import '../../models/envelope.dart';
import '../../util/time_format.dart';

/// Atribusi wajib di setiap tampilan informasi kebencanaan (Ketentuan Teknis 8.1):
/// sumber, waktu pembaruan, dan penanda bila data sudah lama.
class SourceStamp extends StatelessWidget {
  const SourceStamp({super.key, required this.meta, required this.now, this.color});

  final Meta meta;
  final DateTime now;

  /// Warna teks untuk latar gelap; bila kosong memakai warna tema.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final stale = meta.isStale(now);
    final color = stale ? (this.color != null ? const Color(0xFFFF9C80) : cs.error) : (this.color ?? cs.onSurfaceVariant);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(stale ? Icons.warning_amber_rounded : Icons.verified_outlined, size: 16, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Sumber: ${meta.source}\n'
            '${stale ? 'DATA LAMA. ' : ''}Diperbarui ${relativeAge(now, meta.fetchedAt)} '
            '(${absoluteTime(meta.fetchedAt)})\n'
            'Bukan kanal peringatan resmi PVMBG.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
