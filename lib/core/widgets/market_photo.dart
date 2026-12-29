import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../state/consumer_store.dart';

/// Shows a public market photo, keeping the fallback visible until it loads.
class MarketPhoto extends StatefulWidget {
  final ConsumerStore store;
  final String path;
  final String semanticLabel;
  final Widget fallback;

  const MarketPhoto({
    super.key,
    required this.store,
    required this.path,
    required this.semanticLabel,
    required this.fallback,
  });

  @override
  State<MarketPhoto> createState() => _MarketPhotoState();
}

class _MarketPhotoState extends State<MarketPhoto> {
  late Future<Uint8List> _photo;

  @override
  void initState() {
    super.initState();
    _photo = widget.store.api.bytes(widget.path);
  }

  @override
  void didUpdateWidget(covariant MarketPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.store != widget.store || oldWidget.path != widget.path) {
      _photo = widget.store.api.bytes(widget.path);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: _photo,
    builder: (context, snapshot) {
      final bytes = snapshot.data;
      if (snapshot.connectionState != ConnectionState.done ||
          bytes == null ||
          bytes.isEmpty) {
        return widget.fallback;
      }
      return Image.memory(
        bytes,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        semanticLabel: widget.semanticLabel,
        errorBuilder: (_, _, _) => widget.fallback,
      );
    },
  );
}
