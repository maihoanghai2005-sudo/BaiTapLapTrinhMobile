class NewsArticle {
  const NewsArticle({
    required this.id,
    required this.title,
    required this.summary,
    required this.category,
    required this.imageUrl,
    required this.articleUrl,
    required this.publishedAt,
  });

  final String id;
  final String title;
  final String summary;
  final String category;
  final String imageUrl;
  final String articleUrl;
  final DateTime publishedAt;

  factory NewsArticle.fromJson(Map<String, dynamic> json) {
    return NewsArticle(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      summary: (json['summary'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      imageUrl: (json['imageUrl'] ?? '').toString(),
      articleUrl: (json['articleUrl'] ?? '').toString(),
      publishedAt:
          DateTime.tryParse((json['publishedAt'] ?? '').toString()) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'summary': summary,
        'category': category,
        'imageUrl': imageUrl,
        'articleUrl': articleUrl,
        'publishedAt': publishedAt.toIso8601String(),
      };
}

class NewsPageResult {
  const NewsPageResult({
    required this.items,
    required this.page,
    required this.hasMore,
    this.isFromCache = false,
    this.cachedAt,
  });

  final List<NewsArticle> items;
  final int page;
  final bool hasMore;
  final bool isFromCache;
  final DateTime? cachedAt;
}
