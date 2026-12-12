import 'package:flutter/material.dart';

import '../../models/envelope.dart';
import '../motion/motion.dart';
import '../theme.dart';
import '../widgets/source_stamp.dart';
import '../widgets/ui_kit.dart';

/// Kerangka bersama: judul, memuat, gagal + coba lagi, isi, lalu stempel sumber.
class ExternalBlock<T> extends StatefulWidget {
  const ExternalBlock({super.key, required this.title, required this.load, required this.builder, required this.now});

  final String title;
  final Future<Envelope<T>> Function() load;
  final Widget Function(BuildContext, T) builder;
  final DateTime now;

  @override
  State<ExternalBlock<T>> createState() => _ExternalBlockState<T>();
}

class _ExternalBlockState<T> extends State<ExternalBlock<T>> {
  late Future<Envelope<T>> _future = widget.load();

  @override
  Widget build(BuildContext context) {
    return FadeSlideIn(
      index: 3,
      child: Cell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(widget.title, color: kMuted, weight: FontWeight.w500),
          const SizedBox(height: 12),
          FutureBuilder<Envelope<T>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Text('Memuat…', style: TextStyle(color: kMuted));
              }
              final env = snap.data;
              if (env == null) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Data belum tersedia saat ini.', style: TextStyle(color: kMuted)),
                    TextButton(
                      onPressed: () => setState(() {
                        _future = widget.load();
                      }),
                      child: const Text('Coba lagi'),
                    ),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  widget.builder(context, env.data),
                  const SizedBox(height: 14),
                  SourceStamp(meta: env.meta, now: widget.now),
                ],
              );
            },
          ),
        ],
      ),
    ),
    );
  }
}
