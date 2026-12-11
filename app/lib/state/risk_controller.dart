import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../data/repository.dart';
import '../models/risk.dart';

enum LoadStatus { idle, loading, ready, error }

class RiskController extends ChangeNotifier {
  RiskController({required this.repository, required this.store});

  final RiskRepository repository;
  final LocalStore store;

  LoadStatus status = LoadStatus.idle;
  RiskEnvelope? envelope;
  SavedPlace? place;
  String? error;

  /// True bila yang tampil adalah snapshot tersimpan karena permintaan gagal.
  bool usingCache = false;

  Future<void> load(SavedPlace p) async {
    place = p;
    status = LoadStatus.loading;
    error = null;
    usingCache = false;
    notifyListeners();

    try {
      final fresh = await repository.fetchRisk(p.lat, p.lng);
      if (place != p) return; // pengguna sudah pindah lokasi
      envelope = fresh;
      await store.saveRisk(p.lat, p.lng, fresh);
      status = LoadStatus.ready;
    } catch (e) {
      if (place != p) return;
      final cached = await store.loadRisk(p.lat, p.lng);
      if (cached != null) {
        // Snapshot lama selalu ditandai stale agar tidak tampil sebagai data terkini.
        envelope = cached.markStale();
        usingCache = true;
        status = LoadStatus.ready;
      } else {
        envelope = null;
        error = 'Tidak dapat mengambil data dan belum ada data tersimpan untuk lokasi ini.';
        status = LoadStatus.error;
      }
    }
    notifyListeners();
  }
}
