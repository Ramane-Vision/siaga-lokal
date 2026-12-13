import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../data/repository.dart' show RepositoryException;
import '../data/safe_points_repository.dart';
import '../models/safe_point.dart';
import 'risk_controller.dart' show LoadStatus;

/// Radius pencarian yang diminta ke layanan (meter). Judul layar menyebut angka ini.
const int kSafePointsRadiusM = 3000;

/// Status layar titik kumpul untuk satu lokasi.
///
/// Dengan [store], snapshot terakhir untuk lokasi itu tampil lebih dulu lalu disegarkan. Bila
/// permintaan gagal, snapshot tetap tampil dan SELALU ditandai stale (data lama).
class SafePointsController extends ChangeNotifier {
  SafePointsController({required this.repository, this.store});

  final SafePointsRepository repository;
  final LocalStore? store;

  LoadStatus status = LoadStatus.idle;
  SafePointsEnvelope? envelope;
  String? error;
  double? lat;
  double? lng;

  /// True bila yang tampil adalah snapshot tersimpan karena permintaan gagal.
  bool usingCache = false;

  /// True selama snapshot tersimpan sudah tampil dan versi terbaru sedang diambil.
  bool refreshing = false;

  int _seq = 0;

  List<SafePoint> get points => envelope?.data.points ?? const [];

  Future<void> load(double lat, double lng) async {
    final mine = ++_seq;
    this.lat = lat;
    this.lng = lng;
    error = null;
    usingCache = false;
    refreshing = false;

    final cached = await store?.loadSafePoints(lat, lng);
    if (mine != _seq) return; // pengguna sudah pindah lokasi
    if (cached != null) {
      envelope = cached;
      status = LoadStatus.ready;
      refreshing = true;
    } else {
      envelope = null;
      status = LoadStatus.loading;
    }
    notifyListeners();

    try {
      final fresh = await repository.fetchSafePoints(lat, lng, radiusM: kSafePointsRadiusM);
      if (mine != _seq) return;
      // Arsip bawaan hanya cadangan terakhir: jangan menimpa data tersimpan yang lebih baru.
      if (fresh.meta.archive && cached != null) throw RepositoryException('arsip lebih lama dari data tersimpan');
      envelope = fresh;
      // Simpan hanya hasil yang berguna; jangan menimpa cadangan dengan daftar kosong. Arsip tidak pernah disimpan.
      if (!fresh.data.isEmpty && !fresh.meta.archive) await store?.saveSafePoints(lat, lng, fresh);
      status = LoadStatus.ready;
    } catch (e) {
      if (mine != _seq) return;
      if (cached != null) {
        envelope = cached.markStale();
        usingCache = true;
        status = LoadStatus.ready;
      } else {
        envelope = null;
        error = e is SafePointsUnavailable
            ? e.message
            : (e is RepositoryException ? 'Tidak dapat mengambil titik kumpul saat ini.' : 'Terjadi kesalahan saat mengambil titik kumpul.');
        status = LoadStatus.error;
      }
    }
    refreshing = false;
    notifyListeners();
  }
}
