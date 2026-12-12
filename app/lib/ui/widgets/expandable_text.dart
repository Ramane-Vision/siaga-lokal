import 'package:flutter/material.dart';

/// Teks panjang yang dilipat. Isinya tidak diubah.
class ExpandableText extends StatefulWidget {
  const ExpandableText(this.text, {super.key, this.style, this.maxLines = 3});

  final String text;
  final TextStyle? style;
  final int maxLines;

  @override
  State<ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    // Teks pendek selalu tampil utuh, sehingga tidak ada bagian yang tersembunyi tanpa tombol.
    final long = widget.text.length > widget.maxLines * 55;
    final folded = long && !_open;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.text, style: widget.style, maxLines: folded ? widget.maxLines : null, overflow: folded ? TextOverflow.ellipsis : null),
        if (long)
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(48, 48), alignment: Alignment.centerLeft),
            onPressed: () => setState(() => _open = !_open),
            child: Text(_open ? 'Ringkas' : 'Selengkapnya'),
          ),
      ],
    );
  }
}
