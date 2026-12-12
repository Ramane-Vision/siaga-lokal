import 'package:flutter/material.dart';

import '../motion/motion.dart';

/// Teks panjang yang dilipat. Isinya tidak diubah. Tombol hanya muncul bila teks memang
/// tidak muat dalam [maxLines] pada lebar yang tersedia.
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
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: DefaultTextStyle.of(context).style.merge(widget.style)),
          maxLines: widget.maxLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: box.maxWidth);
        final long = painter.didExceedMaxLines;
        painter.dispose();
        final folded = long && !_open;
        return AnimatedSize(
          duration: reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topLeft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.text, style: widget.style, maxLines: folded ? widget.maxLines : null, overflow: folded ? TextOverflow.ellipsis : null),
              if (long)
                TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(48, 44), alignment: Alignment.centerLeft),
                  onPressed: () => setState(() => _open = !_open),
                  child: Text(_open ? 'Ringkas' : 'Selengkapnya'),
                ),
            ],
          ),
        );
      });
}
