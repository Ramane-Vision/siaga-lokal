import 'package:flutter/material.dart';

import '../theme.dart';

/// Bagian halaman dipisah garis 1 px di atas, dengan label kapital kecil (bukan kartu berbayang).
class Cell extends StatelessWidget {
  const Cell({super.key, required this.label, required this.child, this.trailing});

  final String label;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: kLine))),
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Semantics(header: true, child: Text(label.toUpperCase(), style: eyebrowStyle(color: kInk)))),
            ?trailing,
          ]),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}
