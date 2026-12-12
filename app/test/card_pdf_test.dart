import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:siaga_lokal/data/local_store.dart';
import 'package:siaga_lokal/data/mock_repository.dart';
import 'package:siaga_lokal/ui/card/card_pdf.dart';

void main() {
  test('PDF kartu terbentuk dan berformat PDF untuk titik dengan dan tanpa zona', () async {
    for (final p in const [SavedPlace('Magelang', -7.54, 110.45), SavedPlace('Bandung', -6.9, 107.6)]) {
      final env = await MockRiskRepository(delay: Duration.zero).fetchRisk(p.lat, p.lng);
      final bytes = await buildCardPdf(p, env, loadFont: (_) async => pw.Font.helvetica());
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(1000));
    }
  });
}
