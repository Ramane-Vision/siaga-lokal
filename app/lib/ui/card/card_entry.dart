import 'package:flutter/material.dart';

import '../../data/local_store.dart';
import '../../models/risk.dart';

/// TITIK PASANG milik Nopal (C): pintu masuk ke Kartu Siaga Desa (tombol yang membuka halaman kartu).
/// Sementara kosong supaya tidak ada tombol mati. Diisi saat halaman kartu sudah ada.
/// `envelope` memuat hasil zona dan umur datanya untuk dicetak di kartu.
class CardEntry extends StatelessWidget {
  const CardEntry({super.key, required this.place, required this.envelope});

  final SavedPlace place;
  final RiskEnvelope envelope;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
