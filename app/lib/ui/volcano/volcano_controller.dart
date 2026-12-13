import 'package:flutter/foundation.dart';

import '../../data/local_store.dart';
import '../../data/repository.dart';
import '../../models/volcano_status.dart';
import '../../state/risk_controller.dart';

/// Status gunung api per level (tidak bergantung pada lokasi). Pola sama dengan kejadian terbaru:
/// data tersimpan tampil lebih dulu, lalu disegarkan; bila jaringan gagal ditandai lama.
class VolcanoController extends ChangeNotifier {
  VolcanoController({required this.repository, required this.store});

  final RiskRepository repository;
  final LocalStore store;

  LoadStatus status = LoadStatus.idle;
  VolcanoStatusEnvelope? envelope;
  bool usingCache = false;
  bool refreshing = false;

  Future<void> load() async {
    usingCache = false;
    final cached = await store.loadVolcanoStatus();
    if (cached != null) {
      envelope = cached;
      status = LoadStatus.ready;
      refreshing = true;
    } else {
      status = LoadStatus.loading;
    }
    notifyListeners();

    try {
      final fresh = await repository.fetchVolcanoStatus();
      // Arsip bawaan hanya cadangan terakhir: jangan menimpa data tersimpan yang lebih baru.
      if (fresh.meta.archive && cached != null) throw RepositoryException('arsip lebih lama dari data tersimpan');
      envelope = fresh;
      if (!fresh.meta.archive) await store.saveVolcanoStatus(fresh);
      status = LoadStatus.ready;
    } catch (_) {
      if (cached != null) {
        envelope = cached.markStale();
        usingCache = true;
        status = LoadStatus.ready;
      } else {
        envelope = null;
        status = LoadStatus.error;
      }
    }
    refreshing = false;
    notifyListeners();
  }
}
