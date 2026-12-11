import '../models/envelope.dart';
import '../models/risk.dart';
import 'repository.dart';

/// Data TIRUAN untuk pengembangan antarmuka. Bukan data resmi MAGMA.
/// Teks sengaja dibuat generik agar tidak menyerupai informasi resmi.
class MockRiskRepository implements RiskRepository {
  MockRiskRepository({this.failing = false, this.delay = const Duration(milliseconds: 400)});

  /// Simulasi jaringan/API mati untuk menguji tampilan offline.
  bool failing;
  final Duration delay;

  @override
  bool get isMock => true;

  @override
  Future<RiskEnvelope> fetchRisk(double lat, double lng) async {
    await Future<void>.delayed(delay);
    if (failing) throw RepositoryException('Simulasi: tidak ada koneksi');

    // Dipilih menurut bujur: Bali (~115), Jawa Tengah (~110), Jawa Barat (~107).
    final data = lng > 114.5 ? _karangasem : (lng > 109.0 ? _magelang : _bandung);

    return Envelope(
      data: data,
      meta: Meta(
        source: 'DATA TIRUAN (bukan MAGMA)',
        fetchedAt: DateTime.now(),
        stale: false,
        disclaimer: kDefaultDisclaimer,
      ),
    );
  }

  static const _magelang = RiskData(
    provinsi: 'JAWA TENGAH',
    kabKota: 'MAGELANG',
    zones: [
      HazardZone(
        title: 'Kawasan Rawan Bencana Gunung Api (contoh)',
        detail: 'Teks contoh. Pada mode nyata, keterangan zona ditampilkan apa adanya dari MAGMA.',
        level: 'KRB (contoh)',
      ),
      HazardZone(
        title: 'Zona kerentanan gerakan tanah (contoh)',
        detail: 'Teks contoh untuk menguji tata letak kartu yang panjang. '
            'Teks contoh untuk menguji tata letak kartu yang panjang. '
            'Teks contoh untuk menguji tata letak kartu yang panjang.',
        level: 'Tinggi (contoh)',
      ),
    ],
  );

  static const _karangasem = RiskData(
    provinsi: 'BALI',
    kabKota: 'KARANGASEM',
    zones: [
      HazardZone(
        title: 'Kawasan Rawan Bencana Gunung Api (contoh)',
        detail: 'Teks contoh.',
        level: 'KRB (contoh)',
      ),
    ],
  );

  static const _bandung = RiskData(
    provinsi: 'JAWA BARAT',
    kabKota: 'BANDUNG',
    zones: [], // menguji keadaan "tidak ada zona rawan pada titik ini"
  );
}
