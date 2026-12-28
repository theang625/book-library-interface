import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ReaderAccessLevel {
  fullPublicDomain,
  fullPdf,
  fullDigital,
  limitedPreview,
  unavailable,
}

enum DigitalSourceKind {
  gutenbergText,
  googleBooksEmbed,
  openLibraryEmbed,
  pdfEmbed,
}

class TocChapter {
  const TocChapter({
    required this.title,
    required this.pageIndex,
  });

  final String title;
  final int pageIndex;
}

class DigitalSourceOption {
  const DigitalSourceOption({
    required this.kind,
    required this.label,
    required this.providerName,
    required this.accessLevel,
    this.identifier,
    this.candidateIdentifiers = const [],
    this.embedUrl,
    this.pages = const [],
    this.toc = const [],
    this.notice,
  });

  final DigitalSourceKind kind;
  final String label;
  final String providerName;
  final ReaderAccessLevel accessLevel;
  final String? identifier;
  final List<String> candidateIdentifiers;
  final String? embedUrl;
  final List<String> pages;
  final List<TocChapter> toc;
  final String? notice;

  bool get isFullBook =>
      accessLevel == ReaderAccessLevel.fullPublicDomain ||
      accessLevel == ReaderAccessLevel.fullPdf ||
      accessLevel == ReaderAccessLevel.fullDigital;

  String get accessBadgeLabel => switch (accessLevel) {
        ReaderAccessLevel.fullPublicDomain => 'Full Book · Public Domain',
        ReaderAccessLevel.fullPdf => 'Full Book · PDF Edition',
        ReaderAccessLevel.fullDigital => 'Full Book · Digital Access',
        ReaderAccessLevel.limitedPreview => 'Limited Publisher Preview',
        ReaderAccessLevel.unavailable => 'Preview Restricted',
      };
}

class DigitalBookResolution {
  const DigitalBookResolution({
    required this.sources,
    this.coverUrl,
    this.publisherDescription,
    this.pageCount,
    this.publishedDate,
    this.unavailableReason,
  });

  final List<DigitalSourceOption> sources;
  final String? coverUrl;
  final String? publisherDescription;
  final int? pageCount;
  final String? publishedDate;
  final String? unavailableReason;

  bool get hasReadableSource => sources.isNotEmpty;
}

final digitalBookSourceServiceProvider =
    Provider<DigitalBookSourceService>((ref) {
  return DigitalBookSourceService();
});

/// Discovers legitimate, copyright-compliant in-app reading sources:
/// 1. Project Gutenberg public-domain full text
/// 2. Open Library & Internet Archive Embedded BookReader (`archive.org/embed/...`)
/// 3. Legitimate PDF editions
/// 4. Google Books Embedded Viewer (multi-identifier `[ISBN, volumeId]` fallback)
class DigitalBookSourceService {
  DigitalBookSourceService({Dio? externalDio})
      : _dio = externalDio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 7),
                receiveTimeout: const Duration(seconds: 10),
                headers: const {'Accept': 'application/json'},
              ),
            );

  final Dio _dio;

  Future<DigitalBookResolution> resolveSources({
    required String title,
    required String authors,
    String? isbn,
    String? googleBookId,
    String? pdfUrl,
    String? existingDescription,
    String? existingCoverUrl,
  }) async {
    final cleanIsbn = _cleanIsbn(isbn);
    final sources = <DigitalSourceOption>[];

    // 1. Explicit legitimate PDF URL if supplied on the book record
    if (pdfUrl != null && pdfUrl.trim().startsWith('http')) {
      sources.add(
        DigitalSourceOption(
          kind: DigitalSourceKind.pdfEmbed,
          label: 'PDF Edition',
          providerName: 'Library PDF',
          accessLevel: ReaderAccessLevel.fullPdf,
          embedUrl: pdfUrl.trim(),
        ),
      );
    }

    // Query Public-Domain Gutenberg, Open Library, Internet Archive, and Google Books in parallel
    final results = await Future.wait([
      _tryResolveGutenbergFullText(title: title, authors: authors),
      _tryResolveOpenLibraryAndArchive(
        title: title,
        authors: authors,
        cleanIsbn: cleanIsbn,
      ),
      _tryResolveGoogleBooks(
        title: title,
        authors: authors,
        cleanIsbn: cleanIsbn,
        googleBookId: googleBookId,
      ),
    ]);

    final gutenbergSource = results[0] as DigitalSourceOption?;
    final openLibResult = results[1] as _OpenLibCheckResult;
    final googleResult = results[2] as _GoogleCheckResult;

    // 1st priority: Authentic public-domain plain text (native paginated reader)
    if (gutenbergSource != null) {
      sources.add(gutenbergSource);
    }

    // 2nd priority: Open Library / Internet Archive full digital edition
    if (openLibResult.embedSource != null &&
        openLibResult.embedSource!.isFullBook) {
      sources.add(openLibResult.embedSource!);
    }

    // 3rd priority: Public-domain / open-access PDF scan if available
    if (openLibResult.pdfSource != null &&
        !sources.any((s) => s.kind == DigitalSourceKind.pdfEmbed)) {
      sources.add(openLibResult.pdfSource!);
    }

    // 4th priority: Confirmed Google Books full or partial preview
    if (googleResult.source != null && googleResult.confirmedEmbeddable) {
      sources.add(googleResult.source!);
    }

    // 5th priority: Open Library / Internet Archive BookReader preview
    // (Placed ahead of unconfirmed Google preview because Archive BookReader
    // reliably loads interactive preview pages across all regions without 429s)
    if (openLibResult.embedSource != null &&
        !openLibResult.embedSource!.isFullBook) {
      sources.add(openLibResult.embedSource!);
    }

    // 6th priority: Unconfirmed Google Books fallback (tries ISBN first, then volumeId;
    // BookReaderScreen auto-removes or falls back via JS bridge if unavailable in region)
    if (googleResult.source != null && !googleResult.confirmedEmbeddable) {
      sources.add(googleResult.source!);
    }

    final bestCover = existingCoverUrl ??
        openLibResult.coverUrl ??
        googleResult.thumbnail ??
        (cleanIsbn != null
            ? 'https://covers.openlibrary.org/b/isbn/$cleanIsbn-L.jpg?default=false'
            : null);

    final localDesc = existingDescription?.trim() ?? '';
    final googleDesc = googleResult.description?.trim() ?? '';
    final bestDesc =
        googleDesc.length > localDesc.length ? googleDesc : localDesc;

    String? reason;
    if (sources.isEmpty) {
      reason = googleResult.noPreviewConfirmed
          ? 'The publisher has not enabled digital full-text or embedded page previews for "$title" due to copyright restrictions.'
          : 'No public-domain digital edition or publisher-authorized embedded preview was found for "$title". You can borrow an available physical copy from the library desk.';
    }

    return DigitalBookResolution(
      sources: sources,
      coverUrl: bestCover,
      publisherDescription: bestDesc.isEmpty ? null : bestDesc,
      pageCount: openLibResult.pageCount ?? googleResult.pageCount,
      publishedDate: openLibResult.publishedDate ?? googleResult.publishedDate,
      unavailableReason: reason,
    );
  }

  String? _cleanIsbn(String? raw) {
    final cleaned = (raw ?? '').replaceAll(RegExp(r'[^0-9Xx]'), '').trim();
    return cleaned.length >= 10 ? cleaned : null;
  }

  String _mainTitle(String title) => title.split(':').first.trim();

  String _authorSurname(String authors) {
    final firstAuthor = authors.split(',').first.trim();
    if (firstAuthor.isEmpty ||
        firstAuthor.toLowerCase().contains('unknown')) {
      return '';
    }
    final parts = firstAuthor
        .replaceAll('.', '')
        .split(RegExp(r'\s+'))
        .where((p) => p.length >= 2)
        .toList();
    return parts.isEmpty ? '' : parts.last;
  }

  bool _titlesMatch(String requested, String candidate) {
    String norm(String s) => s
        .toLowerCase()
        .split(':')
        .first
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final a = norm(requested);
    final b = norm(candidate);
    if (a.isEmpty || b.isEmpty) return false;
    return a == b ||
        (a.length >= 5 && b.contains(a)) ||
        (b.length >= 5 && a.contains(b));
  }

  bool _authorMatchesIfKnown(String requestedAuthors, String? candidateCreator) {
    final surname = _authorSurname(requestedAuthors).toLowerCase();
    if (surname.isEmpty) return true;
    final creator = (candidateCreator ?? '').toLowerCase();
    if (creator.isEmpty) return false;
    return creator.contains(surname);
  }

  Future<DigitalSourceOption?> _tryResolveGutenbergFullText({
    required String title,
    required String authors,
  }) async {
    try {
      final primaryAuthor = authors.split(',').first.trim();
      final query = '${_mainTitle(title)} $primaryAuthor'.trim();
      if (query.isEmpty) return null;

      final res = await _dio.get<Map<String, dynamic>>(
        'https://gutendex.com/books',
        queryParameters: {'search': query},
      );
      final results = res.data?['results'];
      if (results is! List || results.isEmpty) return null;

      Map<String, dynamic>? matchedBook;
      for (final item in results.whereType<Map<String, dynamic>>()) {
        final itemTitle = (item['title'] ?? '').toString();
        final rawAuthors = item['authors'];
        final authorNames = rawAuthors is List
            ? rawAuthors
                .whereType<Map<String, dynamic>>()
                .map((a) => (a['name'] ?? '').toString())
                .join(' ')
            : '';
        if (_titlesMatch(title, itemTitle) &&
            _authorMatchesIfKnown(authors, authorNames)) {
          matchedBook = item;
          break;
        }
      }
      if (matchedBook == null) return null;

      final formats = matchedBook['formats'];
      if (formats is! Map) return null;

      String? textUrl;
      for (final entry in formats.entries) {
        final key = entry.key.toString().toLowerCase();
        final url = entry.value?.toString() ?? '';
        if (key.startsWith('text/plain') &&
            url.startsWith('http') &&
            !url.endsWith('.zip')) {
          textUrl = url.replaceFirst('http://', 'https://');
          break;
        }
      }
      if (textUrl == null) return null;

      final textRes = await _dio.get<String>(
        textUrl,
        options: Options(
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 12),
        ),
      );
      final rawText = textRes.data ?? '';
      if (rawText.trim().length < 600) return null;

      final cleaned = _stripGutenbergBoilerplate(rawText);
      final (pages, toc) = paginateBookTextWithToc(cleaned);
      if (pages.isEmpty) return null;

      return DigitalSourceOption(
        kind: DigitalSourceKind.gutenbergText,
        label: 'Full Text',
        providerName: 'Project Gutenberg',
        accessLevel: ReaderAccessLevel.fullPublicDomain,
        pages: pages,
        toc: toc,
        notice: 'Public-domain complete text edition via Project Gutenberg.',
      );
    } catch (_) {
      return null;
    }
  }

  String _stripGutenbergBoilerplate(String raw) {
    var content = raw.replaceAll('\r\n', '\n');
    final startMatch = RegExp(
      r'\*\*\*\s*START OF (THIS|THE) PROJECT GUTENBERG EBOOK[^\n]*\*\*\*',
      caseSensitive: false,
    ).firstMatch(content);
    if (startMatch != null) {
      content = content.substring(startMatch.end);
    }
    final endMatch = RegExp(
      r'\*\*\*\s*END OF (THIS|THE) PROJECT GUTENBERG EBOOK',
      caseSensitive: false,
    ).firstMatch(content);
    if (endMatch != null) {
      content = content.substring(0, endMatch.start);
    }
    return content.trim();
  }

  static (List<String>, List<TocChapter>) paginateBookTextWithToc(
    String fullText, {
    int targetCharsPerPage = 1250,
  }) {
    final paragraphs = fullText
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
        .where((p) => p.isNotEmpty)
        .toList();

    final pages = <String>[];
    final toc = <TocChapter>[];
    final buffer = StringBuffer();
    final chapterHeadingRegex = RegExp(
      r'^(CHAPTER|PART|BOOK|ACT|SECTION|PROLOGUE|EPILOGUE)\b[^\n]{0,70}$',
      caseSensitive: false,
    );

    void flush() {
      final text = buffer.toString().trim();
      if (text.isNotEmpty) {
        pages.add(text);
      }
      buffer.clear();
    }

    for (final para in paragraphs) {
      final firstLine = para.split('\n').first.trim();
      final isHeading =
          firstLine.length <= 75 && chapterHeadingRegex.hasMatch(firstLine);

      if (isHeading && buffer.isNotEmpty) {
        flush();
      }
      if (isHeading && toc.length < 60) {
        toc.add(TocChapter(title: firstLine, pageIndex: pages.length));
      }

      if (para.length > targetCharsPerPage) {
        final sentences = para.split(RegExp(r'(?<=[.!?])\s+'));
        for (final sentence in sentences) {
          if (buffer.length + sentence.length + 1 > targetCharsPerPage &&
              buffer.isNotEmpty) {
            flush();
          }
          if (buffer.isNotEmpty) buffer.write(' ');
          buffer.write(sentence);
        }
      } else {
        if (buffer.length + para.length + 2 > targetCharsPerPage &&
            buffer.isNotEmpty) {
          flush();
        }
        if (buffer.isNotEmpty) buffer.write('\n\n');
        buffer.write(para);
      }
    }
    flush();

    if (toc.isEmpty && pages.isNotEmpty) {
      final step = (pages.length / 6).ceil().clamp(1, 50);
      for (var i = 0; i < pages.length; i += step) {
        toc.add(TocChapter(title: 'Pages ${i + 1}', pageIndex: i));
      }
    }

    return (pages, toc);
  }

  Future<_OpenLibCheckResult> _tryResolveOpenLibraryAndArchive({
    required String title,
    required String authors,
    String? cleanIsbn,
  }) async {
    String? coverUrl;
    int? pageCount;
    String? publishedDate;
    String? openLibIaId;
    bool openLibIsPublic = false;

    // Step A: Query Open Library Search API (fast, no quota limit)
    try {
      Future<List<Map<String, dynamic>>> runOpenLibQuery(
        Map<String, dynamic> params,
      ) async {
        final res = await _dio.get<Map<String, dynamic>>(
          'https://openlibrary.org/search.json',
          queryParameters: {
            ...params,
            'limit': 5,
            'fields':
                'title,author_name,ia,ebook_access,public_scan_b,cover_i,number_of_pages_median,first_publish_year',
          },
        );
        final docs = res.data?['docs'];
        return docs is List
            ? docs.whereType<Map<String, dynamic>>().toList()
            : const [];
      }

      var docs = <Map<String, dynamic>>[];
      if (cleanIsbn != null) {
        docs = await runOpenLibQuery({'isbn': cleanIsbn});
      }
      // If ISBN edition had no `ia` scan, also check title + author editions
      final hasIaInIsbn = docs.any(
        (d) => d['ia'] is List && (d['ia'] as List).isNotEmpty,
      );
      if (!hasIaInIsbn && _mainTitle(title).isNotEmpty) {
        final surname = _authorSurname(authors);
        final byTitle = await runOpenLibQuery({
          'title': _mainTitle(title),
          if (surname.isNotEmpty) 'author': surname,
        });
        docs = [...docs, ...byTitle];
      }

      for (final doc in docs) {
        coverUrl ??= doc['cover_i'] != null
            ? 'https://covers.openlibrary.org/b/id/${doc['cover_i']}-L.jpg'
            : null;
        pageCount ??= (doc['number_of_pages_median'] as num?)?.toInt();
        publishedDate ??= doc['first_publish_year']?.toString();

        final iaList = doc['ia'];
        if (iaList is List && iaList.isNotEmpty) {
          final access = (doc['ebook_access'] ?? '').toString();
          final isPublic =
              access == 'public' || doc['public_scan_b'] == true;
          if (isPublic) {
            openLibIaId = iaList.first.toString();
            openLibIsPublic = true;
            break;
          }
          openLibIaId ??= iaList.first.toString();
        }
      }
    } catch (_) {}

    // Step B: Query Internet Archive Texts Search for direct open-access BookReader editions
    String? archiveFullId;
    String? archivePreviewId;
    try {
      final mainT = _mainTitle(title).replaceAll('"', '');
      final surname = _authorSurname(authors).replaceAll('"', '');
      if (mainT.isNotEmpty) {
        final q = surname.isNotEmpty
            ? 'mediatype:texts AND title:("$mainT") AND creator:($surname)'
            : 'mediatype:texts AND title:("$mainT")';
        final res = await _dio.get<Map<String, dynamic>>(
          'https://archive.org/advancedsearch.php',
          queryParameters: {
            'q': q,
            'fl[]': ['identifier', 'title', 'creator', 'lending___status'],
            'sort[]': 'downloads desc',
            'rows': 6,
            'output': 'json',
          },
        );
        final responseMap = res.data?['response'] as Map<String, dynamic>?;
        final docs = responseMap?['docs'];
        if (docs is List) {
          for (final doc in docs.whereType<Map<String, dynamic>>()) {
            final id = (doc['identifier'] ?? '').toString();
            final docTitle = (doc['title'] ?? '').toString();
            final rawCreator = doc['creator'];
            final creatorStr = rawCreator is List
                ? rawCreator.join(' ')
                : (rawCreator ?? '').toString();
            if (id.isEmpty ||
                id.startsWith('pubmed-') ||
                !_titlesMatch(title, docTitle) ||
                !_authorMatchesIfKnown(authors, creatorStr)) {
              continue;
            }
            final lending = doc['lending___status'];
            final hasLendingLock = lending is List && lending.isNotEmpty;
            if (!hasLendingLock) {
              archiveFullId = id;
              break;
            } else {
              archivePreviewId ??= id;
            }
          }
        }
      }
    } catch (_) {}

    // Prefer open-access full BookReader edition first, then Open Library / Archive preview
    final chosenFullId =
        openLibIsPublic ? openLibIaId : archiveFullId;
    if (chosenFullId != null && chosenFullId.isNotEmpty) {
      return _OpenLibCheckResult(
        embedSource: DigitalSourceOption(
          kind: DigitalSourceKind.openLibraryEmbed,
          label: 'BookReader (Full)',
          providerName: 'Open Library · Archive',
          accessLevel: ReaderAccessLevel.fullDigital,
          identifier: chosenFullId,
          embedUrl:
              'https://archive.org/embed/$chosenFullId?ui=embed&view=theater',
          notice: 'Complete digital book edition via Internet Archive BookReader.',
        ),
        pdfSource: openLibIsPublic
            ? DigitalSourceOption(
                kind: DigitalSourceKind.pdfEmbed,
                label: 'PDF Scan',
                providerName: 'Internet Archive PDF',
                accessLevel: ReaderAccessLevel.fullPdf,
                embedUrl:
                    'https://archive.org/download/$chosenFullId/$chosenFullId.pdf',
                notice: 'Public-access PDF scan.',
              )
            : null,
        coverUrl: coverUrl,
        pageCount: pageCount,
        publishedDate: publishedDate,
      );
    }

    final chosenPreviewId = archivePreviewId ?? openLibIaId;
    if (chosenPreviewId != null && chosenPreviewId.isNotEmpty) {
      return _OpenLibCheckResult(
        embedSource: DigitalSourceOption(
          kind: DigitalSourceKind.openLibraryEmbed,
          label: 'Open Library Reader',
          providerName: 'Open Library',
          accessLevel: ReaderAccessLevel.limitedPreview,
          identifier: chosenPreviewId,
          embedUrl:
              'https://archive.org/embed/$chosenPreviewId?ui=embed&view=theater',
          notice:
              'Controlled digital lending preview via Open Library BookReader.',
        ),
        coverUrl: coverUrl,
        pageCount: pageCount,
        publishedDate: publishedDate,
      );
    }

    return _OpenLibCheckResult(
      coverUrl: coverUrl,
      pageCount: pageCount,
      publishedDate: publishedDate,
    );
  }

  Future<_GoogleCheckResult> _tryResolveGoogleBooks({
    required String title,
    required String authors,
    String? cleanIsbn,
    String? googleBookId,
  }) async {
    final gid = googleBookId?.trim() ?? '';
    final validGid = gid.isNotEmpty &&
        !RegExp(r'^[a-z]+-[a-z]+').hasMatch(gid) &&
        RegExp(r'^[A-Za-z0-9_-]{10,16}$').hasMatch(gid);

    // Always try real ISBN first in DefaultViewer because seeded volume IDs may 404
    final fallbackIdentifiers = <String>[
      if (cleanIsbn != null) 'ISBN:$cleanIsbn',
      if (validGid) gid,
    ];

    try {
      final q = cleanIsbn != null
          ? 'isbn:$cleanIsbn'
          : 'intitle:${_mainTitle(title)} ${_authorSurname(authors)}'.trim();
      final searchRes = await _dio.get<Map<String, dynamic>>(
        'https://www.googleapis.com/books/v1/volumes',
        queryParameters: {'q': q, 'maxResults': 3},
      );
      final items = searchRes.data?['items'];
      Map<String, dynamic>? item;
      if (items is List && items.isNotEmpty) {
        for (final candidate in items.whereType<Map<String, dynamic>>()) {
          final access = candidate['accessInfo'] as Map<String, dynamic>?;
          final viewability = (access?['viewability'] ?? '').toString();
          final embeddable = access?['embeddable'] == true;
          if (embeddable && viewability != 'NO_PAGES') {
            item = candidate;
            break;
          }
        }
        item ??= items.first is Map<String, dynamic>
            ? items.first as Map<String, dynamic>
            : null;
      }

      if (item == null) {
        if (fallbackIdentifiers.isNotEmpty) {
          return _GoogleCheckResult(
            source: DigitalSourceOption(
              kind: DigitalSourceKind.googleBooksEmbed,
              label: 'Google Preview',
              providerName: 'Google Books',
              accessLevel: ReaderAccessLevel.limitedPreview,
              identifier: fallbackIdentifiers.first,
              candidateIdentifiers: fallbackIdentifiers,
              notice: 'Limited publisher preview via Google Books.',
            ),
          );
        }
        return const _GoogleCheckResult();
      }

      final volumeId = (item['id'] ?? '').toString();
      final volumeInfo = item['volumeInfo'] as Map<String, dynamic>? ?? const {};
      final accessInfo = item['accessInfo'] as Map<String, dynamic>? ?? const {};

      final viewability = (accessInfo['viewability'] ?? 'NO_PAGES').toString();
      final embeddable = accessInfo['embeddable'] == true;
      final publicDomain = accessInfo['publicDomain'] == true;

      final imageLinks = volumeInfo['imageLinks'] as Map<String, dynamic>?;
      final thumb = (imageLinks?['thumbnail'] ?? imageLinks?['smallThumbnail'])
          ?.toString()
          .replaceFirst('http://', 'https://');
      final desc = volumeInfo['description']?.toString();
      final pageCount = (volumeInfo['pageCount'] as num?)?.toInt();
      final pubDate = volumeInfo['publishedDate']?.toString();

      if (!embeddable || viewability == 'NO_PAGES' || volumeId.isEmpty) {
        return _GoogleCheckResult(
          thumbnail: thumb,
          description: desc,
          pageCount: pageCount,
          publishedDate: pubDate,
          noPreviewConfirmed: true,
        );
      }

      final isFull = viewability == 'ALL_PAGES' || publicDomain;
      final identifiers = <String>[
        volumeId,
        for (final id in fallbackIdentifiers)
          if (id != volumeId) id,
      ];

      return _GoogleCheckResult(
        thumbnail: thumb,
        description: desc,
        pageCount: pageCount,
        publishedDate: pubDate,
        confirmedEmbeddable: true,
        source: DigitalSourceOption(
          kind: DigitalSourceKind.googleBooksEmbed,
          label: isFull ? 'Google Books (Full)' : 'Google Preview',
          providerName: 'Google Books',
          accessLevel: isFull
              ? ReaderAccessLevel.fullDigital
              : ReaderAccessLevel.limitedPreview,
          identifier: volumeId,
          candidateIdentifiers: identifiers,
          notice: isFull
              ? 'Full book view provided by Google Books.'
              : 'Limited publisher preview via Google Books. Some pages are omitted by copyright.',
        ),
      );
    } catch (_) {
      // Rate-limited (429) or offline: pass ISBN + volumeId candidates so WebView
      // can still try ISBN directly, while Open Library BookReader takes priority.
      if (fallbackIdentifiers.isNotEmpty) {
        return _GoogleCheckResult(
          source: DigitalSourceOption(
            kind: DigitalSourceKind.googleBooksEmbed,
            label: 'Google Preview',
            providerName: 'Google Books',
            accessLevel: ReaderAccessLevel.limitedPreview,
            identifier: fallbackIdentifiers.first,
            candidateIdentifiers: fallbackIdentifiers,
            notice: 'Publisher preview via Google Books.',
          ),
        );
      }
      return const _GoogleCheckResult();
    }
  }
}

class _GoogleCheckResult {
  const _GoogleCheckResult({
    this.source,
    this.thumbnail,
    this.description,
    this.pageCount,
    this.publishedDate,
    this.confirmedEmbeddable = false,
    this.noPreviewConfirmed = false,
  });

  final DigitalSourceOption? source;
  final String? thumbnail;
  final String? description;
  final int? pageCount;
  final String? publishedDate;
  final bool confirmedEmbeddable;
  final bool noPreviewConfirmed;
}

class _OpenLibCheckResult {
  const _OpenLibCheckResult({
    this.embedSource,
    this.pdfSource,
    this.coverUrl,
    this.pageCount,
    this.publishedDate,
  });

  final DigitalSourceOption? embedSource;
  final DigitalSourceOption? pdfSource;
  final String? coverUrl;
  final int? pageCount;
  final String? publishedDate;
}
