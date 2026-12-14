import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Decodes and caches base64 image bytes by source string so widget rebuilds
/// keep the exact same [Uint8List] reference and never blink or flicker.
class CachedBase64Image extends StatefulWidget {
  const CachedBase64Image({
    super.key,
    required this.source,
    this.fit = BoxFit.contain,
  });

  final String source;
  final BoxFit fit;

  static final Map<String, Uint8List> _bytesCache = <String, Uint8List>{};
  static const int _maxCacheEntries = 120;

  static Uint8List? decodeAndCache(String rawSource) {
    final trimmed = rawSource.trim();
    if (trimmed.isEmpty) return null;

    final existing = _bytesCache[trimmed];
    if (existing != null) return existing;

    String b64 = trimmed;
    if (trimmed.startsWith('data:image')) {
      final commaIdx = trimmed.indexOf(',');
      b64 = commaIdx != -1 ? trimmed.substring(commaIdx + 1) : trimmed;
    } else if (trimmed.length <= 50 || trimmed.contains(' ')) {
      return null;
    }

    try {
      final decoded = base64Decode(b64.replaceAll(RegExp(r'\s+'), ''));
      if (_bytesCache.length >= _maxCacheEntries) {
        _bytesCache.remove(_bytesCache.keys.first);
      }
      _bytesCache[trimmed] = decoded;
      return decoded;
    } catch (_) {
      return null;
    }
  }

  @override
  State<CachedBase64Image> createState() => _CachedBase64ImageState();
}

class _CachedBase64ImageState extends State<CachedBase64Image> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = CachedBase64Image.decodeAndCache(widget.source);
  }

  @override
  void didUpdateWidget(covariant CachedBase64Image oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) {
      _bytes = CachedBase64Image.decodeAndCache(widget.source);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes == null || bytes.isEmpty) {
      return const SizedBox.shrink();
    }
    return Image.memory(
      bytes,
      fit: widget.fit,
      gaplessPlayback: true,
    );
  }
}
