import 'package:flutter/material.dart';

import '../../app_info.dart';
import '../../models/envelope.dart';
import '../about/about_page.dart';
import '../theme.dart';
import 'ui_kit.dart';

class DisclaimerFooter extends StatelessWidget {
  const DisclaimerFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(color: kMuted);
    final wide = MediaQuery.sizeOf(context).width >= kWide;
    final brand = Row(mainAxisSize: MainAxisSize.min, children: [
      const LogoMark(size: 18),
      const SizedBox(width: 10),
      Text(kAppName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
    ]);
    final notes = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(kDefaultDisclaimer, style: style),
        const SizedBox(height: 8),
        Text('Data kebencanaan: $kSourceName; gempa tambahan: BMKG. Cuaca: Open-Meteo.com. Peta: © OpenStreetMap contributors.', style: style),
        const SizedBox(height: 4),
        TextButton(
          style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AboutPage())),
          child: const Text('Tentang, sumber, dan lisensi'),
        ),
      ],
    );
    return Cell(
      padding: EdgeInsets.fromLTRB(gutterFor(MediaQuery.sizeOf(context).width), 24, gutterFor(MediaQuery.sizeOf(context).width), 28),
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [brand, const SizedBox(width: 48), Expanded(child: notes)],
            )
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [brand, const SizedBox(height: 14), notes]),
    );
  }
}
