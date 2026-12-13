import 'package:flutter/material.dart';

import '../../models/envelope.dart';
import '../../util/time_format.dart';
import '../theme.dart';

/// Atribusi wajib di setiap tampilan informasi kebencanaan (Ketentuan Teknis 8.1):
/// sumber, waktu pembaruan, dan penanda bila data sudah lama.
class SourceStamp extends StatelessWidget {
  const SourceStamp({super.key, required this.meta, required this.now});

  final Meta meta;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final stale = meta.isStale(now);
    final color = stale ? kAlert : kMuted;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 5, right: 10),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: stale ? kAlert : kTeal),
          ),
        ),
        Expanded(
          child: Text(
            'Sumber: ${meta.source}\n'
            '${meta.archive ? 'DATA ARSIP (snapshot bawaan aplikasi, bukan data terkini). Diambil ' : stale ? 'DATA LAMA. Diperbarui ' : 'Diperbarui '}'
            '${relativeAge(now, meta.fetchedAt)} '
            '(${absoluteTime(meta.fetchedAt)})\n'
            'Bukan kanal peringatan resmi PVMBG.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color, fontWeight: stale ? FontWeight.w600 : null),
          ),
        ),
      ],
    );
  }
}
