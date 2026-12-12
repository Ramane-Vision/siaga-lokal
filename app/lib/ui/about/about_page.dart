import 'package:flutter/material.dart';

import '../../app_info.dart';
import '../theme.dart';
import '../widgets/ui_kit.dart';

/// Ketentuan dan informasi: sumber data, batas yang kami sadari, lisensi, dan penggunaan AI.
/// Hanya pernyataan yang bisa diperiksa di repositori; daftar komponen lengkap ada di docs/komponen.md.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  static const sections = <(String, List<String>)>[
    ('Sumber data', [
      'Zona bahaya, status gunung api, kejadian terbaru, rekomendasi, dan lapisan peta: $kSourceName. Teksnya ditampilkan apa adanya dan tidak kami tafsirkan ulang.',
      'Informasi gempa tambahan: BMKG (Badan Meteorologi, Klimatologi, dan Geofisika).',
      'Prakiraan hujan dan angin: Open-Meteo.com (CC BY 4.0). Ini prakiraan model, bukan pengukuran di lokasi dan bukan dari BMKG.',
      'Peta dasar: © OpenStreetMap contributors (ODbL). Titik kumpul dan rute, bila tersedia: data OpenStreetMap dan rute OSRM.',
    ]),
    ('Batas yang kami sadari', [
      '$kAppName bukan kanal peringatan resmi PVMBG. Untuk keputusan keselamatan, rujuk magma.esdm.go.id dan arahan BPBD setempat.',
      'Titik yang tidak punya zona tercatat berarti MAGMA tidak mencatat zona di sana. Itu bukan jaminan keamanan.',
      'Data bisa tertunda. Data yang lebih dari 30 menit atau diambil dari penyimpanan perangkat diberi label "data lama".',
      'Sebagian teks MAGMA memang terpotong di sumbernya. Kami menampilkannya apa adanya.',
      'Rekomendasi pada panduan melekat pada kejadian yang disebut, bukan pada lokasi Anda. Rute dan jarak ke titik kumpul adalah keluaran OSRM, bukan rute evakuasi resmi.',
    ]),
    ('Cara membaca', [
      'Lingkaran merah di peta dibuat aplikasi dari jarak terjauh dalam rekomendasi MAGMA untuk gunung api berlevel II ke atas. Bahaya sebenarnya bisa mengikuti sungai dan sektor tertentu. Di luar lingkaran bukan berarti aman.',
      'Jarak ke titik kumpul di daftar adalah garis lurus. Rute dan durasi dari OSRM adalah perkiraan; "jalan kaki" hanya ditulis bila layanan memastikannya. Kondisi jalan sebenarnya bisa berbeda.',
      'Titik kumpul berasal dari OpenStreetMap dan belum tentu ditetapkan resmi oleh BPBD. Ikuti arahan petugas.',
      'Lapisan peta dimuat langsung dari server MAGMA, ditampilkan apa adanya, tidak diprediksi ulang.',
      'Notifikasi dicek sekitar tiap 15 menit dan bisa terlambat. Itu bukan pengganti peringatan resmi.',
    ]),
    ('Lokasi Anda', [
      'Lokasi tersimpan (maksimal 3) hanya ada di perangkat Anda. Koordinat dikirim ke server kami untuk memeriksa zona di MAGMA.',
    ]),
    ('Komponen dan lisensi', [
      'Daftar nama, versi, sumber, dan lisensi komponen yang kami pakai ada di docs/komponen.md pada repositori.',
      'Font Inter: SIL Open Font License 1.1. Data peta OpenStreetMap: ODbL.',
    ]),
    ('Penggunaan AI', [
      'Aplikasi tidak memanggil model AI saat dijalankan. Pengembangannya dibantu asisten AI; rincian alat dan kegunaannya ada di docs/penggunaan-ai.md. Seluruh teks resmi berasal dari MAGMA, bukan dari AI.',
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text('Ketentuan & informasi', style: titleStyle(18, weight: FontWeight.w600)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final s in sections) ...[
                      Semantics(header: true, child: Eyebrow(s.$1, color: kMuted, weight: FontWeight.w500)),
                      const SizedBox(height: 10),
                      for (final p in s.$2) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(p, style: t.bodyLarge?.copyWith(height: 1.55))),
                      const SizedBox(height: 18),
                    ],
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
