import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../ai_assistant/data/ai_assistant_repository.dart';
import '../../data/catalog_repository.dart';
import '../../domain/models/book.dart';
import '../../domain/models/google_book_volume.dart';
import '../providers/catalog_providers.dart';

enum ReaderPaperTheme { paper, sepia, night }

enum InAppReaderMode { smartReader, embeddedPages }

enum EmbeddedBookSource { googleBooks, openLibrary }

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
  });

  final int? bookId;
  final String title;
  final String authors;
  final String? isbn;
  final String? googleBookId;
  final String? description;
  final String? categoryName;
  final String? coverUrl;

  factory BookReaderArgs.fromBook(Book book) {
    return BookReaderArgs(
      bookId: book.id,
      title: book.title,
      authors: book.authors,
      isbn: book.isbn,
      googleBookId: book.googleBookId,
      description: book.description,
      categoryName: book.category?.name,
    );
  }
}

class _ReaderPageData {
  const _ReaderPageData({
    required this.chapterLabel,
    required this.heading,
    required this.body,
    this.isCoverPage = false,
    this.themes = const [],
    this.audience,
    this.level,
  });

  final String chapterLabel;
  final String heading;
  final String body;
  final bool isCoverPage;
  final List<String> themes;
  final String? audience;
  final String? level;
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
  final PageController _pageController = PageController();

  double _fontSize = 17;
  ReaderPaperTheme _paperTheme = ReaderPaperTheme.sepia;
  InAppReaderMode _mode = InAppReaderMode.smartReader;
  EmbeddedBookSource _embeddedSource = EmbeddedBookSource.googleBooks;

  int _currentPage = 0;
  GoogleBookVolume? _matchedVolume;
  bool _loadingVolume = false;

  String? _aiChaptersContent;
  bool _loadingAiChapters = false;
  String? _aiChaptersError;

  WebViewController? _webViewController;
  int _webLoadProgress = 0;
  String? _webError;

  bool get _supportsEmbeddedWebView => WebViewPlatform.instance != null;

  @override
  void initState() {
    super.initState();
    _enrichBookAndSummary();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _enrichBookAndSummary() async {
    setState(() => _loadingVolume = true);

    final bookId = widget.args.bookId;
    if (bookId != null && bookId > 0) {
      Future.microtask(() {
        if (!mounted) return;
        final current = ref.read(bookAiSummaryProvider(bookId));
        if (current.value == null && !current.isLoading) {
          ref.read(bookAiSummaryProvider(bookId).notifier).generate();
        }
      });
    }

    try {
      final repo = ref.read(catalogRepositoryProvider);
      final rawId = widget.args.googleBookId?.trim() ?? '';
      if (rawId.isNotEmpty && !rawId.contains('-')) {
        final vol = await repo.getGoogleBookVolume(rawId);
        if (mounted) {
          setState(() {
            _matchedVolume = vol;
            _loadingVolume = false;
          });
          if (_mode == InAppReaderMode.embeddedPages) {
            _loadEmbeddedSource();
          }
        }
        return;
      }

      final cleanIsbn = _normalizedIsbn;
      final query = cleanIsbn != null
          ? 'isbn:$cleanIsbn'
          : '${widget.args.title} ${widget.args.authors}'.trim();
      if (query.isEmpty) {
        if (mounted) setState(() => _loadingVolume = false);
        return;
      }

      final res = await repo.searchGoogleBooks(query: query, maxResults: 1);
      if (!mounted) return;
      setState(() {
        _matchedVolume = res.items.isNotEmpty ? res.items.first : null;
        _loadingVolume = false;
      });
      if (_mode == InAppReaderMode.embeddedPages) {
        _loadEmbeddedSource();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingVolume = false);
      }
    }
  }

  Future<void> _generateDeepReadingChapters() async {
    if (_loadingAiChapters) return;
    setState(() {
      _loadingAiChapters = true;
      _aiChaptersError = null;
    });

    try {
      final aiRepo = ref.read(aiAssistantRepositoryProvider);
      final prompt =
          'Write a detailed, well-structured multi-chapter reading guide for '
          '"${widget.args.title}" by ${widget.args.authors}. '
          'Break it into 4 clear sections separated by blank lines, covering '
          'core concepts, chapter-by-chapter insights, practical examples, and '
          'key takeaways so a student can read and study it directly in the app. '
          'Use plain readable paragraphs without markdown tables.';
      final reply = await aiRepo.sendChatMessage(
        message: prompt,
        history: const [],
      );
      if (!mounted) return;
      setState(() {
        _aiChaptersContent = reply.trim();
        _loadingAiChapters = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _aiChaptersError = 'Could not load extra AI chapters right now.';
        _loadingAiChapters = false;
      });
    }
  }

  String? get _normalizedIsbn {
    final raw = (widget.args.isbn ?? _matchedVolume?.isbn ?? '')
        .replaceAll(RegExp(r'[^0-9Xx]'), '');
    return raw.isEmpty ? null : raw;
  }

  String? get _resolvedGoogleVolumeId {
    final matchedId = _matchedVolume?.googleBookId.trim() ?? '';
    if (matchedId.isNotEmpty && !matchedId.contains('-')) {
      return matchedId;
    }
    final argId = widget.args.googleBookId?.trim() ?? '';
    if (argId.isNotEmpty && !argId.contains('-')) {
      return argId;
    }
    return null;
  }

  void _ensureWebViewInitialized() {
    if (!_supportsEmbeddedWebView || _webViewController != null) return;

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (mounted) {
              setState(() => _webLoadProgress = progress);
            }
          },
          onPageStarted: (_) {
            if (mounted) {
              setState(() {
                _webError = null;
                _webLoadProgress = 10;
              });
            }
          },
          onPageFinished: (_) {
            if (mounted) {
              setState(() => _webLoadProgress = 100);
            }
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && mounted) {
              setState(() {
                _webError =
                    'Could not load embedded book pages (${error.description}).';
              });
            }
          },
        ),
      );
    _webViewController = controller;
    _loadEmbeddedSource();
  }

  void _loadEmbeddedSource() {
    final controller = _webViewController;
    if (controller == null) return;

    setState(() {
      _webError = null;
      _webLoadProgress = 10;
    });

    if (_embeddedSource == EmbeddedBookSource.googleBooks) {
      final volumeId = _resolvedGoogleVolumeId;
      final isbn = _normalizedIsbn;
      if (volumeId != null || isbn != null) {
        final identifier = volumeId ?? 'ISBN:$isbn';
        final html = _buildGoogleEmbeddedViewerHtml(identifier);
        controller.loadHtmlString(html, baseUrl: 'https://books.google.com');
      } else {
        final query = '${widget.args.title} ${widget.args.authors}'.trim();
        controller.loadRequest(
          Uri.https('books.google.com', '/books', {'q': query}),
        );
      }
    } else {
      final isbn = _normalizedIsbn;
      final uri = isbn != null
          ? Uri.parse('https://openlibrary.org/isbn/$isbn')
          : Uri.https('openlibrary.org', '/search', {
              'q': '${widget.args.title} ${widget.args.authors}'.trim(),
            });
      controller.loadRequest(uri);
    }
  }

  String _buildGoogleEmbeddedViewerHtml(String identifier) {
    final safeId = jsonEncode(identifier);
    final safeTitle = const HtmlEscape().convert(widget.args.title);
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
      background: #f8f1e3;
      font-family: -apple-system, BlinkMacSystemFont, sans-serif;
      overflow: hidden;
    }
    #viewerCanvas {
      width: 100%;
      height: 100vh;
    }
    #notFound {
      display: none;
      height: 100vh;
      padding: 28px;
      box-sizing: border-box;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      text-align: center;
      color: #2c2217;
    }
    #notFound h3 { margin: 0 0 8px; font-size: 18px; }
    #notFound p { margin: 0; font-size: 14px; color: #6b5842; line-height: 1.5; }
  </style>
  <script type="text/javascript" src="https://www.google.com/books/jsapi.js"></script>
  <script type="text/javascript">
    google.books.load();
    function alertNotFound() {
      document.getElementById('viewerCanvas').style.display = 'none';
      document.getElementById('notFound').style.display = 'flex';
    }
    function initialize() {
      var viewer = new google.books.DefaultViewer(document.getElementById('viewerCanvas'));
      viewer.load($safeId, alertNotFound);
    }
    google.books.setOnLoadCallback(initialize);
  </script>
</head>
<body>
  <div id="viewerCanvas"></div>
  <div id="notFound">
    <h3>No scanned preview pages on Google Books</h3>
    <p>"$safeTitle" does not have public preview pages on Google Books. Switch to "Open Library" above or use the "In-App Reader" tab to read inside the app.</p>
  </div>
</body>
</html>
''';
  }

  List<String> _paginateText(String text, {int targetChars = 650}) {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return const [];

    final paragraphs = cleaned
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();

    final pages = <String>[];
    final buffer = StringBuffer();

    void flush() {
      final chunk = buffer.toString().trim();
      if (chunk.isNotEmpty) pages.add(chunk);
      buffer.clear();
    }

    for (final para in paragraphs) {
      if (para.length > targetChars) {
        final sentences = para.split(RegExp(r'(?<=[.!?])\s+'));
        for (final sentence in sentences) {
          if (buffer.length + sentence.length + 1 > targetChars &&
              buffer.isNotEmpty) {
            flush();
          }
          if (buffer.isNotEmpty) buffer.write(' ');
          buffer.write(sentence);
        }
        flush();
      } else {
        if (buffer.length + para.length + 2 > targetChars &&
            buffer.isNotEmpty) {
          flush();
        }
        if (buffer.isNotEmpty) buffer.write('\n\n');
        buffer.write(para);
      }
    }
    flush();
    return pages;
  }

  List<_ReaderPageData> _buildPages(BookAiSummary? summary) {
    final localDesc = widget.args.description?.trim() ?? '';
    final googleDesc = _matchedVolume?.description?.trim() ?? '';
    final bestOverview =
        googleDesc.length > localDesc.length ? googleDesc : localDesc;

    final pages = <_ReaderPageData>[];

    final overviewChunks = _paginateText(bestOverview, targetChars: 620);
    if (overviewChunks.isEmpty) {
      pages.add(
        _ReaderPageData(
          chapterLabel: 'CHAPTER 1 · INTRODUCTION',
          heading: widget.args.title,
          body:
              'Welcome to the in-app reader for "${widget.args.title}" by ${widget.args.authors}.\n\n'
              'Swipe left or tap Next below to read the AI Synopsis, Key Takeaways, and Deep-Dive Study Chapters directly inside LibraryHub—or switch to "Book Pages" above to view embedded scanned pages inside the app.',
          isCoverPage: true,
        ),
      );
    } else {
      for (var i = 0; i < overviewChunks.length; i++) {
        pages.add(
          _ReaderPageData(
            chapterLabel: i == 0
                ? 'CHAPTER 1 · OVERVIEW'
                : 'CHAPTER 1 · OVERVIEW (CONT.)',
            heading: i == 0 ? widget.args.title : 'Book Overview',
            body: overviewChunks[i],
            isCoverPage: i == 0,
          ),
        );
      }
    }

    if (summary != null && summary.synopsis.trim().isNotEmpty) {
      final synopsisChunks = _paginateText(summary.synopsis, targetChars: 650);
      for (var i = 0; i < synopsisChunks.length; i++) {
        final isLast = i == synopsisChunks.length - 1;
        pages.add(
          _ReaderPageData(
            chapterLabel: 'CHAPTER 2 · SYNOPSIS & INSIGHTS',
            heading: i == 0 ? 'Core Synopsis' : 'Synopsis (Continued)',
            body: synopsisChunks[i],
            themes: isLast ? summary.keyThemes : const [],
            audience: isLast ? summary.targetAudience : null,
            level: isLast ? summary.difficultyLevel : null,
          ),
        );
      }
    }

    if (_aiChaptersContent != null && _aiChaptersContent!.isNotEmpty) {
      final deepChunks = _paginateText(_aiChaptersContent!, targetChars: 680);
      for (var i = 0; i < deepChunks.length; i++) {
        pages.add(
          _ReaderPageData(
            chapterLabel: 'CHAPTER ${i + 3} · READING GUIDE',
            heading: 'Section ${i + 1}',
            body: deepChunks[i],
          ),
        );
      }
    }

    return pages;
  }

  (Color bg, Color cardBg, Color textPrimary, Color textSecondary, Color border)
      get _palette {
    switch (_paperTheme) {
      case ReaderPaperTheme.paper:
        return (
          const Color(0xFFF8FAFC),
          Colors.white,
          const Color(0xFF0F172A),
          const Color(0xFF475569),
          const Color(0xFFE2E8F0),
        );
      case ReaderPaperTheme.sepia:
        return (
          const Color(0xFFF6EFE0),
          const Color(0xFFFFFBF2),
          const Color(0xFF2C2217),
          const Color(0xFF6B5842),
          const Color(0xFFE6D8BF),
        );
      case ReaderPaperTheme.night:
        return (
          const Color(0xFF0F1420),
          const Color(0xFF171E2E),
          const Color(0xFFF1F5F9),
          const Color(0xFF94A3B8),
          const Color(0xFF28324A),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, cardBg, textPrimary, textSecondary, border) = _palette;
    final bookId = widget.args.bookId;
    final summaryAsync = (bookId != null && bookId > 0)
        ? ref.watch(bookAiSummaryProvider(bookId))
        : null;
    final pages = _buildPages(summaryAsync?.value);
    final safePageIndex =
        pages.isEmpty ? 0 : _currentPage.clamp(0, pages.length - 1);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: cardBg,
        foregroundColor: textPrimary,
        elevation: 0,
        title: Text(
          widget.args.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (_mode == InAppReaderMode.smartReader) ...[
            IconButton(
              tooltip: 'Decrease text size',
              onPressed: _fontSize > 13
                  ? () => setState(() => _fontSize -= 2)
                  : null,
              icon: const Icon(Icons.text_decrease_rounded, size: 20),
            ),
            IconButton(
              tooltip: 'Increase text size',
              onPressed: _fontSize < 25
                  ? () => setState(() => _fontSize += 2)
                  : null,
              icon: const Icon(Icons.text_increase_rounded, size: 20),
            ),
          ] else if (_supportsEmbeddedWebView) ...[
            IconButton(
              tooltip: 'Reload embedded book pages',
              onPressed: _loadEmbeddedSource,
              icon: const Icon(Icons.refresh_rounded, size: 20),
            ),
          ],
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Top In-App Mode Switcher (In-App Reader vs Embedded Book Pages)
          Container(
            color: cardBg,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    children: [
                      _ModeTab(
                        label: 'In-App Reader',
                        icon: Icons.auto_stories_rounded,
                        selected: _mode == InAppReaderMode.smartReader,
                        textColor: textPrimary,
                        onTap: () => setState(
                          () => _mode = InAppReaderMode.smartReader,
                        ),
                      ),
                      _ModeTab(
                        label: 'Book Pages',
                        icon: Icons.menu_book_rounded,
                        selected: _mode == InAppReaderMode.embeddedPages,
                        textColor: textPrimary,
                        onTap: () {
                          setState(() => _mode = InAppReaderMode.embeddedPages);
                          _ensureWebViewInitialized();
                        },
                      ),
                    ],
                  ),
                ),
                if (_mode == InAppReaderMode.smartReader) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _ThemeChip(
                        label: 'Paper',
                        icon: Icons.wb_sunny_outlined,
                        selected: _paperTheme == ReaderPaperTheme.paper,
                        textColor: textPrimary,
                        onTap: () => setState(
                          () => _paperTheme = ReaderPaperTheme.paper,
                        ),
                      ),
                      _ThemeChip(
                        label: 'Sepia',
                        icon: Icons.auto_stories_outlined,
                        selected: _paperTheme == ReaderPaperTheme.sepia,
                        textColor: textPrimary,
                        onTap: () => setState(
                          () => _paperTheme = ReaderPaperTheme.sepia,
                        ),
                      ),
                      _ThemeChip(
                        label: 'Night',
                        icon: Icons.nights_stay_outlined,
                        selected: _paperTheme == ReaderPaperTheme.night,
                        textColor: textPrimary,
                        onTap: () => setState(
                          () => _paperTheme = ReaderPaperTheme.night,
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _ThemeChip(
                        label: 'Google Books Pages',
                        icon: Icons.chrome_reader_mode_outlined,
                        selected:
                            _embeddedSource == EmbeddedBookSource.googleBooks,
                        textColor: textPrimary,
                        onTap: () {
                          if (_embeddedSource ==
                              EmbeddedBookSource.googleBooks) {
                            return;
                          }
                          setState(() {
                            _embeddedSource = EmbeddedBookSource.googleBooks;
                          });
                          _loadEmbeddedSource();
                        },
                      ),
                      _ThemeChip(
                        label: 'Open Library Pages',
                        icon: Icons.local_library_outlined,
                        selected:
                            _embeddedSource == EmbeddedBookSource.openLibrary,
                        textColor: textPrimary,
                        onTap: () {
                          if (_embeddedSource ==
                              EmbeddedBookSource.openLibrary) {
                            return;
                          }
                          setState(() {
                            _embeddedSource = EmbeddedBookSource.openLibrary;
                          });
                          _loadEmbeddedSource();
                        },
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: border),

          // Main Reader Viewport (100% Inside the App)
          Expanded(
            child: _mode == InAppReaderMode.smartReader
                ? _buildSwipeableBookReader(
                    pages: pages,
                    safePageIndex: safePageIndex,
                    summaryAsync: summaryAsync,
                    cardBg: cardBg,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    border: border,
                  )
                : _buildEmbeddedPagesViewer(
                    cardBg: cardBg,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    border: border,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwipeableBookReader({
    required List<_ReaderPageData> pages,
    required int safePageIndex,
    required AsyncValue<BookAiSummary?>? summaryAsync,
    required Color cardBg,
    required Color textPrimary,
    required Color textSecondary,
    required Color border,
  }) {
    final coverUrl = widget.args.coverUrl ?? _matchedVolume?.thumbnail;

    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: pages.length,
            onPageChanged: (idx) => setState(() => _currentPage = idx),
            itemBuilder: (context, index) {
              final page = pages[index];
              final isLastPage = index == pages.length - 1;

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        page.chapterLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9,
                          color: textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (page.isCoverPage) ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 68,
                              height: 98,
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: border),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: coverUrl != null && coverUrl.isNotEmpty
                                  ? Image.network(
                                      coverUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.menu_book_rounded,
                                        color: AppColors.primary,
                                        size: 30,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.menu_book_rounded,
                                      color: AppColors.primary,
                                      size: 30,
                                    ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (widget.args.categoryName != null &&
                                      widget
                                          .args.categoryName!.isNotEmpty) ...[
                                    StatusBadge(
                                      label: widget.args.categoryName!,
                                      tone: BadgeTone.neutral,
                                    ),
                                    const SizedBox(height: 6),
                                  ],
                                  Text(
                                    page.heading,
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: textPrimary,
                                      height: 1.25,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'by ${widget.args.authors}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 4,
                                    children: [
                                      if (_matchedVolume?.pageCount != null)
                                        Text(
                                          '${_matchedVolume!.pageCount} pages',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: textSecondary,
                                          ),
                                        ),
                                      if (_normalizedIsbn != null)
                                        Text(
                                          'ISBN $_normalizedIsbn',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: textSecondary,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Divider(height: 1, color: border),
                        const SizedBox(height: 16),
                      ] else ...[
                        Text(
                          page.heading,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      Text(
                        page.body,
                        style: TextStyle(
                          fontSize: _fontSize,
                          height: 1.7,
                          color: textPrimary,
                        ),
                      ),
                      if (page.themes.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Text(
                          'Key Themes',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final theme in page.themes)
                              StatusBadge(label: theme, tone: BadgeTone.ai),
                          ],
                        ),
                      ],
                      if (page.level != null || page.audience != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          [
                            if (page.level != null && page.level!.isNotEmpty)
                              'Level: ${page.level}',
                            if (page.audience != null &&
                                page.audience!.isNotEmpty)
                              'Audience: ${page.audience}',
                          ].join(' · '),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontStyle: FontStyle.italic,
                            color: textSecondary,
                          ),
                        ),
                      ],
                      if (isLastPage) ...[
                        const SizedBox(height: 22),
                        Divider(height: 1, color: border),
                        const SizedBox(height: 16),
                        if (summaryAsync != null && summaryAsync.isLoading)
                          Row(
                            children: [
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.aiAccent,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Loading AI book synopsis pages...',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          )
                        else if (_aiChaptersContent == null) ...[
                          if (_aiChaptersError != null) ...[
                            Text(
                              _aiChaptersError!,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.error,
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _loadingAiChapters
                                  ? null
                                  : _generateDeepReadingChapters,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.aiAccent,
                                foregroundColor: Colors.white,
                                minimumSize: const Size.fromHeight(44),
                              ),
                              icon: _loadingAiChapters
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.auto_awesome_rounded,
                                      size: 18,
                                    ),
                              label: Text(
                                _loadingAiChapters
                                    ? 'Loading Reading Chapters...'
                                    : 'Load More Reading Chapters (AI)',
                              ),
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Bottom E-Book Page Turner Bar
        Container(
          color: cardBg,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: safePageIndex > 0
                      ? () => _pageController.previousPage(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOut,
                          )
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded, size: 20),
                  label: const Text('Prev'),
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Page ${safePageIndex + 1} of ${pages.length}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: pages.isEmpty
                              ? 1.0
                              : (safePageIndex + 1) / pages.length,
                          minHeight: 4,
                          backgroundColor: border,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: safePageIndex < pages.length - 1
                      ? () => _pageController.nextPage(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOut,
                          )
                      : null,
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.chevron_right_rounded, size: 20),
                  label: const Text('Next'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmbeddedPagesViewer({
    required Color cardBg,
    required Color textPrimary,
    required Color textSecondary,
    required Color border,
  }) {
    if (!_supportsEmbeddedWebView) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.devices_rounded,
                  size: 40,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  'Embedded Page Viewer runs on Android & iOS',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Use the "In-App Reader" tab on desktop to read chapters, synopses, and study notes directly inside the app.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: textSecondary),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () =>
                      setState(() => _mode = InAppReaderMode.smartReader),
                  icon: const Icon(Icons.auto_stories_rounded, size: 18),
                  label: const Text('Switch to In-App Reader'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    _ensureWebViewInitialized();

    return Stack(
      children: [
        if (_webViewController != null)
          WebViewWidget(controller: _webViewController!),
        if (_loadingVolume || _webLoadProgress < 100)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(
              value: _webLoadProgress > 0 && _webLoadProgress < 100
                  ? _webLoadProgress / 100
                  : null,
              minHeight: 3,
              color: AppColors.primary,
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
                      color: AppColors.error,
                      size: 34,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _webError!,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13.5, color: textPrimary),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OutlinedButton(
                          onPressed: _loadEmbeddedSource,
                          child: const Text('Retry'),
                        ),
                        const SizedBox(width: 10),
                        FilledButton(
                          onPressed: () => setState(
                            () => _mode = InAppReaderMode.smartReader,
                          ),
                          child: const Text('Use In-App Reader'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.textColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : textColor,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeChip extends StatelessWidget {
  const _ThemeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.textColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.14)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected ? AppColors.primary : textColor,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.primary : textColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
