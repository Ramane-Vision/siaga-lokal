import 'package:flutter/material.dart';

/// TITIK PASANG milik El (B): titik kumpul terdekat di beranda.
/// Sementara kosong; diisi di Stage 2. Jangan mengubah `home_page.dart` untuk fitur ini.
class SafePointsSection extends StatelessWidget {
  const SafePointsSection({super.key, required this.lat, required this.lng});

  final double lat;
  final double lng;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
