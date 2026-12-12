import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../config.dart';
import '../models/geofence.dart';

/// Notifikasi lokal untuk kejadian baru. Tanpa push server: Android mengecek sendiri
/// kira-kira tiap 15 menit, jadi bisa terlambat. Teks sumber dipakai apa adanya.
const _taskName = 'siaga.cek-kejadian';
const _enabledKey = 'notif.aktif';
const _seenKey = 'notif.sudah';
const _insideKey = 'geofence.dalam';

bool get notificationsSupported =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android && !useMockData;

class EventNotice {
  const EventNotice({required this.source, required this.id, required this.title, required this.body});

  final String source;
  final String id;
  final String title;
  final String body;

  String get key => '$source:$id';
}

/// Susun kejadian dari respons `/api/latest` dan `/api/bmkg/quakes`.
List<EventNotice> eventsFrom(Map<String, dynamic>? latest, Map<String, dynamic>? bmkg) {
  Map? data(Map<String, dynamic>? root, String key) {
    final v = root?[key];
    return v is Map && v['data'] is Map ? v['data'] as Map : null;
  }

  final out = <EventNotice>[];
  void add(String source, Object? id, String title, Object? body) {
    if (id == null || body == null || '$body'.isEmpty) return;
    out.add(EventNotice(source: source, id: '$id', title: title, body: '$body'));
  }

  final quake = data(latest, 'earthquake');
  add('gempa', quake?['id'], 'Gempa bumi (MAGMA)', quake?['judul'] ?? quake?['lokasi']);
  final ground = data(latest, 'ground_movement');
  add('tanah', ground?['id'], 'Gerakan tanah (MAGMA)', ground?['judul']);
  final vona = data(latest, 'vona');
  add('vona', vona?['nomor'], 'VONA ${vona?['gunung'] ?? ''} (MAGMA)', vona?['ringkasan'] ?? vona?['deskripsi']);

  final b = bmkg?['data'];
  final g = b is Map ? b['terbaru'] : null;
  if (g is Map) {
    add('bmkg', g['waktu'], 'Gempa M ${g['magnitude']} (BMKG)',
        [g['wilayah'], g['potensi']].whereType<String>().join('. '));
  }
  return out;
}

/// Kejadian yang belum pernah dilihat. Sumber yang baru pertama kali terbaca hanya dicatat,
/// supaya menyalakan notifikasi tidak langsung membunyikan kejadian lama.
List<EventNotice> newEvents(List<EventNotice> current, List<String> seen) => [
      for (final e in current)
        if (!seen.contains(e.key) && seen.any((s) => s.startsWith('${e.source}:'))) e,
    ];

Future<Map<String, dynamic>?> _getJson(String path) async {
  try {
    final res = await http.get(Uri.parse('$kApiBase$path')).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) return null;
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  } catch (_) {
    return null;
  }
}

Future<FlutterLocalNotificationsPlugin> _plugin() async {
  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    settings: const InitializationSettings(android: AndroidInitializationSettings('ic_stat_siaga')),
  );
  return plugin;
}

Future<void> _show(FlutterLocalNotificationsPlugin plugin, String key, String title, String body) => plugin.show(
      id: key.hashCode & 0x7fffffff,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'kejadian',
          'Kejadian terbaru',
          channelDescription: 'Kejadian baru dari MAGMA dan BMKG, dan lingkaran bahaya gunung api. Bukan kanal peringatan resmi.',
          styleInformation: BigTextStyleInformation(body),
        ),
      ),
    );

/// Dipanggil saat aplikasi terbuka dan posisi GPS berubah. Sekali per masuk lingkaran;
/// keluar lalu masuk lagi akan memberi tahu lagi.
Future<void> notifyGeofence(List<VolcanoZone> zones, double lat, double lng) async {
  if (!notificationsSupported) return;
  final prefs = await SharedPreferences.getInstance();
  if (!(prefs.getBool(_enabledKey) ?? false)) return;
  final was = (prefs.getStringList(_insideKey) ?? const []).toSet();
  final entered = newlyEntered(zones, lat, lng, was);
  await prefs.setStringList(_insideKey, [for (final z in zones) if (z.contains(lat, lng)) z.kode]);
  if (entered.isEmpty) return;
  final plugin = await _plugin();
  for (final z in entered) {
    await _show(plugin, 'geofence:${z.kode}', 'Anda di dalam lingkaran bahaya ${z.nama}',
        'Kurang dari ${z.radiusKm} km dari puncak (jarak terjauh dalam rekomendasi MAGMA). Buka aplikasi dan ikuti arahan BPBD.');
  }
}

Future<void> checkEvents() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  if (!(prefs.getBool(_enabledKey) ?? false)) return;
  final current = eventsFrom(await _getJson('/api/latest'), await _getJson('/api/bmkg/quakes'));
  final seen = prefs.getStringList(_seenKey) ?? const [];
  final fresh = newEvents(current, seen);
  if (fresh.isNotEmpty) {
    final plugin = await _plugin();
    for (final e in fresh) {
      await _show(plugin, e.key, e.title, e.body);
    }
  }
  final all = [...seen, for (final e in current) if (!seen.contains(e.key)) e.key];
  await prefs.setStringList(_seenKey, all.length > 60 ? all.sublist(all.length - 60) : all);
}

@pragma('vm:entry-point')
void notificationDispatcher() {
  Workmanager().executeTask((task, input) async {
    WidgetsFlutterBinding.ensureInitialized();
    await checkEvents();
    return true;
  });
}

Future<bool> notificationsEnabled() async =>
    (await SharedPreferences.getInstance()).getBool(_enabledKey) ?? false;

/// Menyalakan atau mematikan. Mengembalikan false bila izin notifikasi ditolak.
Future<bool> setNotificationsEnabled(bool on) async {
  final prefs = await SharedPreferences.getInstance();
  await Workmanager().initialize(notificationDispatcher);
  if (!on) {
    await prefs.setBool(_enabledKey, false);
    await Workmanager().cancelByUniqueName(_taskName);
    return true;
  }
  final android = (await _plugin()).resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  if (!(await android?.requestNotificationsPermission() ?? false)) return false;
  await prefs.setBool(_enabledKey, true);
  await prefs.remove(_seenKey);
  await checkEvents(); // catat keadaan sekarang sebagai titik awal
  await Workmanager().registerPeriodicTask(
    _taskName,
    _taskName,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(networkType: NetworkType.connected),
  );
  return true;
}
