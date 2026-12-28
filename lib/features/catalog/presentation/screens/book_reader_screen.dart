import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../core/storage/library_preferences_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/book_cover_widget.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../ai_assistant/data/ai_assistant_repository.dart';
import '../../data/digital_book_source_service.dart';
import '../../domain/models/book.dart';

enum ReaderPaperTheme { light, sepia, dark }

class BookReaderArgs {
  const BookReaderArgs({
    this.bookId,
    required this.title,
    required this.authors,
    this.isbn,
    this.googleBookId,
    this.description,
    this.categoryName,
    this.coverUrl,
    this.pdfUrl,
  });

  final int? bookId;
  final String title;
  final String authors;
  final String? isbn;
  final String? googleBookId;
  final String? description;
  final String? categoryName;
  final String? coverUrl;
  final String? pdfUrl;

  String get bookKey => (bookId != null && bookId! > 0)
      ? 'book_$bookId'
      : 'book_${isbn ?? title}';

  factory BookReaderArgs.fromBook(Book book) {
    return BookReaderArgs(
      bookId: book.id > 0 ? book.id : null,
      title: book.title,
      authors: book.authors,
      isbn: book.isbn,
      googleBookId: book.googleBookId,
      description: book.description,
      categoryName: book.category?.name,
      coverUrl: book.coverUrl,
      pdfUrl: book.pdfUrl,
    );
  }
}

class BookReaderScreen extends ConsumerStatefulWidget {
  const BookReaderScreen({
    super.key,
    required this.args,
  });

  final BookReaderArgs args;

  @override
  ConsumerState<BookReaderScreen> createState() => _BookReaderScreenState();
}

class _BookReaderScreenState extends ConsumerState<BookReaderScreen> {
  PageController? _pageController;
  final TextEditingController _searchController = TextEditingController();

  bool _isResolving = true;
  DigitalBookResolution? _resolution;
  List<DigitalSourceOption> _sources = const [];
  int _selectedSourceIndex = 0;

  int _currentPage = 0;
  int _embeddedEstimatedPage = 0;
  static const int _embeddedTotalSteps = 25;

  bool _isFullscreen = false;
  bool _showSearchBar = false;
  String _searchQuery = '';
  List<int> _searchMatchedPages = const [];
  int _activeMatchCursor = 0;

  WebViewController? _webViewController;
  int _webProgress = 0;
  String? _webError;

  bool get _supportsWebView => WebViewPlatform.instance != null;

  @override
  void initState() {
    super.initState();
    _loadDigitalSources();
  }

  @override
  void dispose() {
    _pageController?.dispose();
    _searchController.dispose();
    super.dispose();
  }

  ReaderPaperTheme _themeFromName(String raw) {
    return switch (raw) {
      'light' || 'paper' => ReaderPaperTheme.light,
      'dark' || 'night' => ReaderPaperTheme.dark,
      _ => ReaderPaperTheme.sepia,
    };
  }

  String _themeToName(ReaderPaperTheme theme) {
    return switch (theme) {
      ReaderPaperTheme.light => 'light',
      ReaderPaperTheme.sepia => 'sepia',
      ReaderPaperTheme.dark => 'dark',
    };
  }

  Future<void> _loadDigitalSources() async {
    setState(() {
      _isResolving = true;
      _webError = null;
    });

    final savedProgress =
        ref.read(libraryPreferencesProvider).progressFor(widget.args.bookKey);

    final service = ref.read(digitalBookSourceServiceProvider);
    final resolved = await service.resolveSources(
      title: widget.args.title,
      authors: widget.args.authors,
      isbn: widget.args.isbn,
      googleBookId: widget.args.googleBookId,
      pdfUrl: widget.args.pdfUrl,
      existingDescription: widget.args.description,
      existingCoverUrl: widget.args.coverUrl,
    );

    if (!mounted) return;

    var initialSourceIdx = 0;
    var initialPage = 0;
    final discoveredSources = List<DigitalSourceOption>.of(resolved.sources);

    if (savedProgress != null && discoveredSources.isNotEmpty) {
      final matchedIdx = discoveredSources.indexWhere(
        (s) => s.kind.name == savedProgress.sourceType,
      );
      if (matchedIdx >= 0) {
        initialSourceIdx = matchedIdx;
        final maxPages = discoveredSources[matchedIdx].pages.isNotEmpty
            ? discoveredSources[matchedIdx].pages.length
            : _embeddedTotalSteps;
        initialPage = savedProgress.currentPage.clamp(0, maxPages - 1);
      }
    }

    _pageController?.dispose();
    _pageController = PageController(initialPage: initialPage);

    setState(() {
      _resolution = resolved;
      _sources = discoveredSources;
      _selectedSourceIndex = initialSourceIdx;
      _currentPage = initialPage;
      _embeddedEstimatedPage = initialPage;
      _isResolving = false;
    });

    if (discoveredSources.isNotEmpty) {
      final active = discoveredSources[initialSourceIdx];
      if (active.kind != DigitalSourceKind.gutenbergText) {
        _loadSourceIntoWebView(active);
      }
      _recordProgress(active, initialPage);
    }
  }

  DigitalSourceOption? get _activeSource {
    if (_sources.isEmpty) return null;
    return _sources[_selectedSourceIndex.clamp(0, _sources.length - 1)];
  }

  void _selectSource(int index) {
    if (index < 0 || index >= _sources.length || index == _selectedSourceIndex) {
      return;
    }
    final next = _sources[index];
    setState(() {
      _selectedSourceIndex = index;
      _currentPage = 0;
      _embeddedEstimatedPage = 0;
      _searchMatchedPages = const [];
      _searchQuery = '';
      _searchController.clear();
    });
    _pageController?.dispose();
    _pageController = PageController(initialPage: 0);

    if (next.kind != DigitalSourceKind.gutenbergText) {
      _loadSourceIntoWebView(next);
    }
    _recordProgress(next, 0);
  }

  void _recordProgress(DigitalSourceOption source, int pageIndex) {
    final total = source.pages.isNotEmpty
        ? source.pages.length
        : _embeddedTotalSteps;
    ref.read(libraryPreferencesProvider.notifier).saveReadingProgress(
          ReadingProgressEntry(
            bookKey: widget.args.bookKey,
            bookId: widget.args.bookId,
            title: widget.args.title,
            authors: widget.args.authors,
            isbn: widget.args.isbn,
            googleBookId: widget.args.googleBookId,
            categoryName: widget.args.categoryName,
            coverUrl: _resolution?.coverUrl ?? widget.args.coverUrl,
            pdfUrl: widget.args.pdfUrl,
            description:
                _resolution?.publisherDescription ?? widget.args.description,
            currentPage: pageIndex.clamp(0, total - 1),
            totalPages: total,
            sourceType: source.kind.name,
            updatedAt: DateTime.now(),
          ),
        );
  }

  void _jumpToNativePage(int pageIndex) {
    final source = _activeSource;
    if (source == null || source.pages.isEmpty) return;
    final target = pageIndex.clamp(0, source.pages.length - 1);
    setState(() => _currentPage = target);
    if (_pageController?.hasClients == true) {
      _pageController!.animateToPage(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    } else {
      _pageController?.dispose();
      _pageController = PageController(initialPage: target);
    }
    _recordProgress(source, target);
  }

  void _handleGoogleEmbedUnavailable() {
    if (!mounted) return;
    final current = _activeSource;
    if (current == null ||
        current.kind != DigitalSourceKind.googleBooksEmbed) {
      return;
    }

    // Remove the non-working Google preview option and automatically switch
    // to another working digital source (e.g. Open Library / Archive BookReader)
    // or show the clean restricted overview screen instead of a blank frame.
    final updated = List<DigitalSourceOption>.of(_sources)
      ..removeAt(_selectedSourceIndex.clamp(0, _sources.length - 1));

    setState(() {
      _sources = updated;
      _selectedSourceIndex = 0;
      _currentPage = 0;
      _embeddedEstimatedPage = 0;
    });

    if (updated.isNotEmpty) {
      final next = updated.first;
      if (next.kind != DigitalSourceKind.gutenbergText) {
        _loadSourceIntoWebView(next);
      }
      _recordProgress(next, 0);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Switched to ${next.providerName} (Google preview restricted in your region).',
            ),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 84),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }

  void _loadSourceIntoWebView(DigitalSourceOption source) {
    if (!_supportsWebView) return;

    _webViewController ??= WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'ReaderBridge',
        onMessageReceived: (msg) {
          if (msg.message == 'google_embed_unavailable') {
            _handleGoogleEmbedUnavailable();
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _webProgress = p);
          },
          onPageStarted: (_) {
            if (mounted) {
              setState(() {
                _webError = null;
                _webProgress = 12;
              });
            }
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _webProgress = 100);
          },
          onWebResourceError: (err) {
            if (err.isForMainFrame == true && mounted) {
              setState(() {
                _webError =
                    'Unable to load digital pages (${err.description}). Check your internet connection and retry.';
              });
            }
          },
        ),
      );

    setState(() {
      _webError = null;
      _webProgress = 10;
    });

    switch (source.kind) {
      case DigitalSourceKind.googleBooksEmbed:
        final candidates = source.candidateIdentifiers.isNotEmpty
            ? source.candidateIdentifiers
            : [if (source.identifier != null) source.identifier!];
        final html = _buildGoogleViewerHtml(
          identifiers: candidates,
          initialSearch: _searchQuery,
        );
        _webViewController!.loadHtmlString(
          html,
          baseUrl: 'https://books.google.com',
        );
      case DigitalSourceKind.openLibraryEmbed:
        final url = source.embedUrl ?? 'https://openlibrary.org';
        _webViewController!.loadRequest(Uri.parse(url));
      case DigitalSourceKind.pdfEmbed:
        final pdfUrl = source.embedUrl ?? '';
        // Google Docs / Mozilla PDF.js compatible embedded mobile PDF viewer
        final encoded = Uri.encodeComponent(pdfUrl);
        final viewerUri = Uri.parse(
          'https://docs.google.com/gview?embedded=true&url=$encoded',
        );
        _webViewController!.loadRequest(viewerUri);
      case DigitalSourceKind.gutenbergText:
        break;
    }
  }

  String _buildGoogleViewerHtml({
    required List<String> identifiers,
    String initialSearch = '',
  }) {
    final safeIds = jsonEncode(identifiers);
    final safeQuery = jsonEncode(initialSearch.trim());
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=3.0">
  <style>
    html, body {
      margin: 0;
      padding: 0;
      width: 100%;
      height: 100%;
      background: #f6efe0;
      overflow: hidden;
      font-family: -apple-system, BlinkMacSystemFont, sans-serif;
    }
    #viewerCanvas { width: 100%; height: 100vh; }
  </style>
  <script type="text/javascript" src="https://www.google.com/books/jsapi.js"></script>
  <script type="text/javascript">
    google.books.load();
    window.bookViewer = null;
    function onNotFound() {
      if (window.ReaderBridge && window.ReaderBridge.postMessage) {
        window.ReaderBridge.postMessage('google_embed_unavailable');
      }
    }
    function onLoaded() {
      var q = $safeQuery;
      if (q && q.length > 0 && window.bookViewer && window.bookViewer.highlight) {
        window.bookViewer.highlight(q);
      }
    }
    function initViewer() {
      window.bookViewer = new google.books.DefaultViewer(
        document.getElementById('viewerCanvas')
      );
      window.bookViewer.load($safeIds, onNotFound, onLoaded);
    }
    google.books.setOnLoadCallback(initViewer);
  </script>
</head>
<body>
  <div id="viewerCanvas"></div>
</body>
</html>
''';
  }

  Future<void> _embeddedNextPage() async {
    final source = _activeSource;
    if (source == null || _webViewController == null) return;
    if (source.kind == DigitalSourceKind.googleBooksEmbed) {
      await _webViewController!.runJavaScript(
        'if (window.bookViewer && window.bookViewer.nextPage) { window.bookViewer.nextPage(); }',
      );
    } else {
      await _webViewController!.runJavaScript(
        'window.scrollBy({ top: window.innerHeight * 0.85, behavior: "smooth" });',
      );
    }
    final next = (_embeddedEstimatedPage + 1).clamp(0, _embeddedTotalSteps - 1);
    setState(() => _embeddedEstimatedPage = next);
    _recordProgress(source, next);
  }

  Future<void> _embeddedPrevPage() async {
    final source = _activeSource;
    if (source == null || _webViewController == null) return;
    if (source.kind == DigitalSourceKind.googleBooksEmbed) {
      await _webViewController!.runJavaScript(
        'if (window.bookViewer && window.bookViewer.previousPage) { window.bookViewer.previousPage(); }',
      );
    } else {
      await _webViewController!.runJavaScript(
        'window.scrollBy({ top: -window.innerHeight * 0.85, behavior: "smooth" });',
      );
    }
    final prev = (_embeddedEstimatedPage - 1).clamp(0, _embeddedTotalSteps - 1);
    setState(() => _embeddedEstimatedPage = prev);
    _recordProgress(source, prev);
  }

  Future<void> _embeddedZoom(bool zoomIn) async {
    if (_webViewController == null) return;
    final method = zoomIn ? 'zoomIn' : 'zoomOut';
    await _webViewController!.runJavaScript(
      'if (window.bookViewer && window.bookViewer.$method) { window.bookViewer.$method(); }',
    );
  }

  void _runBookSearch(String query) {
    final trimmed = query.trim();
    final source = _activeSource;
    setState(() => _searchQuery = trimmed);
    if (source == null) return;

    if (source.kind == DigitalSourceKind.gutenbergText) {
      if (trimmed.isEmpty) {
        setState(() {
          _searchMatchedPages = const [];
          _activeMatchCursor = 0;
        });
        return;
      }
      final lower = trimmed.toLowerCase();
      final matches = <int>[];
      for (var i = 0; i < source.pages.length; i++) {
        if (source.pages[i].toLowerCase().contains(lower)) {
          matches.add(i);
        }
      }
      setState(() {
        _searchMatchedPages = matches;
        _activeMatchCursor = 0;
      });
      if (matches.isNotEmpty) {
        _jumpToNativePage(matches.first);
      }
    } else if (_webViewController != null) {
      if (source.kind == DigitalSourceKind.googleBooksEmbed) {
        final safe = jsonEncode(trimmed);
        _webViewController!.runJavaScript(
          'if (window.bookViewer && window.bookViewer.highlight) { window.bookViewer.highlight($safe); } else { window.find($safe); }',
        );
      } else if (trimmed.isNotEmpty) {
        final safe = jsonEncode(trimmed);
        _webViewController!.runJavaScript('window.find($safe);');
      }
    }
  }

  void _stepSearchMatch(int delta) {
    if (_searchMatchedPages.isEmpty) return;
    final next = (_activeMatchCursor + delta) % _searchMatchedPages.length;
    final normalized = next < 0 ? _searchMatchedPages.length - 1 : next;
    setState(() => _activeMatchCursor = normalized);
    _jumpToNativePage(_searchMatchedPages[normalized]);
  }

  void _toggleCurrentBookmark() {
    final source = _activeSource;
    if (source == null) return;
    final prefs = ref.read(libraryPreferencesProvider);
    final pageIdx = source.kind == DigitalSourceKind.gutenbergText
        ? _currentPage
        : _embeddedEstimatedPage;
    final existing = prefs
        .bookmarksFor(widget.args.bookKey)
        .where((b) => b.pageIndex == pageIdx && b.sourceType == source.kind.name)
        .toList();

    if (existing.isNotEmpty) {
      ref
          .read(libraryPreferencesProvider.notifier)
          .removeBookmark(existing.first.id);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Bookmark removed'),
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.fromLTRB(16, 0, 16, 84),
            duration: Duration(milliseconds: 1400),
          ),
        );
      return;
    }

    final excerpt = source.pages.isNotEmpty && pageIdx < source.pages.length
        ? source.pages[pageIdx]
            .replaceAll('\n', ' ')
            .substring(0, source.pages[pageIdx].length.clamp(0, 90))
        : '${source.providerName} · Section ${pageIdx + 1}';

    ref.read(libraryPreferencesProvider.notifier).addBookmark(
          bookKey: widget.args.bookKey,
          bookTitle: widget.args.title,
          pageIndex: pageIdx,
          label: 'Page ${pageIdx + 1} (${source.label})',
          excerpt: excerpt,
          sourceType: source.kind.name,
        );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Bookmarked Page ${pageIdx + 1}'),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 84),
          duration: const Duration(milliseconds: 1400),
        ),
      );
  }

  void _openTocAndBookmarksSheet() {
    final source = _activeSource;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.62,
          maxChildSize: 0.88,
          minChildSize: 0.4,
          builder: (ctx, scrollController) {
            return Consumer(
              builder: (context, ref, _) {
                final bookmarks = ref
                    .watch(libraryPreferencesProvider)
                    .bookmarksFor(widget.args.bookKey);
                final toc = source?.toc ?? const <TocChapter>[];

                return DefaultTabController(
                  length: 2,
                  child: Column(
                    children: [
                      TabBar(
                        tabs: [
                          Tab(text: 'Contents (${toc.length})'),
                          Tab(text: 'Bookmarks (${bookmarks.length})'),
                        ],
                      ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            toc.isEmpty
                                ? const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(24),
                                      child: Text(
                                        'Table of contents is available for full-text public-domain editions or inside the embedded viewer menu.',
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  )
                                : ListView.separated(
                                    controller: scrollController,
                                    itemCount: toc.length,
                                    separatorBuilder: (_, _) =>
                                        const Divider(height: 1),
                                    itemBuilder: (context, index) {
                                      final chapter = toc[index];
                                      final isCurrent =
                                          _currentPage >= chapter.pageIndex &&
                                              (index == toc.length - 1 ||
                                                  _currentPage <
                                                      toc[index + 1].pageIndex);
                                      return ListTile(
                                        selected: isCurrent,
                                        title: Text(
                                          chapter.title,
                                          style: TextStyle(
                                            fontWeight: isCurrent
                                                ? FontWeight.w800
                                                : FontWeight.w500,
                                          ),
                                        ),
                                        trailing: Text(
                                          'p. ${chapter.pageIndex + 1}',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        onTap: () {
                                          Navigator.pop(sheetCtx);
                                          _jumpToNativePage(chapter.pageIndex);
                                        },
                                      );
                                    },
                                  ),
                            bookmarks.isEmpty
                                ? const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(24),
                                      child: Text(
                                        'No bookmarks yet. Tap the bookmark icon while reading to save your spot.',
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: bookmarks.length,
                                    separatorBuilder: (_, _) =>
                                        const Divider(height: 1),
                                    itemBuilder: (context, index) {
                                      final bm = bookmarks[index];
                                      return ListTile(
                                        leading: const Icon(
                                          Icons.bookmark_rounded,
                                        ),
                                        title: Text(
                                          bm.label,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        subtitle: Text(
                                          bm.excerpt,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        trailing: IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                          ),
                                          onPressed: () => ref
                                              .read(libraryPreferencesProvider
                                                  .notifier)
                                              .removeBookmark(bm.id),
                                        ),
                                        onTap: () {
                                          Navigator.pop(sheetCtx);
                                          final sIdx = _sources.indexWhere(
                                            (s) =>
                                                s.kind.name == bm.sourceType,
                                          );
                                          if (sIdx >= 0 &&
                                              sIdx != _selectedSourceIndex) {
                                            _selectSource(sIdx);
                                          }
                                          if (_activeSource?.kind ==
                                              DigitalSourceKind.gutenbergText) {
                                            _jumpToNativePage(bm.pageIndex);
                                          } else {
                                            setState(() {
                                              _embeddedEstimatedPage =
                                                  bm.pageIndex;
                                            });
                                          }
                                        },
                                      );
                                    },
                                  ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _openAppearanceSheet(ReaderPaperTheme currentTheme, double fontSize) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) {
        return Consumer(
          builder: (context, ref, _) {
            final prefs = ref.watch(libraryPreferencesProvider);
            final theme = _themeFromName(prefs.readerTheme);
            final size = prefs.readerFontSize;
            final isEmbedded =
                _activeSource != null &&
                _activeSource!.kind != DigitalSourceKind.gutenbergText;

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Reading Appearance',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Page Theme',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _AppearanceThemeTile(
                          label: 'Light',
                          bg: const Color(0xFFFFFFFF),
                          fg: const Color(0xFF0F172A),
                          selected: theme == ReaderPaperTheme.light,
                          onTap: () => ref
                              .read(libraryPreferencesProvider.notifier)
                              .setReaderTheme(
                                _themeToName(ReaderPaperTheme.light),
                              ),
                        ),
                        const SizedBox(width: 10),
                        _AppearanceThemeTile(
                          label: 'Sepia',
                          bg: const Color(0xFFF6EFE0),
                          fg: const Color(0xFF2C2217),
                          selected: theme == ReaderPaperTheme.sepia,
                          onTap: () => ref
                              .read(libraryPreferencesProvider.notifier)
                              .setReaderTheme(
                                _themeToName(ReaderPaperTheme.sepia),
                              ),
                        ),
                        const SizedBox(width: 10),
                        _AppearanceThemeTile(
                          label: 'Dark',
                          bg: const Color(0xFF0F172A),
                          fg: const Color(0xFFF1F5F9),
                          selected: theme == ReaderPaperTheme.dark,
                          onTap: () => ref
                              .read(libraryPreferencesProvider.notifier)
                              .setReaderTheme(
                                _themeToName(ReaderPaperTheme.dark),
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (isEmbedded) ...[
                      const Text(
                        'Embedded Page Zoom',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _embeddedZoom(false),
                              icon: const Icon(Icons.zoom_out_rounded),
                              label: const Text('Zoom Out'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _embeddedZoom(true),
                              icon: const Icon(Icons.zoom_in_rounded),
                              label: const Text('Zoom In'),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Font Size',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${size.round()} pt',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: size,
                        min: 13,
                        max: 26,
                        divisions: 13,
                        onChanged: (v) => ref
                            .read(libraryPreferencesProvider.notifier)
                            .setReaderFontSize(v),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openAiStudyCompanionSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _AiBookStudyCompanionSheet(
        title: widget.args.title,
        authors: widget.args.authors,
        accessibleExcerpt: _activeSource?.pages.isNotEmpty == true
            ? _activeSource!.pages[_currentPage.clamp(
                0,
                _activeSource!.pages.length - 1,
              )]
            : (_resolution?.publisherDescription ?? widget.args.description),
      ),
    );
  }

  (Color bg, Color cardBg, Color textPrimary, Color textSecondary, Color border)
      _paletteFor(ReaderPaperTheme theme) {
    return switch (theme) {
      ReaderPaperTheme.light => (
          const Color(0xFFF8FAFC),
          const Color(0xFFFFFFFF),
          const Color(0xFF0F172A),
          const Color(0xFF475569),
          const Color(0xFFE2E8F0),
        ),
      ReaderPaperTheme.sepia => (
          const Color(0xFFF5EEDC),
          const Color(0xFFFFFCF5),
          const Color(0xFF2B2118),
          const Color(0xFF6B5842),
          const Color(0xFFE4D5B7),
        ),
      ReaderPaperTheme.dark => (
          const Color(0xFF0B1120),
          const Color(0xFF141D2F),
          const Color(0xFFE2E8F0),
          const Color(0xFF94A3B8),
          const Color(0xFF26334D),
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(libraryPreferencesProvider);
    final paperTheme = _themeFromName(prefs.readerTheme);
    final fontSize = prefs.readerFontSize;
    final (bg, cardBg, textPrimary, textSecondary, border) =
        _paletteFor(paperTheme);

    final activeSource = _activeSource;
    final currentPageIdx = activeSource?.kind == DigitalSourceKind.gutenbergText
        ? _currentPage
        : _embeddedEstimatedPage;
    final isBookmarked = activeSource != null &&
        prefs.bookmarksFor(widget.args.bookKey).any(
              (b) =>
                  b.pageIndex == currentPageIdx &&
                  b.sourceType == activeSource.kind.name,
            );

    return Scaffold(
      backgroundColor: bg,
      appBar: _isFullscreen
          ? null
          : AppBar(
              backgroundColor: cardBg,
              foregroundColor: textPrimary,
              elevation: 0,
              titleSpacing: 0,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.args.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textPrimary,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (activeSource != null)
                    Text(
                      activeSource.accessBadgeLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: activeSource.isFullBook
                            ? AppColors.success
                            : AppColors.warning,
                      ),
                    ),
                ],
              ),
              actions: [
                if (activeSource != null) ...[
                  IconButton(
                    tooltip: 'Search in book',
                    onPressed: () =>
                        setState(() => _showSearchBar = !_showSearchBar),
                    icon: Icon(
                      _showSearchBar
                          ? Icons.search_off_rounded
                          : Icons.search_rounded,
                      size: 21,
                    ),
                  ),
                  IconButton(
                    tooltip: isBookmarked ? 'Remove bookmark' : 'Add bookmark',
                    onPressed: _toggleCurrentBookmark,
                    icon: Icon(
                      isBookmarked
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      color: isBookmarked ? AppColors.primaryLight : null,
                      size: 21,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Contents & Bookmarks',
                    onPressed: _openTocAndBookmarksSheet,
                    icon: const Icon(Icons.toc_rounded, size: 22),
                  ),
                  IconButton(
                    tooltip: 'Appearance & Font Size',
                    onPressed: () =>
                        _openAppearanceSheet(paperTheme, fontSize),
                    icon: const Icon(Icons.text_fields_rounded, size: 20),
                  ),
                  IconButton(
                    tooltip: 'Fullscreen reading',
                    onPressed: () => setState(() => _isFullscreen = true),
                    icon: const Icon(Icons.fullscreen_rounded, size: 22),
                  ),
                ],
              ],
            ),
      body: SafeArea(
        child: Stack(
          children: [
            if (_isResolving)
              _buildLoadingState(textPrimary, textSecondary)
            else if (activeSource == null)
              _buildCopyrightUnavailableState(
                cardBg: cardBg,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                border: border,
              )
            else
              Column(
                children: [
                  // Source switcher & access disclosure bar (hidden in fullscreen)
                  if (!_isFullscreen &&
                      (_sources.length > 1 || !activeSource.isFullBook))
                    Container(
                      width: double.infinity,
                      color: cardBg,
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_sources.length > 1)
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (var i = 0;
                                      i < _sources.length;
                                      i++) ...[
                                    if (i > 0) const SizedBox(width: 8),
                                    ChoiceChip(
                                      label: Text(
                                        _sources[i].label,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      selected: i == _selectedSourceIndex,
                                      onSelected: (_) => _selectSource(i),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          if (activeSource.notice != null &&
                              !activeSource.isFullBook)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.info_outline_rounded,
                                    size: 14,
                                    color: AppColors.warning,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      activeSource.notice!,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),

                  // In-book search bar
                  if (_showSearchBar && !_isFullscreen)
                    Container(
                      color: cardBg,
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              autofocus: true,
                              textInputAction: TextInputAction.search,
                              onSubmitted: _runBookSearch,
                              style: TextStyle(color: textPrimary, fontSize: 14),
                              decoration: InputDecoration(
                                hintText: 'Search inside this book...',
                                isDense: true,
                                fillColor: bg,
                                prefixIcon:
                                    const Icon(Icons.search_rounded, size: 18),
                                suffixIcon: _searchQuery.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(
                                          Icons.clear_rounded,
                                          size: 18,
                                        ),
                                        onPressed: () {
                                          _searchController.clear();
                                          _runBookSearch('');
                                        },
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          if (activeSource.kind ==
                                  DigitalSourceKind.gutenbergText &&
                              _searchQuery.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Text(
                              _searchMatchedPages.isEmpty
                                  ? '0/0'
                                  : '${_activeMatchCursor + 1}/${_searchMatchedPages.length}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: textSecondary,
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: _searchMatchedPages.isEmpty
                                  ? null
                                  : () => _stepSearchMatch(-1),
                              icon: const Icon(Icons.keyboard_arrow_up_rounded),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: _searchMatchedPages.isEmpty
                                  ? null
                                  : () => _stepSearchMatch(1),
                              icon:
                                  const Icon(Icons.keyboard_arrow_down_rounded),
                            ),
                          ],
                        ],
                      ),
                    ),

                  if (!_isFullscreen) Divider(height: 1, color: border),

                  // Reader Content Body
                  Expanded(
                    child:
                        activeSource.kind == DigitalSourceKind.gutenbergText
                            ? _buildFullTextReader(
                                source: activeSource,
                                fontSize: fontSize,
                                cardBg: cardBg,
                                textPrimary: textPrimary,
                                textSecondary: textSecondary,
                                border: border,
                              )
                            : _buildEmbeddedBookViewer(
                                source: activeSource,
                                cardBg: cardBg,
                                textPrimary: textPrimary,
                                textSecondary: textSecondary,
                                border: border,
                              ),
                  ),

                  // Bottom Navigation & Reading Progress Bar
                  if (!_isFullscreen)
                    _buildBottomProgressBar(
                      source: activeSource,
                      cardBg: cardBg,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                      border: border,
                    ),
                ],
              ),

            // Floating exit button in Fullscreen immersive mode
            if (_isFullscreen)
              Positioned(
                top: 12,
                right: 12,
                child: Material(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => setState(() => _isFullscreen = false),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.fullscreen_exit_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Exit Fullscreen',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState(Color textPrimary, Color textSecondary) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 18),
            Text(
              'Checking Digital Editions...',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Locating authorized public-domain text, PDF, Open Library, or Google Books preview for "${widget.args.title}".',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullTextReader({
    required DigitalSourceOption source,
    required double fontSize,
    required Color cardBg,
    required Color textPrimary,
    required Color textSecondary,
    required Color border,
  }) {
    final pages = source.pages;
    return GestureDetector(
      onTap: () => setState(() => _isFullscreen = !_isFullscreen),
      child: PageView.builder(
        controller: _pageController,
        itemCount: pages.length,
        onPageChanged: (idx) {
          setState(() => _currentPage = idx);
          _recordProgress(source, idx);
        },
        itemBuilder: (context, index) {
          final pageText = pages[index];
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              _isFullscreen ? 28 : 18,
              20,
              28,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: border),
              ),
              child: _HighlightedBookText(
                text: pageText,
                highlight: _searchQuery,
                fontSize: fontSize,
                textColor: textPrimary,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmbeddedBookViewer({
    required DigitalSourceOption source,
    required Color cardBg,
    required Color textPrimary,
    required Color textSecondary,
    required Color border,
  }) {
    if (!_supportsWebView) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.menu_book_rounded,
                  size: 40,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  '${source.providerName} (${source.accessBadgeLabel})',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Embedded WebView pages render directly inside the mobile app on Android and iOS devices.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: textSecondary),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_webViewController == null) {
      _loadSourceIntoWebView(source);
    }

    return Stack(
      children: [
        if (_webViewController != null)
          WebViewWidget(controller: _webViewController!),
        if (_webProgress < 100)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(
              value: _webProgress > 0 ? _webProgress / 100 : null,
              minHeight: 3,
            ),
          ),
        if (_webError != null)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      size: 36,
                      color: AppColors.error,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _webError!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: textPrimary, fontSize: 13.5),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () => _loadSourceIntoWebView(source),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Retry Loading Pages'),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBottomProgressBar({
    required DigitalSourceOption source,
    required Color cardBg,
    required Color textPrimary,
    required Color textSecondary,
    required Color border,
  }) {
    final isNativeText = source.kind == DigitalSourceKind.gutenbergText;
    final total = isNativeText ? source.pages.length : _embeddedTotalSteps;
    final current = isNativeText
        ? _currentPage.clamp(0, total - 1)
        : _embeddedEstimatedPage.clamp(0, total - 1);
    final percent = total <= 1
        ? 100
        : (((current + 1) / total) * 100).round().clamp(1, 100);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        border: Border(top: BorderSide(color: border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous page',
            onPressed: isNativeText
                ? (current > 0 ? () => _jumpToNativePage(current - 1) : null)
                : _embeddedPrevPage,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isNativeText
                      ? 'Page ${current + 1} of $total · $percent%'
                      : '${source.providerName} · $percent% read',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                if (isNativeText && total > 1)
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 12,
                      ),
                    ),
                    child: Slider(
                      value: current.toDouble(),
                      min: 0,
                      max: (total - 1).toDouble(),
                      onChanged: (v) => _jumpToNativePage(v.round()),
                    ),
                  )
                else ...[
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: (current + 1) / total,
                      minHeight: 4,
                      backgroundColor: border,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Next page',
            onPressed: isNativeText
                ? (current < total - 1
                    ? () => _jumpToNativePage(current + 1)
                    : null)
                : _embeddedNextPage,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
          IconButton(
            tooltip: 'AI Study Companion',
            onPressed: _openAiStudyCompanionSheet,
            icon: const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.aiAccent,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCopyrightUnavailableState({
    required Color cardBg,
    required Color textPrimary,
    required Color textSecondary,
    required Color border,
  }) {
    final description =
        _resolution?.publisherDescription ?? widget.args.description;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BookCoverWidget(
                    title: widget.args.title,
                    author: widget.args.authors,
                    coverUrl: _resolution?.coverUrl ?? widget.args.coverUrl,
                    isbn: widget.args.isbn,
                    googleBookId: widget.args.googleBookId,
                    width: 76,
                    height: 112,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const StatusBadge(
                          label: 'Digital Edition Restricted',
                          tone: BadgeTone.warning,
                          icon: Icons.lock_outline_rounded,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.args.title,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'by ${widget.args.authors}',
                          style: TextStyle(fontSize: 13.5, color: textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.warningSoft.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  _resolution?.unavailableReason ??
                      'Full digital pages are not available for this copyrighted edition.',
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                      label: const Text('Borrow Physical Copy'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: _loadDigitalSources,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Recheck'),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (description != null && description.trim().isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StatusBadge(
                  label: 'Catalog Overview (Not Full Book Text)',
                  tone: BadgeTone.neutral,
                ),
                const SizedBox(height: 12),
                Text(
                  description.trim(),
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.6,
                    color: textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.aiAccent,
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'AI Study Companion (Separate from Book Text)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Ask questions about key concepts or generate study notes based on accessible catalog metadata.',
                style: TextStyle(fontSize: 13, color: textSecondary),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _openAiStudyCompanionSheet,
                  icon: const Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 18,
                    color: AppColors.aiAccent,
                  ),
                  label: const Text('Open AI Study Companion'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HighlightedBookText extends StatelessWidget {
  const _HighlightedBookText({
    required this.text,
    required this.highlight,
    required this.fontSize,
    required this.textColor,
  });

  final String text;
  final String highlight;
  final double fontSize;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: fontSize,
      height: 1.72,
      color: textColor,
    );
    final query = highlight.trim();
    if (query.isEmpty) {
      return SelectableText(text, style: style);
    }

    final lowerText = text.toLowerCase();
    final lowerQuery = query.toLowerCase();
    final spans = <TextSpan>[];
    var start = 0;
    while (true) {
      final idx = lowerText.indexOf(lowerQuery, start);
      if (idx < 0) {
        spans.add(TextSpan(text: text.substring(start)));
        break;
      }
      if (idx > start) {
        spans.add(TextSpan(text: text.substring(start, idx)));
      }
      spans.add(
        TextSpan(
          text: text.substring(idx, idx + query.length),
          style: const TextStyle(
            backgroundColor: Color(0xFFFDE047),
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      start = idx + query.length;
    }

    return SelectableText.rich(TextSpan(style: style, children: spans));
  }
}

class _AppearanceThemeTile extends StatelessWidget {
  const _AppearanceThemeTile({
    required this.label,
    required this.bg,
    required this.fg,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color bg;
  final Color fg;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.primaryLight : Colors.grey.shade400,
              width: selected ? 2.2 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

class _AiBookStudyCompanionSheet extends ConsumerStatefulWidget {
  const _AiBookStudyCompanionSheet({
    required this.title,
    required this.authors,
    this.accessibleExcerpt,
  });

  final String title;
  final String authors;
  final String? accessibleExcerpt;

  @override
  ConsumerState<_AiBookStudyCompanionSheet> createState() =>
      _AiBookStudyCompanionSheetState();
}

class _AiBookStudyCompanionSheetState
    extends ConsumerState<_AiBookStudyCompanionSheet> {
  final TextEditingController _questionController = TextEditingController();
  bool _loading = false;
  String? _answer;
  String? _error;

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _ask(String prompt) async {
    if (prompt.trim().isEmpty || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final contextSnippet = (widget.accessibleExcerpt ?? '').trim();
      final clipped = contextSnippet.length > 900
          ? contextSnippet.substring(0, 900)
          : contextSnippet;
      final fullPrompt =
          'Book: "${widget.argsTitle}" by ${widget.authors}.\n'
          '${clipped.isNotEmpty ? "Accessible excerpt/overview:\n$clipped\n\n" : ""}'
          'Reader request: $prompt\n'
          'Note: Respond clearly as an AI study assistant without claiming to reproduce copyrighted book text.';
      final reply = await ref
          .read(aiAssistantRepositoryProvider)
          .sendChatMessage(message: fullPrompt, history: const []);
      if (!mounted) return;
      setState(() {
        _answer = reply.trim();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'AI study assistant is unavailable right now.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 4,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.auto_awesome_rounded, color: AppColors.aiAccent),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'AI Study Companion',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
                StatusBadge(label: 'AI Generated', tone: BadgeTone.ai),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Ask questions, explain difficult concepts, or generate study notes for "${widget.title}".',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('Explain core concepts'),
                  onPressed: () =>
                      _ask('Explain the core concepts and main ideas.'),
                ),
                ActionChip(
                  label: const Text('Generate study notes'),
                  onPressed: () => _ask(
                    'Create concise bullet-point study notes from the accessible content.',
                  ),
                ),
                ActionChip(
                  label: const Text('Who should read this?'),
                  onPressed: () => _ask(
                    'Explain prerequisites, difficulty, and who benefits most.',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _questionController,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _ask,
                    decoration: const InputDecoration(
                      hintText: 'Ask a question about this book...',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _loading
                      ? null
                      : () => _ask(_questionController.text),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.aiAccent,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.send_rounded, size: 18),
                ),
              ],
            ),
            if (_loading) ...[
              const SizedBox(height: 16),
              const Center(child: CircularProgressIndicator()),
            ] else if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: AppColors.error)),
            ] else if (_answer != null) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.aiAccentSoft.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SelectableText(
                  _answer!,
                  style: const TextStyle(fontSize: 13.5, height: 1.5),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

extension on _AiBookStudyCompanionSheet {
  String get argsTitle => title;
}
