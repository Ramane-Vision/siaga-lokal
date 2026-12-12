import 'package:flutter/foundation.dart';

import '../data/repository.dart' show RepositoryException;
import '../data/safe_points_repository.dart';
import '../models/safe_point.dart';
import 'risk_controller.dart' show LoadStatus;

/// Radius pencarian yang diminta ke layanan (meter). Judul layar menyebut angka ini.
const int kSafePointsRadiusM = 3000;

/// Status layar titik kumpul untuk satu lokasi. Cache offline ditambahkan di tahap berikutnya.
class SafePointsController extends ChangeNotifier {
  SafePointsController({required this.repository});

  final SafePointsRepository repository;

  LoadStatus status = LoadStatus.idle;
  SafePointsEnvelope? envelope;
  String? error;
  double? lat;
  double? lng;

  int _seq = 0;

  List<SafePoint> get points => envelope?.data.points ?? const [];

  Future<void> load(double lat, double lng) async {
    final mine = ++_seq;
    this.lat = lat;
    this.lng = lng;
    status = LoadStatus.loading;
    error = null;
    notifyListeners();

    try {
      final fresh = await repository.fetchSafePoints(lat, lng, radiusM: kSafePointsRadiusM);
      if (mine != _seq) return; // pengguna sudah pindah lokasi
      envelope = fresh;
      status = LoadStatus.ready;
    } catch (e) {
      if (mine != _seq) return;
      envelope = null;
      error = e is SafePointsUnavailable
          ? e.message
          : (e is RepositoryException ? 'Tidak dapat mengambil titik kumpul saat ini.' : 'Terjadi kesalahan saat mengambil titik kumpul.');
      status = LoadStatus.error;
    }
    notifyListeners();
  }
}
