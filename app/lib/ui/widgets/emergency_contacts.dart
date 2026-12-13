import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../safe_points/safe_points_page.dart' show openExternally;
import '../theme.dart';
import 'ui_kit.dart';

const kEmergencyNumbers = <({String number, String label})>[
  (number: '112', label: 'Darurat umum'),
  (number: '115', label: 'Basarnas'),
  (number: '119', label: 'Ambulans'),
];

/// Tombol panggil cepat. Nomor ini pengetahuan umum, bukan data MAGMA.
class EmergencyContacts extends StatelessWidget {
  const EmergencyContacts({super.key});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(color: kMuted);
    return Cell(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Eyebrow('Butuh bantuan sekarang?'),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final e in kEmergencyNumbers)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: OutlinedButton(
                      onPressed: () => openExternally(Uri(scheme: 'tel', path: e.number)),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 64),
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                        foregroundColor: kInk,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(LucideIcons.phone, size: 16, color: kTeal),
                              const SizedBox(width: 4),
                              Text(e.number, style: titleStyle(20, weight: FontWeight.w700)),
                            ],
                          ),
                          Text(e.label, style: muted?.copyWith(fontSize: 12), textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text('Nomor layanan darurat umum, bukan dari MAGMA. Perlu pulsa atau sinyal seluler.', style: muted),
        ],
      ),
    );
  }
}
