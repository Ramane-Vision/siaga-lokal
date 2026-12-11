import 'package:flutter/material.dart';

import '../theme.dart';

/// Bar atas putih: tanda perisai milik kita sendiri + nama, aksi di kanan.
class AppHeader extends StatelessWidget {
  const AppHeader({super.key, required this.title, required this.onRefresh, this.onSave});

  final String title;
  final VoidCallback? onRefresh;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: kYellow, width: 5), bottom: BorderSide(color: kLine)),
      ),
      padding: EdgeInsets.fromLTRB(24, 8 + MediaQuery.of(context).padding.top, 12, 8),
      child: Row(
        children: [
          const _Mark(),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title.toUpperCase(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 1.8, color: kInk)),
            ),
          ),
          if (onSave != null)
            IconButton(onPressed: onSave, tooltip: 'Simpan lokasi', icon: const Icon(Icons.bookmark_add_outlined, color: kInk)),
          IconButton(onPressed: onRefresh, tooltip: 'Muat ulang data', icon: const Icon(Icons.refresh, color: kInk)),
        ],
      ),
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark();

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: SizedBox(
        width: 28,
        height: 28,
        child: Stack(alignment: Alignment.center, children: [
          Icon(Icons.shield, size: 28, color: kInk),
          Padding(padding: EdgeInsets.only(top: 1), child: Icon(Icons.change_history, size: 12, color: kYellow)),
        ]),
      ),
    );
  }
}
