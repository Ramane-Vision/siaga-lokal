import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../data/repository.dart';
import '../models/latest.dart';
import 'risk_controller.dart';

/// Kejadian terbaru (gempa, gerakan tanah, VONA). Tidak bergantung pada lokasi pengguna.
/// Cache tampil lebih dulu dan segera disegarkan; bila jaringan gagal, cache ditandai lama.
class LatestController extends ChangeNotifier {
  LatestController({required this.repository, required this.store});

  final RiskRepository repository;
  final LocalStore store;

  LoadStatus status = LoadStatus.idle;
  LatestEvents? events;
  bool usingCache = false;
  bool refreshing = false;

  Future<void> load() async {
    usingCache = false;
    final cached = await store.loadLatest();
    if (cached != null) {
      events = cached;
      status = LoadStatus.ready;
      refreshing = true;
    } else {
      status = LoadStatus.loading;
    }
    notifyListeners();

    try {
      final fresh = await repository.fetchLatest();
      // Arsip bawaan hanya cadangan terakhir: jangan menimpa data tersimpan yang lebih baru.
      if (fresh.isArchive && cached != null) throw RepositoryException('arsip lebih lama dari data tersimpan');
      events = fresh;
      if (!fresh.isArchive) await store.saveLatest(fresh);
      status = LoadStatus.ready;
    } catch (_) {
      if (cached != null) {
        events = cached.markStale();
        usingCache = true;
        status = LoadStatus.ready;
      } else {
        events = null;
        status = LoadStatus.error;
      }
    }
    refreshing = false;
    notifyListeners();
  }
}
