import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../data/local_store.dart';
import '../../models/risk.dart';
import '../../models/safe_point.dart';
import '../../util/time_format.dart';
import 'card_text.dart';

/// Satu halaman A5 untuk dicetak dan ditempel di balai desa. Isi zona apa adanya dari MAGMA.
Future<List<int>> buildCardPdf(SavedPlace place, RiskEnvelope env,
    {SafePointsEnvelope? safe, Future<pw.Font> Function(String)? loadFont}) async {
  Future<pw.Font> font(String f) async => (loadFont ?? _asset)(f);
  final regular = await font('Regular');
  final bold = await font('Bold');
  final d = env.data;
  const ink = PdfColor.fromInt(0xFF141413);
  const muted = PdfColor.fromInt(0xFF5A5B58);

  final doc = pw.Document(theme: pw.ThemeData.withFont(base: regular, bold: bold));
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a5,
      margin: const pw.EdgeInsets.all(28),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: const pw.BoxDecoration(color: ink),
            child: pw.Text('KARTU SIAGA WARGA', style: pw.TextStyle(font: bold, color: PdfColors.white, fontSize: 12, letterSpacing: 1.2)),
          ),
          pw.SizedBox(height: 16),
          pw.Text(place.name, style: pw.TextStyle(font: bold, fontSize: 22, color: ink)),
          pw.Text('Wilayah menurut MAGMA: ${d.kabKota}, ${d.provinsi}', style: const pw.TextStyle(fontSize: 12, color: muted)),
          pw.SizedBox(height: 2),
          pw.Text('${place.lat.toStringAsFixed(5)}, ${place.lng.toStringAsFixed(5)}', style: const pw.TextStyle(fontSize: 11, color: muted)),
          pw.SizedBox(height: 14),
          pw.Text('ZONA TERCATAT MAGMA', style: pw.TextStyle(font: bold, fontSize: 9, letterSpacing: 1, color: muted)),
          pw.SizedBox(height: 6),
          if (d.recordedZones.isEmpty)
            pw.Text('Tidak ada zona rawan tercatat di titik ini. Ini bukan jaminan keamanan.', style: const pw.TextStyle(fontSize: 12))
          else
            for (final z in d.recordedZones)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Text('${z.title}${z.level == null ? '' : ' (${z.level})'}', style: pw.TextStyle(font: bold, fontSize: 12)),
              ),
          for (final z in d.overlays)
            pw.Text('Pemodelan, bukan tingkat KRB: ${z.title}', style: const pw.TextStyle(fontSize: 10, color: muted)),
          if (safePointLines(safe, DateTime.now()).isNotEmpty) pw.SizedBox(height: 10),
          for (final line in safePointLines(safe, DateTime.now())) pw.Text(line, style: const pw.TextStyle(fontSize: 10)),
          pw.Spacer(),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: geoUri(place), width: 96, height: 96),
              pw.SizedBox(width: 14),
              pw.Expanded(
                child: pw.Text('Pindai untuk membuka lokasi di aplikasi peta.', style: const pw.TextStyle(fontSize: 10, color: muted)),
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Text('Sumber: ${env.meta.source}. Diperbarui ${absoluteTime(env.meta.fetchedAt)}.', style: const pw.TextStyle(fontSize: 9, color: muted)),
          pw.Text(
            'Bukan kanal peringatan resmi PVMBG. Untuk keputusan keselamatan, rujuk magma.esdm.go.id dan arahan BPBD setempat.',
            style: const pw.TextStyle(fontSize: 9, color: muted),
          ),
        ],
      ),
    ),
  );
  return doc.save();
}

Future<pw.Font> _asset(String weight) async => pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-$weight.ttf'));
