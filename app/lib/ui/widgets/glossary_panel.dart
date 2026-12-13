import 'package:flutter/material.dart';

import '../theme.dart';

const List<(String, String)> kGlossary = [
  ('MAGMA Indonesia', 'Layanan resmi Badan Geologi (PVMBG, Kementerian ESDM) yang memantau gunung api, gempa bumi, tsunami, dan gerakan tanah. Sumber utama data gunung api, gerakan tanah, dan zona rawan di aplikasi ini. Gempa, cuaca, dan titik kumpul berasal dari sumber lain yang disebut di tiap blok sumber.'),
  ('PVMBG', 'Pusat Vulkanologi dan Mitigasi Bencana Geologi, lembaga pemerintah yang mengelola MAGMA.'),
  ('Level gunung api', 'Tingkat aktivitas gunung dari I (Normal), II (Waspada), III (Siaga), sampai IV (Awas). Semakin tinggi, semakin besar kewaspadaan yang diminta.'),
  ('KRB', 'Kawasan Rawan Bencana: area di sekitar gunung api yang berpotensi terdampak letusan.'),
  ('ZKGT', 'Zona Kerentanan Gerakan Tanah: peta kemungkinan tanah longsor atau bergerak di suatu wilayah.'),
  ('VONA', 'Pemberitahuan tertulis bagi penerbangan tentang abu vulkanik dari letusan gunung api.'),
  ('Titik kumpul', 'Lokasi berkumpul yang tercatat di OpenStreetMap. Bukan rekomendasi evakuasi resmi, selalu ikuti arahan petugas.'),
];

/// Penjelasan istilah singkat untuk orang awam. Ini bingkai buatan kami, bukan teks resmi MAGMA.
class GlossaryPanel extends StatelessWidget {
  const GlossaryPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          title: Text('Arti istilah di aplikasi ini', style: titleStyle(17, weight: FontWeight.w700)),
          subtitle: Text('MAGMA, KRB, level gunung api, dan lainnya', style: t.bodySmall?.copyWith(color: kMuted)),
          children: [
            for (final e in kGlossary)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text.rich(TextSpan(children: [
                    TextSpan(text: '${e.$1}. ', style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                    TextSpan(text: e.$2, style: t.bodyMedium?.copyWith(color: kMuted, height: 1.4)),
                  ])),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
