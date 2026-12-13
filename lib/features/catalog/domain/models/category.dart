class Category {
  const Category({
    required this.id,
    required this.name,
    this.booksCount,
    this.createdAt,
  });

  final int id;
  final String name;
  final int? booksCount;
  final DateTime? createdAt;

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      booksCount: json['books_count'] is num
          ? (json['books_count'] as num).toInt()
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
      };
}
