import 'package:flutter/material.dart';

import '../../data/local_store.dart';
import '../../data/repository.dart';

/// TITIK PASANG milik Nopal (C): status gunung api (`/api/volcano/status`).
/// Tidak bergantung pada lokasi pengguna. Sementara kosong.
/// `repository` dan `store` disediakan agar `home_page.dart` tidak perlu diubah lagi.
/// Menambah method di `repository.dart`/`mock_repository.dart`/`local_store.dart` boleh,
/// asalkan hanya menambah dan tidak mengubah yang sudah ada.
class VolcanoStatusSection extends StatelessWidget {
  const VolcanoStatusSection({super.key, required this.repository, required this.store});

  final RiskRepository repository;
  final LocalStore store;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
