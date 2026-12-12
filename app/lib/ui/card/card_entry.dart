import 'package:flutter/material.dart';

import '../../data/local_store.dart';
import '../../models/risk.dart';
import '../theme.dart';
import '../widgets/ui_kit.dart';
import 'card_page.dart';

/// Pintu masuk ke Kartu Siaga Desa. `envelope` memuat hasil zona dan umur datanya untuk kartu.
class CardEntry extends StatelessWidget {
  const CardEntry({super.key, required this.place, required this.envelope});

  final SavedPlace place;
  final RiskEnvelope envelope;

  @override
  Widget build(BuildContext context) {
    return Cell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Eyebrow('Kartu Siaga Desa', color: kMuted, weight: FontWeight.w500),
          const SizedBox(height: 12),
          Text('Ringkasan satu layar untuk dibagikan', style: titleStyle(21)),
          const SizedBox(height: 10),
          Text(
            'Zona tercatat MAGMA di lokasi ini, umur datanya, dan kode QR lokasi.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: kMuted),
          ),
          const SizedBox(height: 18),
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => CardPage(place: place, envelope: envelope)),
            ),
            child: const Text('Buka kartu'),
          ),
        ],
      ),
    );
  }
}
