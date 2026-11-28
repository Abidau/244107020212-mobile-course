/// Model data untuk demonstrasi Pagination, Lazy Loading, dan Optimasi Gambar
class PerformanceItem {
  const PerformanceItem({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.category,
    this.updatedAt,
  });

  final int id;
  final String title;
  final String description;
  final String imageUrl;
  final String category;
  final DateTime? updatedAt;

  factory PerformanceItem.fromJson(Map<String, dynamic> json) {
    return PerformanceItem(
      id: json['id'] as int,
      title: json['title'] as String,
      description: json['description'] as String,
      imageUrl: json['imageUrl'] as String,
      category: json['category'] as String? ?? 'General',
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'imageUrl': imageUrl,
      'category': category,
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  PerformanceItem copyWith({
    int? id,
    String? title,
    String? description,
    String? imageUrl,
    String? category,
    DateTime? updatedAt,
  }) {
    return PerformanceItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      category: category ?? this.category,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
