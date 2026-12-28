import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_shadow.dart';

/// Resolves and caches real book cover URLs while filtering out Google Books'
/// ~1.2KB gray "image not available" placeholder PNGs and Open Library 1x1 pixels.
class BookCoverResolver {
  BookCoverResolver._();

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 7),
    ),
  );

  static final Map<String, String?> _cache = {};
  static final Map<String, Future<String?>> _inFlight = {};

  static bool get _isFlutterTestEnvironment {
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    return bindingName.contains('TestWidgetsFlutterBinding') ||
        bindingName.contains('AutomatedTestWidgetsFlutterBinding');
  }

  static void clearCache() {
    _cache.clear();
    _inFlight.clear();
  }

  static String? cleanIsbn(String? raw) {
    final cleaned = (raw ?? '').replaceAll(RegExp(r'[^0-9Xx]'), '').trim();
    return cleaned.length >= 10 ? cleaned : null;
  }

  static bool isRealGoogleVolumeId(String? raw) {
    final gid = raw?.trim() ?? '';
    if (gid.isEmpty) return false;
    // Real Google Books volume IDs are 12-char base64url strings (may contain - or _).
    // Reject human-readable mock slugs like "clean-code-rcm".
    if (RegExp(r'^[a-z]+-[a-z]+').hasMatch(gid)) return false;
    return RegExp(r'^[A-Za-z0-9_-]{10,16}$').hasMatch(gid);
  }

  /// Normalizes an explicit cover URL so Open Library returns 404 instead of a 1x1 pixel,
  /// and upgrades http:// to https://.
  static String? normalizeDirectUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    var url = rawUrl.trim().replaceFirst('http://', 'https://');
    if (url.contains('covers.openlibrary.org/') &&
        !url.contains('default=false')) {
      url = url.contains('?') ? '$url&default=false' : '$url?default=false';
    }
    return url;
  }

  static bool isGoogleBooksContentUrl(String url) =>
      url.contains('books.google.com/books/content');

  /// Immediate synchronous best-effort URL (only returns URLs that return HTTP 404
  /// on missing covers rather than Google's HTTP 200 "image not available" PNG).
  static String? immediateSafeUrl({
    String? coverUrl,
    String? isbn,
  }) {
    final direct = normalizeDirectUrl(coverUrl);
    if (direct != null && !isGoogleBooksContentUrl(direct)) {
      return direct;
    }
    final normalizedIsbn = cleanIsbn(isbn);
    if (normalizedIsbn != null) {
      return 'https://covers.openlibrary.org/b/isbn/$normalizedIsbn-L.jpg?default=false';
    }
    return null;
  }

  static String cacheKey({
    required String title,
    String? author,
    String? isbn,
    String? googleBookId,
    String? coverUrl,
  }) {
    final normIsbn = cleanIsbn(isbn) ?? '';
    final gid = googleBookId?.trim() ?? '';
    final normTitle = title.trim().toLowerCase();
    final normAuthor = (author ?? '').trim().toLowerCase();
    final direct = (coverUrl ?? '').trim();
    return '$normIsbn|$gid|$normTitle|$normAuthor|$direct';
  }

  static String? getCached(String key) =>
      _cache.containsKey(key) ? _cache[key] : null;

  static bool hasCached(String key) => _cache.containsKey(key);

  /// Asynchronously discovers a verified real cover image URL via Open Library &
  /// Google Books APIs, filtering out "image not available" placeholder PNGs.
  static Future<String?> resolveVerifiedCover({
    required String title,
    String? author,
    String? isbn,
    String? googleBookId,
    String? coverUrl,
    bool skipDirectIsbn = false,
  }) {
    if (_isFlutterTestEnvironment) {
      return Future.value(null);
    }

    final key = cacheKey(
      title: title,
      author: author,
      isbn: isbn,
      googleBookId: googleBookId,
      coverUrl: coverUrl,
    );
    if (_cache.containsKey(key) && !skipDirectIsbn) {
      return Future.value(_cache[key]);
    }
    return _inFlight.putIfAbsent(key, () async {
      try {
        final resolved = await _doResolve(
          title: title,
          author: author,
          isbn: isbn,
          googleBookId: googleBookId,
          coverUrl: coverUrl,
          skipDirectIsbn: skipDirectIsbn,
        );
        _cache[key] = resolved;
        return resolved;
      } finally {
        _inFlight.remove(key);
      }
    });
  }

  static Future<String?> _doResolve({
    required String title,
    String? author,
    String? isbn,
    String? googleBookId,
    String? coverUrl,
    required bool skipDirectIsbn,
  }) async {
    final direct = normalizeDirectUrl(coverUrl);
    if (direct != null) {
      if (await _isValidImageUrl(direct)) {
        return direct;
      }
    }

    final normIsbn = cleanIsbn(isbn);
    if (!skipDirectIsbn && normIsbn != null) {
      final openLibIsbnUrl =
          'https://covers.openlibrary.org/b/isbn/$normIsbn-L.jpg?default=false';
      if (await _isValidImageUrl(openLibIsbnUrl)) {
        return openLibIsbnUrl;
      }
    }

    // 1. Search Open Library first (fast, no anonymous 429 quota limits)
    final cleanTitle = title.trim();
    final primaryAuthor = (author ?? '').split(',').first.trim();
    final openLibSearchCover = await _searchOpenLibraryCover(
      title: cleanTitle,
      author: primaryAuthor,
      isbn: normIsbn,
    );
    if (openLibSearchCover != null) return openLibSearchCover;

    // 2. Fallback: Check Google Books Volume ID or Search API
    if (isRealGoogleVolumeId(googleBookId)) {
      final gid = googleBookId!.trim();
      final thumb = await _fetchGoogleVolumeCoverById(gid);
      if (thumb != null) return thumb;
    }

    if (normIsbn != null) {
      final byIsbn = await _searchGoogleBooksCover('isbn:$normIsbn');
      if (byIsbn != null) return byIsbn;
    }

    if (cleanTitle.isNotEmpty) {
      final q = primaryAuthor.isNotEmpty &&
              !primaryAuthor.toLowerCase().contains('unknown')
          ? 'intitle:$cleanTitle inauthor:$primaryAuthor'
          : 'intitle:$cleanTitle';
      final byTitle = await _searchGoogleBooksCover(q);
      if (byTitle != null) return byTitle;
    }

    return null;
  }

  static Future<String?> _fetchGoogleVolumeCoverById(String volumeId) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        'https://www.googleapis.com/books/v1/volumes/$volumeId',
      );
      final url = _extractGoogleThumbnail(res.data);
      if (url != null && await _isValidImageUrl(url)) {
        return url;
      }
    } catch (_) {}
    return null;
  }

  static Future<String?> _searchGoogleBooksCover(String query) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        'https://www.googleapis.com/books/v1/volumes',
        queryParameters: {'q': query, 'maxResults': 4},
      );
      final items = res.data?['items'];
      if (items is! List) return null;

      for (final item in items.whereType<Map<String, dynamic>>()) {
        final url = _extractGoogleThumbnail(item);
        if (url != null && await _isValidImageUrl(url)) {
          return url;
        }
      }
    } catch (_) {}
    return null;
  }

  static String? _extractGoogleThumbnail(Map<String, dynamic>? item) {
    final volumeInfo = item?['volumeInfo'] as Map<String, dynamic>?;
    final links = volumeInfo?['imageLinks'] as Map<String, dynamic>?;
    final raw = (links?['thumbnail'] ?? links?['smallThumbnail'])?.toString();
    if (raw == null || raw.trim().isEmpty) return null;
    return raw
        .trim()
        .replaceFirst('http://', 'https://')
        .replaceAll('&edge=curl', '');
  }

  static Future<String?> _searchOpenLibraryCover({
    required String title,
    required String author,
    String? isbn,
  }) async {
    try {
      final params = <String, dynamic>{
        'limit': 3,
        'fields': 'cover_i,title',
      };
      if (isbn != null) {
        params['isbn'] = isbn;
      } else if (title.isNotEmpty) {
        params['title'] = title;
        if (author.isNotEmpty && !author.toLowerCase().contains('unknown')) {
          params['author'] = author;
        }
      } else {
        return null;
      }

      final res = await _dio.get<Map<String, dynamic>>(
        'https://openlibrary.org/search.json',
        queryParameters: params,
      );
      final docs = res.data?['docs'];
      if (docs is! List) return null;
      for (final doc in docs.whereType<Map<String, dynamic>>()) {
        final coverId = doc['cover_i'];
        if (coverId != null) {
          final url = 'https://covers.openlibrary.org/b/id/$coverId-L.jpg';
          if (await _isValidImageUrl(url)) return url;
        }
      }
    } catch (_) {}
    return null;
  }

  /// Verifies that [url] returns a real book cover image and NOT Google Books'
  /// ~1,269-byte "image not available" placeholder PNG or a tiny 1x1 pixel GIF.
  static Future<bool> _isValidImageUrl(String url) async {
    try {
      final res = await _dio.get<List<int>>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: true,
          validateStatus: (status) => status != null && status < 400,
        ),
      );
      final bytes = res.data;
      if (bytes == null || bytes.length < 2600) {
        // Google's "image not available" PNG is ~1,269 bytes;
        // Open Library's blank 1x1 GIF is 43 bytes. Real covers are > 2.6 KB.
        return false;
      }
      final contentType =
          (res.headers.value('content-type') ?? '').toLowerCase();
      if (contentType.isNotEmpty && !contentType.startsWith('image/')) {
        return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}

/// Professional book cover widget inspired by Kindle, Goodreads & Google Play Books.
/// Automatically resolves verified cover art from explicit URL, ISBN, Google Books,
/// or Title + Author search—filtering out Google's "image not available" graphic
/// and falling back cleanly to a stylized hardcover spine.
class BookCoverWidget extends StatefulWidget {
  const BookCoverWidget({
    super.key,
    required this.title,
    this.author,
    this.coverUrl,
    this.isbn,
    this.googleBookId,
    this.width = 64,
    this.height = 94,
    this.borderRadius = 10,
    this.showShadow = true,
  });

  final String title;
  final String? author;
  final String? coverUrl;
  final String? isbn;
  final String? googleBookId;
  final double width;
  final double height;
  final double borderRadius;
  final bool showShadow;

  @override
  State<BookCoverWidget> createState() => _BookCoverWidgetState();
}

class _BookCoverWidgetState extends State<BookCoverWidget> {
  String? _activeUrl;
  bool _triedAsyncFallback = false;

  static const List<(Color, Color)> _coverGradients = [
    (Color(0xFF1E3A8A), Color(0xFF3B82F6)), // Royal Indigo
    (Color(0xFF0F766E), Color(0xFF14B8A6)), // Deep Teal
    (Color(0xFF4C1D95), Color(0xFF7C3AED)), // Rich Violet
    (Color(0xFF1E293B), Color(0xFF475569)), // Classic Slate
    (Color(0xFF7C2D12), Color(0xFFEA580C)), // Warm Terracotta
    (Color(0xFF14532D), Color(0xFF16A34A)), // Forest Emerald
    (Color(0xFF831843), Color(0xFFDB2777)), // Crimson Berry
  ];

  @override
  void initState() {
    super.initState();
    _initCoverResolution();
  }

  @override
  void didUpdateWidget(covariant BookCoverWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.title != widget.title ||
        oldWidget.isbn != widget.isbn ||
        oldWidget.googleBookId != widget.googleBookId ||
        oldWidget.coverUrl != widget.coverUrl) {
      _triedAsyncFallback = false;
      _initCoverResolution();
    }
  }

  void _initCoverResolution() {
    final key = BookCoverResolver.cacheKey(
      title: widget.title,
      author: widget.author,
      isbn: widget.isbn,
      googleBookId: widget.googleBookId,
      coverUrl: widget.coverUrl,
    );

    if (BookCoverResolver.hasCached(key)) {
      _activeUrl = BookCoverResolver.getCached(key);
      _triedAsyncFallback = true;
      return;
    }

    final immediate = BookCoverResolver.immediateSafeUrl(
      coverUrl: widget.coverUrl,
      isbn: widget.isbn,
    );
    if (immediate != null) {
      _activeUrl = immediate;
      return;
    }

    _activeUrl = null;
    _triggerAsyncDiscovery(skipDirectIsbn: false);
  }

  Future<void> _triggerAsyncDiscovery({required bool skipDirectIsbn}) async {
    if (_triedAsyncFallback) return;
    _triedAsyncFallback = true;

    final resolved = await BookCoverResolver.resolveVerifiedCover(
      title: widget.title,
      author: widget.author,
      isbn: widget.isbn,
      googleBookId: widget.googleBookId,
      coverUrl: widget.coverUrl,
      skipDirectIsbn: skipDirectIsbn,
    );
    if (!mounted) return;
    if (resolved != _activeUrl) {
      setState(() => _activeUrl = resolved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pair =
        _coverGradients[widget.title.hashCode.abs() % _coverGradients.length];
    final fallback = _StylizedHardcoverFallback(
      title: widget.title,
      author: widget.author,
      width: widget.width,
    );

    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [pair.$1, pair.$2],
        ),
        boxShadow: widget.showShadow ? AppShadows.bookCover : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: _activeUrl != null
          ? Image.network(
              _activeUrl!,
              width: widget.width,
              height: widget.height,
              fit: BoxFit.cover,
              frameBuilder: (context, child, frame, wasSync) {
                if (wasSync || frame != null) return child;
                return fallback;
              },
              errorBuilder: (_, _, _) {
                if (!_triedAsyncFallback) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      setState(() => _activeUrl = null);
                      _triggerAsyncDiscovery(skipDirectIsbn: true);
                    }
                  });
                }
                return fallback;
              },
            )
          : fallback,
    );
  }
}

class _StylizedHardcoverFallback extends StatelessWidget {
  const _StylizedHardcoverFallback({
    required this.title,
    this.author,
    required this.width,
  });

  final String title;
  final String? author;
  final double width;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final effectiveWidth =
            constraints.maxWidth.isFinite ? constraints.maxWidth : width;
        final isCompact = effectiveWidth < 80;
        final initials = title
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .take(2)
            .map((w) => w[0].toUpperCase())
            .join();

        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: isCompact ? 5 : 8,
                color: Colors.black.withValues(alpha: 0.22),
              ),
            ),
            Positioned(
              left: isCompact ? 5 : 8,
              top: 0,
              bottom: 0,
              child: Container(
                width: 1,
                color: Colors.white.withValues(alpha: 0.22),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                isCompact ? 9 : 14,
                isCompact ? 8 : 12,
                isCompact ? 6 : 10,
                isCompact ? 8 : 12,
              ),
              child: isCompact
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.auto_stories_rounded,
                          color: Colors.white.withValues(alpha: 0.9),
                          size: 18,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          initials.isEmpty ? 'BK' : initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.auto_stories_rounded,
                          color: Colors.white.withValues(alpha: 0.85),
                          size: 18,
                        ),
                        const Spacer(),
                        Text(
                          title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                        if (author != null && author!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            author!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}
