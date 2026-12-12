import 'package:flutter/material.dart';

import '../../services/event_notifier.dart';
import '../theme.dart';

/// Sakelar notifikasi. Mati sampai pengguna menyalakannya sendiri.
class NotificationTile extends StatefulWidget {
  const NotificationTile({super.key});

  @override
  State<NotificationTile> createState() => _NotificationTileState();
}

class _NotificationTileState extends State<NotificationTile> {
  bool _on = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    notificationsEnabled().then((v) {
      if (mounted) setState(() => _on = v);
    });
  }

  Future<void> _set(bool on) async {
    setState(() => _busy = true);
    var ok = false;
    try {
      ok = await setNotificationsEnabled(on);
    } catch (_) {
      // Gagal mendaftar di perangkat: sakelar tetap pada posisi lama.
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) _on = on;
    });
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notifikasi tidak bisa diaktifkan. Periksa izin di pengaturan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        title: const Text('Notifikasi kejadian baru'),
        subtitle: const Text(
          'Dicek sekitar tiap 15 menit, bisa terlambat. Bukan pengganti peringatan resmi.',
          style: TextStyle(color: kMuted),
        ),
        value: _on,
        onChanged: _busy ? null : _set,
      );
}
