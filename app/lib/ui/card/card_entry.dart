import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/local_store.dart';
import '../../models/risk.dart';
import '../motion/motion.dart';
import '../theme.dart';
import '../widgets/ui_kit.dart';
import 'card_page.dart';

/// Pintu masuk ke Kartu Siaga Warga. `envelope` memuat hasil zona dan umur datanya untuk kartu.
class CardEntry extends StatelessWidget {
  const CardEntry({super.key, required this.place, required this.envelope});

  final SavedPlace place;
  final RiskEnvelope envelope;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(color: kMuted);
    return Cell(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: kInk,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: const Row(
              children: [
                Expanded(child: Eyebrow('Kartu Siaga Warga', color: Colors.white)),
                ExcludeSemantics(child: Icon(LucideIcons.qrCode, color: Colors.white, size: 20)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(place.name, style: titleStyle(22, weight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('${place.lat.toStringAsFixed(4)}, ${place.lng.toStringAsFixed(4)}', style: muted),
                const SizedBox(height: 12),
                const Divider(height: 1, color: kLine),
                const SizedBox(height: 12),
                Text('Zona tercatat MAGMA di lokasi ini, umur datanya, dan kode QR lokasi.', style: muted),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: kTeal),
                    onPressed: () => Navigator.of(context).push(softRoute<void>((_) => CardPage(place: place, envelope: envelope))),
                    icon: const Icon(LucideIcons.share2, size: 18),
                    label: const Text('Buka kartu'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
