import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/local_store.dart';
import '../../models/risk.dart';
import '../../models/safe_point.dart';
import '../theme.dart';
import '../widgets/civic_components.dart';
import 'card_pdf.dart';
import '../widgets/source_stamp.dart';
import '../widgets/ui_kit.dart';
import 'card_text.dart';

/// Kartu Siaga Warga: ringkasan satu layar untuk dibagikan atau diperlihatkan tanpa menjelaskan panjang.
/// Hanya memuat apa yang MAGMA catat untuk titik ini, ditambah sumber, umur data, dan QR lokasi.
class CardPage extends StatefulWidget {
  const CardPage({super.key, required this.place, required this.envelope, this.clock = DateTime.now});

  final SavedPlace place;
  final RiskEnvelope envelope;
  final DateTime Function() clock;

  @override
  State<CardPage> createState() => _CardPageState();
}

class _CardPageState extends State<CardPage> {
  // Dibaca dari salinan di perangkat (diisi bagian titik kumpul), jadi tetap ada saat offline.
  late final Future<SafePointsEnvelope?> _safe = LocalStore().loadSafePoints(widget.place.lat, widget.place.lng);

  @override
  Widget build(BuildContext context) => FutureBuilder<SafePointsEnvelope?>(
        future: _safe,
        builder: (context, snap) => _page(context, snap.data),
      );

  Widget _page(BuildContext context, SafePointsEnvelope? safe) {
    final place = widget.place;
    final envelope = widget.envelope;
    final clock = widget.clock;
    final t = Theme.of(context).textTheme;
    final d = envelope.data;
    final text = cardText(place, envelope, safe: safe, now: clock());
    final nearest = safePointLines(safe, clock());
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text('Kartu Siaga Warga', style: titleStyle(18, weight: FontWeight.w600)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(12)),
                      child: Text('KARTU SIAGA WARGA · SIAP OFFLINE', style: eyebrowStyle(color: Colors.white, size: 11)),
                    ),
                    const SizedBox(height: 20),
                    Eyebrow('Lokasi', color: kTeal, weight: FontWeight.w500),
                    const SizedBox(height: 8),
                    Semantics(header: true, child: Text(place.name, style: headlineStyle(30))),
                    const SizedBox(height: 4),
                    Text('Wilayah menurut MAGMA: ${d.kabKota}, ${d.provinsi}', style: t.bodySmall?.copyWith(color: kMuted)),
                    const SizedBox(height: 4),
                    Text('${place.lat.toStringAsFixed(5)}, ${place.lng.toStringAsFixed(5)}', style: t.bodySmall?.copyWith(color: kMuted, fontFeatures: kTabular)),
                    const SizedBox(height: 24),
                    const Eyebrow('Zona tercatat MAGMA', color: kMuted, weight: FontWeight.w500),
                    const SizedBox(height: 10),
                    if (d.recordedZones.isEmpty)
                      Text('Tidak ada zona rawan tercatat di titik ini. Ini bukan jaminan keamanan.', style: t.bodyLarge)
                    else
                      for (final z in d.recordedZones)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text('${z.title}${z.level == null ? '' : ' (${z.level})'}', style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                        ),
                    for (final z in d.overlays)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text('Pemodelan, bukan tingkat KRB: ${z.title}', style: t.bodyMedium?.copyWith(color: kMuted)),
                      ),
                    if (nearest.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Eyebrow('Titik kumpul', color: kMuted, weight: FontWeight.w500),
                      const SizedBox(height: 10),
                      Text(nearest.first, style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                      for (final line in nearest.skip(1)) Text(line, style: t.bodySmall?.copyWith(color: kMuted)),
                    ],
                    const SizedBox(height: 20),
                    const DashedDivider(),
                    const SizedBox(height: 20),
                    Center(
                      child: Semantics(
                        label: 'Kode QR lokasi ${place.name}',
                        child: QrImageView(data: geoUri(place), size: 176, padding: const EdgeInsets.all(8)),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('Pindai untuk membuka lokasi di aplikasi peta.', textAlign: TextAlign.center, style: t.bodySmall?.copyWith(color: kMuted)),
                    const SizedBox(height: 24),
                    SourceStamp(meta: envelope.meta, now: clock()),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => SharePlus.instance.share(ShareParams(text: text, subject: 'Kartu Siaga Lokal: ${place.name}')),
                      icon: const Icon(LucideIcons.share2, size: 18),
                      label: const Text('Bagikan ringkasan'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => Printing.layoutPdf(
                        name: 'kartu-siaga-${place.name}',
                        onLayout: (_) async => Uint8List.fromList(await buildCardPdf(place, envelope, safe: safe)),
                      ),
                      icon: const Icon(LucideIcons.printer, size: 18),
                      label: const Text('Cetak atau simpan PDF'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: text));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ringkasan disalin')));
                        }
                      },
                      icon: const Icon(LucideIcons.copy, size: 18),
                      label: const Text('Salin teks'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
