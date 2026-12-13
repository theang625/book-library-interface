class GoogleBookVolume {
  const GoogleBookVolume({
    required this.googleBookId,
    required this.title,
    required this.authors,
    this.description,
    this.isbn,
    this.categories = const [],
    this.pageCount,
    this.thumbnail,
    this.publishedDate,
  });

  final String googleBookId;
  final String title;
  final String authors;
  final String? description;
  final String? isbn;
  final List<String> categories;
  final int? pageCount;
  final String? thumbnail;
  final String? publishedDate;

  factory GoogleBookVolume.fromJson(Map<String, dynamic> json) {
    final rawCategories = json['categories'];
    final rawAuthors = json['authors'];
    final authorsText = rawAuthors is List
        ? rawAuthors.map((e) => e.toString()).join(', ')
        : (rawAuthors ?? 'Unknown author').toString();

    return GoogleBookVolume(
      googleBookId:
          (json['google_book_id'] ?? json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Untitled').toString(),
      authors: authorsText.isEmpty ? 'Unknown author' : authorsText,
      description: json['description']?.toString(),
      isbn: json['isbn']?.toString(),
      categories: rawCategories is List
          ? rawCategories.map((e) => e.toString()).toList()
          : const [],
      pageCount: json['page_count'] is num
          ? (json['page_count'] as num).toInt()
          : null,
      thumbnail: json['thumbnail']?.toString(),
      publishedDate: json['published_date']?.toString(),
    );
  }
}

class GoogleBooksSearchResult {
  const GoogleBooksSearchResult({
    required this.totalItems,
    required this.items,
  });

  final int totalItems;
  final List<GoogleBookVolume> items;

  factory GoogleBooksSearchResult.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map<String, dynamic>>()
            .map(GoogleBookVolume.fromJson)
            .toList()
        : <GoogleBookVolume>[];
    return GoogleBooksSearchResult(
      totalItems: (json['total_items'] as num?)?.toInt() ?? items.length,
      items: items,
    );
  }
}
