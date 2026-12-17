import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';

/// Mengubah byte gambar JPEG menjadi Data URI Base64 agar dapat disimpan langsung
/// di Cloud Firestore tanpa membutuhkan bucket Firebase Storage berbayar.
String encodeImageBytesToDataUri(Uint8List bytes) {
  return 'data:image/jpeg;base64,${base64Encode(bytes)}';
}

/// Mendekode Data URI Base64 menjadi byte gambar (null jika bukan data URI valid).
Uint8List? decodeImageDataUri(String? source) {
  if (source == null || !source.startsWith('data:image/')) return null;
  final commaIdx = source.indexOf(',');
  if (commaIdx == -1) return null;
  try {
    return base64Decode(source.substring(commaIdx + 1));
  } catch (_) {
    return null;
  }
}

/// Widget gambar destinasi yang mendukung baik foto unggahan Base64 (`data:image/...`)
/// maupun URL gambar jaringan (`https://...`), lengkap dengan cache decode ringan.
class DestinationImage extends StatelessWidget {
  const DestinationImage({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    required this.fallback,
  });

  final String? source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget fallback;

  static final Map<int, Uint8List> _decodedCache = <int, Uint8List>{};

  Uint8List? _resolveBase64Bytes(String raw) {
    final key = raw.hashCode;
    final cached = _decodedCache[key];
    if (cached != null) return cached;

    final bytes = decodeImageDataUri(raw);
    if (bytes != null) {
      if (_decodedCache.length > 40) {
        _decodedCache.remove(_decodedCache.keys.first);
      }
      _decodedCache[key] = bytes;
    }
    return bytes;
  }

  @override
  Widget build(BuildContext context) {
    final src = source?.trim();
    if (src == null || src.isEmpty) return fallback;

    if (src.startsWith('data:image/')) {
      final bytes = _resolveBase64Bytes(src);
      if (bytes == null) return fallback;
      return Image.memory(
        bytes,
        width: width,
        height: height,
        fit: fit,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    return Image.network(
      src,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
