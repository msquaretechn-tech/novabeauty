import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

Uint8List? _decodeBase64Sync(String src) {
  try {
    final commaIdx = src.indexOf(',');
    final base64Str = commaIdx != -1 ? src.substring(commaIdx + 1) : src;
    return base64Decode(base64Str.trim());
  } catch (_) {
    return null;
  }
}

/// Bounded in-memory cache so large base64 images are decoded once and reused
/// across widget rebuilds instead of blocking the UI thread.
class _Base64MemoryCache {
  static const int _maxEntries = 50;
  static final LinkedHashMap<String, Uint8List> _cache = LinkedHashMap();

  static String _keyFor(String src) => '${src.length}:${src.hashCode}';

  static Uint8List? get(String src) {
    final key = _keyFor(src);
    final bytes = _cache.remove(key);
    if (bytes != null) {
      _cache[key] = bytes;
    }
    return bytes;
  }

  static void put(String src, Uint8List bytes) {
    final key = _keyFor(src);
    _cache.remove(key);
    if (_cache.length >= _maxEntries) {
      _cache.remove(_cache.keys.first);
    }
    _cache[key] = bytes;
  }
}

/// Asset, network, or base64 image with a branded placeholder when absent or invalid.
class AppImage extends StatefulWidget {
  final String? path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final BorderRadius borderRadius;
  final IconData placeholderIcon;

  const AppImage(
    this.path, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.borderRadius = BorderRadius.zero,
    this.placeholderIcon = Icons.spa_outlined,
  });

  @override
  State<AppImage> createState() => _AppImageState();
}

class _AppImageState extends State<AppImage> {
  Uint8List? _decodedBytes;
  bool _decoding = false;

  @override
  void initState() {
    super.initState();
    _prepareBase64();
  }

  @override
  void didUpdateWidget(covariant AppImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) {
      _decodedBytes = null;
      _decoding = false;
      _prepareBase64();
    }
  }

  void _prepareBase64() {
    final src = widget.path;
    if (src == null || !src.startsWith('data:image')) return;

    final cached = _Base64MemoryCache.get(src);
    if (cached != null) {
      _decodedBytes = cached;
      return;
    }

    // Small base64 strings can decode immediately; large payloads offload to an isolate.
    if (src.length <= 32768) {
      final bytes = _decodeBase64Sync(src);
      if (bytes != null) {
        _Base64MemoryCache.put(src, bytes);
        _decodedBytes = bytes;
      }
      return;
    }

    _decoding = true;
    compute(_decodeBase64Sync, src).then((bytes) {
      if (bytes != null) {
        _Base64MemoryCache.put(src, bytes);
      }
      if (!mounted || widget.path != src) return;
      setState(() {
        _decodedBytes = bytes;
        _decoding = false;
      });
    });
  }

  int? _cacheDim(double? dim, double dpr) {
    if (dim == null || !dim.isFinite || dim <= 0) return null;
    return (dim * dpr).round();
  }

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => Container(
      width: widget.width,
      height: widget.height,
      color: AppColors.goldTint,
      alignment: Alignment.center,
      child: Icon(widget.placeholderIcon, color: AppColors.gold),
    );

    final src = widget.path;
    if (src == null || src.isEmpty) {
      return ClipRRect(
        borderRadius: widget.borderRadius,
        child: placeholder(),
      );
    }

    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
    final rawCacheW = _cacheDim(widget.width, dpr);
    final rawCacheH = _cacheDim(widget.height, dpr);
    // Passing both cacheWidth and cacheHeight to ResizeImage stretches non-square
    // images to the target aspect ratio; pass at most one dimension.
    final int? cacheW = rawCacheW != null
        ? (rawCacheH != null && widget.fit == BoxFit.cover
              ? (rawCacheW * 1.5).round()
              : rawCacheW)
        : null;
    final int? cacheH = cacheW == null ? rawCacheH : null;

    Widget imageWidget;
    if (src.startsWith('data:image')) {
      if (_decodedBytes != null) {
        imageWidget = Image.memory(
          _decodedBytes!,
          width: widget.width,
          height: widget.height,
          fit: widget.fit,
          alignment: widget.alignment,
          cacheWidth: cacheW,
          cacheHeight: cacheH,
          gaplessPlayback: true,
          errorBuilder: (context, error, stackTrace) => placeholder(),
        );
      } else if (_decoding) {
        imageWidget = placeholder();
      } else {
        imageWidget = placeholder();
      }
    } else if (src.startsWith('http://') || src.startsWith('https://')) {
      imageWidget = Image.network(
        src,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        alignment: widget.alignment,
        cacheWidth: cacheW,
        cacheHeight: cacheH,
        errorBuilder: (context, error, stackTrace) => placeholder(),
      );
    } else {
      imageWidget = Image.asset(
        src,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        alignment: widget.alignment,
        errorBuilder: (context, error, stackTrace) => placeholder(),
      );
    }

    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: imageWidget,
    );
  }
}
