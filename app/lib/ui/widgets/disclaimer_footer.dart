import 'package:flutter/material.dart';

import '../../app_info.dart';
import '../about/about_page.dart';
import '../motion/motion.dart';
import '../theme.dart';
import 'ui_kit.dart';

/// Kaki halaman: peringatan singkat dan tautan ke ketentuan lengkap.
class DisclaimerFooter extends StatelessWidget {
  const DisclaimerFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final g = gutterFor(MediaQuery.sizeOf(context).width);
    return Cell(
      padding: EdgeInsets.fromLTRB(g, 14, g, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bukan kanal peringatan resmi PVMBG. Data: $kSourceName.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: kMuted),
          ),
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(48, 44), alignment: Alignment.centerLeft),
            onPressed: () => Navigator.of(context).push(softRoute<void>((_) => const AboutPage())),
            child: const Text('Ketentuan & sumber data'),
          ),
        ],
      ),
    );
  }
}
