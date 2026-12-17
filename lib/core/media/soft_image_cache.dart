import 'dart:async';
import 'dart:collection';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Cache persistente com limite de arquivos. Nao armazena tokens ou dados
/// privados: usar somente URLs PUBLICAS de imagens da vitrine.
class SoftImageCache {
  SoftImageCache._();

  static final CacheManager manager = CacheManager(
    Config(
      'soft_ecommerce_public_images_v1',
      stalePeriod: const Duration(days: 7),
      maxNrOfCacheObjects: 350,
    ),
  );

  static ImageProvider<Object> provider(String url) =>
      CachedNetworkImageProvider(url, cacheManager: manager);

  static ImageProvider<Object> sizedProvider(String url, int? width) =>
      width == null ? provider(url) : ResizeImage.resizeIfNeeded(width, null, provider(url));

  // Shared queue, including Home/department/gallery prefetch. A maximum of two
  // jobs and 48 pending URLs prevents a scrolling catalog saturating mobile data.
  static final Queue<String> _pending = Queue<String>();
  static final Map<String, Completer<void>> _jobs = {};
  static int _running = 0;
  static Future<void> _schedule(String url) {
    final current = _jobs[url];
    if (current != null) return current.future;
    if (_pending.length >= 48) return Future<void>.value();
    final job = Completer<void>();
    _jobs[url] = job;
    _pending.add(url);
    _pump();
    return job.future;
  }
  static void _pump() {
    while (_running < 2 && _pending.isNotEmpty) {
      final url = _pending.removeFirst();
      _running++;
      unawaited(_download(url));
    }
  }
  static Future<void> _download(String url) async {
    try {
      final info = await manager.getFileFromCache(url);
      if (info == null || !info.validTill.isAfter(DateTime.now())) {
        await manager.downloadFile(url);
      }
    } catch (_) {
      // A failed prefetch must never replace the currently visible image.
    } finally {
      _jobs.remove(url)?.complete();
      _running--;
      _pump();
    }
  }

  static Future<void> warmPublicUrls(Iterable<String?> urls,
      {int maxItems = 12}) async {
    final unique = <String>{};
    final limit = maxItems.clamp(0, 24).toInt();
    if (limit == 0) return;
    for (final raw in urls) {
      final url = raw?.trim() ?? '';
      final uri = Uri.tryParse(url);
      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) continue;
      unique.add(url);
      if (unique.length >= limit) break;
    }
    await Future.wait(unique.map(_schedule));
  }

  static bool canSwapPhoto({required bool decoded, required bool stillVisible,
      required int revision, required int currentRevision}) =>
      decoded && stillVisible && revision == currentRevision;

  /// Decode the same sized provider used for presentation before switching pages.
  /// An HTTP response alone is not sufficient: corrupt/truncated images are skipped.
  static Future<bool> ready(BuildContext context, String url, {int? cacheWidth}) async {
    if (!context.mounted || url.trim().isEmpty) return false;
    var ok = true;
    try {
      if (Uri.tryParse(url)?.scheme == "https") {
        await _schedule(url).timeout(const Duration(seconds: 10));
      }
      if (!context.mounted) return false;
      await precacheImage(sizedProvider(url,cacheWidth),context,
        onError: (_,__) => ok=false).timeout(const Duration(seconds: 12));
      return ok && context.mounted;
    } catch (_) { return false; }
  }

}

/// Substituto de Image.network com a MESMA interface usada na loja,
/// mantendo errorBuilder, ajuste de imagem, semantica e transicoes.
class SoftCachedImage extends StatelessWidget {
  const SoftCachedImage.network(
    this.url, {
    super.key,
    this.width,
    this.height,
    this.fit,
    this.alignment = Alignment.center,
    this.cacheWidth,
    this.errorBuilder,
    this.loadingBuilder,
    this.semanticLabel,
    this.gaplessPlayback = false,
    this.filterQuality = FilterQuality.low,
  });

  final String url;
  final double? width, height;
  final BoxFit? fit;
  final AlignmentGeometry alignment;
  final int? cacheWidth;
  final ImageErrorWidgetBuilder? errorBuilder;
  final ImageLoadingBuilder? loadingBuilder;
  final String? semanticLabel;
  final bool gaplessPlayback;
  final FilterQuality filterQuality;

  @override
  Widget build(BuildContext context) {
    final image = SoftImageCache.sizedProvider(url, cacheWidth);
    return Image(
      image: image,
      fit: fit,
      alignment: alignment,
      width: width,
      height: height,
      semanticLabel: semanticLabel,
      gaplessPlayback: gaplessPlayback,
      filterQuality: filterQuality,
      errorBuilder: errorBuilder,
      loadingBuilder: loadingBuilder,
    );
  }
}
