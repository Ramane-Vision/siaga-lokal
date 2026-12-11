import 'package:flutter/material.dart';

import '../../app_info.dart';
import '../../models/envelope.dart';

class DisclaimerFooter extends StatelessWidget {
  const DisclaimerFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(kDefaultDisclaimer, style: style),
          const SizedBox(height: 6),
          Text('Data kebencanaan: $kSourceName. Peta: © OpenStreetMap contributors.', style: style),
        ],
      ),
    );
  }
}
