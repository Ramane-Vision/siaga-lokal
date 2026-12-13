import '../models/envelope.dart';
import '../models/latest.dart';
import '../models/risk.dart';
import '../models/volcano_status.dart';
import 'repository.dart';

/// Data TIRUAN untuk pengembangan antarmuka. Bukan data resmi MAGMA.
/// Teks sengaja dibuat generik agar tidak menyerupai informasi resmi.
class MockRiskRepository implements RiskRepository, VolcanoReportSource, VolcanoDistanceSource {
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

  @override
  Future<VolcanoStatusEnvelope> fetchVolcanoStatus() async {
    await Future<void>.delayed(delay);
    if (failing) throw RepositoryException('Simulasi: tidak ada koneksi');
    return Envelope(
      data: const VolcanoStatusData([
        VolcanoLevel(level: 4, status: 'Level IV (contoh)', jumlah: 0, gunung: []),
        VolcanoLevel(level: 3, status: 'Level III (contoh)', jumlah: 1, gunung: [VolcanoEntry(name: 'Gunung contoh A', date: '2026-12-01')]),
        VolcanoLevel(level: 2, status: 'Level II (contoh)', jumlah: 2, gunung: [
          VolcanoEntry(name: 'Gunung contoh B', date: '2026-12-01'),
          VolcanoEntry(name: 'Gunung contoh C', date: '2026-11-28'),
        ]),
        VolcanoLevel(level: 1, status: 'Level I (contoh)', jumlah: 1, gunung: [VolcanoEntry(name: 'Gunung contoh D', date: '2026-12-01')]),
      ]),
      meta: Meta(source: 'DATA TIRUAN (bukan MAGMA)', fetchedAt: DateTime.now(), stale: false, disclaimer: kDefaultDisclaimer),
    );
  }

  @override
  Future<LatestEvents> fetchLatest() async {
    await Future<void>.delayed(delay);
    if (failing) throw RepositoryException('Simulasi: tidak ada koneksi');
    final meta = {
      'source': 'DATA TIRUAN (bukan MAGMA)',
      'fetched_at': DateTime.now().toUtc().toIso8601String(),
      'stale': false,
      'disclaimer': kDefaultDisclaimer,
    };
    return LatestEvents.fromJson({
      'eruption': {
        'data': {
          'gunung': 'Gunung contoh',
          'level': 'Level contoh',
          'waktu_lokal': '2026-12-03 04:00:00',
          'zona_waktu': 'WIB',
          'visual': 'Teks contoh pengamatan letusan.',
          'instrumental': 'Teks contoh rekaman alat.',
        },
        'meta': meta,
      },
      'earthquake': {
        'data': {
          'judul': 'Contoh kejadian gempa bumi (tiruan)',
          'magnitude': 5.0,
          'kedalaman_km': 10,
          'lokasi': 'LOKASI CONTOH',
          'waktu_lokal': '2026-12-01 10:00:00',
          'zona_waktu': 'WIB',
          'berpotensi_tsunami': false,
          'rekomendasi': '1. Teks contoh rekomendasi.',
        },
        'meta': meta,
      },
      'ground_movement': {
        'data': {
          'judul': 'Contoh laporan gerakan tanah (tiruan)',
          'waktu_lokal': '2026-12-02 09:30:00',
          'zona_waktu': 'WIB',
          'pelapor': 'Nama contoh',
          'kutipan': 'Teks contoh untuk menguji tata letak kutipan laporan yang panjang. '
              'Teks contoh untuk menguji tata letak kutipan laporan yang panjang.',
          'kutipan_terpotong': true,
          'tautan': 'https://contoh.invalid/laporan',
        },
        'meta': meta,
      },
      'vona': {
        'data': {
          'gunung': 'Gunung contoh',
          'kode_warna': 'KODE CONTOH',
          'kode_sebelumnya': 'KODE CONTOH',
          'diterbitkan_utc': DateTime.now().toUtc().toIso8601String(),
          'deskripsi': 'Teks contoh notifikasi. Pada mode nyata, isi VONA ditampilkan apa adanya dari MAGMA.',
          'tautan': 'https://contoh.invalid/vona',
        },
        'meta': meta,
      },
    });
  }

  @override
  Future<Envelope<Map<String, VolcanoDistance>>> fetchVolcanoDistances(double lat, double lng) async {
    await Future<void>.delayed(delay);
    if (failing) throw RepositoryException('Simulasi: tidak ada koneksi');
    return Envelope(
      data: const {'merapi': VolcanoDistance(12.3, 'utara'), 'merbabu': VolcanoDistance(31.8, 'barat laut')},
      meta: Meta(source: 'DATA TIRUAN (bukan MAGMA)', fetchedAt: DateTime.now(), stale: false, disclaimer: kDefaultDisclaimer),
    );
  }

  @override
  Future<Envelope<ActivityReport>> fetchVolcanoReport(String name) async {
    await Future<void>.delayed(delay);
    if (failing) throw RepositoryException('Simulasi: tidak ada koneksi');
    return Envelope(
      data: ActivityReport(gunung: name, tanggal: '2026-12-03', visual: 'Teks contoh pengamatan visual.', gempa: const ['Teks contoh kegempaan.']),
      meta: Meta(source: 'DATA TIRUAN (bukan MAGMA)', fetchedAt: DateTime.now(), stale: false, disclaimer: kDefaultDisclaimer),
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
      HazardZone(
        title: 'Pemodelan lahar (contoh)',
        detail: 'Teks contoh overlay pemodelan. Pada mode nyata, keterangan ditampilkan apa adanya dari MAGMA.',
        kind: HazardKind.volcano,
        modelOverlay: true,
      ),
    ],
  );

  static const _bandung = RiskData(
    provinsi: 'JAWA BARAT',
    kabKota: 'BANDUNG',
    zones: [], // menguji keadaan "tidak ada zona rawan pada titik ini"
  );
}
