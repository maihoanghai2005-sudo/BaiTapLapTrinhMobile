import '../../core/database/news_cache_database.dart';
import '../../core/network/api_client.dart';
import '../models/news_article.dart';

class NewsRepository {
  NewsRepository({
    required this._apiClient,
    required this._cacheDatabase,
  });

  final ApiClient _apiClient;
  final NewsCacheStore _cacheDatabase;

  static const int defaultPageSize = 8;

  /// Tải danh sách tin phân trang từ API.
  /// - Trang 1 tải thành công sẽ lưu xuống SQLite để dùng khi ngoại tuyến.
  /// - Khi mất mạng ở trang 1 sẽ tự động đọc lại dữ liệu cũ từ SQLite kèm thời điểm cập nhật.
  Future<NewsPageResult> fetchNewsPage({
    required int page,
    int limit = defaultPageSize,
  }) async {
    try {
      final response = await _apiClient.get(
        '/api/news',
        queryParameters: {
          'page': page.toString(),
          'limit': limit.toString(),
        },
      );

      final rawItems = (response['items'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList();

      final articles = rawItems.map(NewsArticle.fromJson).toList();
      final hasMore = response['hasMore'] as bool? ?? false;

      if (page == 1 && rawItems.isNotEmpty) {
        final fetchedAt =
            DateTime.tryParse((response['fetchedAt'] ?? '').toString()) ??
                DateTime.now();
        await _cacheDatabase.saveFirstPageNews(
          articles.map((a) => a.toJson()).toList(),
          fetchedAt,
        );
      }

      return NewsPageResult(
        items: articles,
        page: page,
        hasMore: hasMore,
        isFromCache: false,
      );
    } on UnauthorizedException {
      // Lỗi 401 phải đi thẳng về luồng đăng nhập, không fallback sang cache.
      rethrow;
    } on NetworkException {
      if (page == 1) {
        final cached = await _cacheDatabase.loadCachedNews();
        if (cached.hasData) {
          return NewsPageResult(
            items: cached.items.map(NewsArticle.fromJson).toList(),
            page: 1,
            hasMore: false,
            isFromCache: true,
            cachedAt: cached.updatedAt,
          );
        }
      }
      rethrow;
    }
  }

  Future<NewsArticle> publishDemoNews() async {
    final response = await _apiClient.post('/api/news/publish-demo');
    final raw = response['article'];
    if (raw is Map<String, dynamic>) {
      return NewsArticle.fromJson(raw);
    }
    throw const ApiException('Không thể tạo tin tức mẫu.');
  }
}
