import 'package:flutter/material.dart';

import '../../app_info.dart';
import '../../models/envelope.dart';
import '../theme.dart';

class DisclaimerFooter extends StatelessWidget {
  const DisclaimerFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(color: kMuted);
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: kLine))),
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.of(context).viewPadding.bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(kAppName, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Text(kDefaultDisclaimer, style: style),
          const SizedBox(height: 10),
          Text('Data kebencanaan: $kSourceName. Peta: © OpenStreetMap contributors.', style: style),
        ],
      ),
    );
  }
}
