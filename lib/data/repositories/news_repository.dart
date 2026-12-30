import '../../core/database/news_cache_database.dart';
import '../../core/network/api_client.dart';
import '../datasources/firestore_data_source.dart';
import '../models/news_article.dart';

class NewsRepository {
  NewsRepository({
    required this._apiClient,
    required this._cacheDatabase,
    this.firestoreDataSource,
  });

  final ApiClient _apiClient;
  final NewsCacheStore _cacheDatabase;
  final FirestoreDataSource? firestoreDataSource;

  static const int defaultPageSize = 8;

  /// Tải danh sách tin phân trang (từ Firebase Cloud Firestore hoặc REST API).
  /// - Trang 1 tải thành công sẽ lưu xuống SQLite để dùng khi ngoại tuyến.
  /// - Khi mất mạng ở trang 1 sẽ tự động đọc lại dữ liệu cũ từ SQLite kèm thời điểm cập nhật.
  Future<NewsPageResult> fetchNewsPage({
    required int page,
    int limit = defaultPageSize,
  }) async {
    try {
      NewsPageResult result;
      if (firestoreDataSource != null) {
        result = await firestoreDataSource!.fetchNewsPage(
          page: page,
          limit: limit,
        );
      } else {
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
        final fetchedAt =
            DateTime.tryParse((response['fetchedAt'] ?? '').toString()) ??
                DateTime.now();

        result = NewsPageResult(
          items: articles,
          page: page,
          hasMore: hasMore,
          isFromCache: false,
          cachedAt: fetchedAt,
        );
      }

      if (page == 1 && result.items.isNotEmpty) {
        await _cacheDatabase.saveFirstPageNews(
          result.items.map((a) => a.toJson()).toList(),
          result.cachedAt ?? DateTime.now(),
        );
      }

      return NewsPageResult(
        items: result.items,
        page: result.page,
        hasMore: result.hasMore,
        isFromCache: false,
      );
    } on UnauthorizedException {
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
    if (firestoreDataSource != null) {
      return firestoreDataSource!.publishDemoNews();
    }
    final response = await _apiClient.post('/api/news/publish-demo');
    final raw = response['article'];
    if (raw is Map<String, dynamic>) {
      return NewsArticle.fromJson(raw);
    }
    throw const ApiException('Không thể tạo tin tức mẫu.');
  }
}
