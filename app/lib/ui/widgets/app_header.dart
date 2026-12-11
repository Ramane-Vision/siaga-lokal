import 'package:flutter/material.dart';

import '../theme.dart';

/// Kepala halaman bergaya materi kegiatan: latar kuning, judul tebal miring, pil putih.
class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.title,
    required this.placeLabel,
    required this.locating,
    required this.onPickPlace,
    required this.onRefresh,
    this.onSave,
  });

  final String title;
  final String placeLabel;
  final bool locating;
  final VoidCallback onPickPlace;
  final VoidCallback? onRefresh;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF04D), kYellow, Color(0xFFFFD500)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12 + MediaQuery.of(context).padding.top, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Semantics(header: true, child: Text(title.toUpperCase(), style: displayStyle(28)))),
              IconButton(
                onPressed: onRefresh,
                tooltip: 'Muat ulang data',
                style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.7)),
                icon: const Icon(Icons.refresh, color: kInk),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('Cek bahaya geologi di sekitar Anda', style: t.bodyMedium?.copyWith(color: kInk, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: onPickPlace,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      child: Row(
                        children: [
                          locating
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: kInk))
                              : const Icon(Icons.place, size: 22, color: kInk),
                          const SizedBox(width: 10),
                          Expanded(child: Text(placeLabel, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800))),
                          const Icon(Icons.unfold_more, size: 20, color: kMuted),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (onSave != null) ...[
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: onSave,
                  tooltip: 'Simpan lokasi',
                  style: IconButton.styleFrom(backgroundColor: kInk, foregroundColor: kYellow, minimumSize: const Size(52, 52)),
                  icon: const Icon(Icons.bookmark_add_outlined),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              _Topic(icon: Icons.volcano, label: 'Gunung api'),
              SizedBox(width: 18),
              _Topic(icon: Icons.graphic_eq, label: 'Gempa bumi'),
              SizedBox(width: 18),
              _Topic(icon: Icons.landslide, label: 'Gerakan tanah'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Topic extends StatelessWidget {
  const _Topic({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 18, color: kInk),
      const SizedBox(width: 5),
      Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: kInk, fontWeight: FontWeight.w700)),
    ]);
  }
}
