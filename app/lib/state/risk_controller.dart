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

  /// True selama data tersimpan sudah tampil dan versi terbaru sedang diambil.
  bool refreshing = false;

  Future<void> load(SavedPlace p) async {
    place = p;
    error = null;
    usingCache = false;
    await store.saveLastPlace(p);
    if (place != p) return;

    // Tampilkan snapshot lebih dulu (umurnya tetap terlihat di stempel), lalu segarkan.
    final cached = await store.loadRisk(p.lat, p.lng);
    if (place != p) return;
    if (cached != null) {
      envelope = cached;
      status = LoadStatus.ready;
      refreshing = true;
    } else {
      status = LoadStatus.loading;
    }
    notifyListeners();

    try {
      final fresh = await repository.fetchRisk(p.lat, p.lng);
      if (place != p) return; // pengguna sudah pindah lokasi
      // Arsip bawaan hanya cadangan terakhir: jangan menimpa data tersimpan yang lebih baru.
      if (fresh.meta.archive && cached != null) throw RepositoryException('arsip lebih lama dari data tersimpan');
      envelope = fresh;
      if (!fresh.meta.archive) await store.saveRisk(p.lat, p.lng, fresh);
      status = LoadStatus.ready;
    } catch (e) {
      if (place != p) return;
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
    refreshing = false;
    notifyListeners();
  }
}
