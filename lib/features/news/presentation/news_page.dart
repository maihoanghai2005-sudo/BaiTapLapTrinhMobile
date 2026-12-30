import 'package:material_ui/material_ui.dart';

import '../../../core/config/hutech_links.dart';
import '../../../core/network/api_client.dart';
import '../../../core/notifications/app_notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/models/news_article.dart';
import '../../../data/repositories/news_repository.dart';
import 'widgets/news_banner_carousel.dart';
import 'widgets/news_image.dart';

typedef ArticleUrlLauncher = Future<bool> Function(Uri uri);

class NewsPage extends StatefulWidget {
  const NewsPage({
    super.key,
    required this.newsRepository,
    this.studentName,
    this.notificationService,
    this.onOpenExams,
    this.onOpenQrAttendance,
    this.onOpenGrades,
    this.onOpenNotifications,
    this.urlLauncher,
    this.nowProvider,
  });

  final NewsRepository newsRepository;
  final String? studentName;
  final AppNotificationService? notificationService;
  final VoidCallback? onOpenExams;
  final VoidCallback? onOpenQrAttendance;
  final VoidCallback? onOpenGrades;
  final VoidCallback? onOpenNotifications;
  final ArticleUrlLauncher? urlLauncher;
  final DateTime Function()? nowProvider;

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  final ScrollController _scrollController = ScrollController();
  final List<NewsArticle> _articles = [];
  final Set<String> _loadedIds = {};

  int _currentPage = 0;
  bool _hasMore = true;
  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  bool _isFromCache = false;
  DateTime? _cachedAt;
  String? _errorMessage;
  String? _loadMoreError;
  String? _latestKnownArticleId;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadFirstPage();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_isInitialLoading || _isLoadingMore || !_hasMore || _isFromCache) return;

    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 220) {
      _loadNextPage();
    }
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      if (_articles.isEmpty) {
        _isInitialLoading = true;
      }
      _errorMessage = null;
      _loadMoreError = null;
    });

    try {
      final result = await widget.newsRepository.fetchNewsPage(page: 1);
      if (!mounted) return;
      final newest = result.items.isNotEmpty ? result.items.first : null;
      final hasBreakingNews = newest != null &&
          !result.isFromCache &&
          _latestKnownArticleId != null &&
          newest.id != _latestKnownArticleId;

      setState(() {
        _articles.clear();
        _loadedIds.clear();
        for (final article in result.items) {
          if (_loadedIds.add(article.id)) {
            _articles.add(article);
          }
        }
        if (newest != null && !result.isFromCache) {
          _latestKnownArticleId = newest.id;
        }
        _currentPage = result.page;
        _hasMore = result.hasMore;
        _isFromCache = result.isFromCache;
        _cachedAt = result.cachedAt;
        _isInitialLoading = false;
      });

      if (hasBreakingNews) {
        await widget.notificationService?.notify(
          type: AppNotificationType.news,
          title: 'Tin tức mới từ E-Hutech',
          body: newest.title,
          dedupeKey: 'news_${newest.id}',
        );
      }
    } on UnauthorizedException {
      // ApiClient / Firestore xử lý tập trung.
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isInitialLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Không thể tải tin tức. Vui lòng thử lại.';
        _isInitialLoading = false;
      });
    }
  }

  Future<void> _loadNextPage() async {
    if (_isLoadingMore || !_hasMore) return;

    final nextPage = _currentPage + 1;
    setState(() {
      _isLoadingMore = true;
      _loadMoreError = null;
    });

    try {
      final result = await widget.newsRepository.fetchNewsPage(page: nextPage);
      if (!mounted) return;
      setState(() {
        for (final article in result.items) {
          if (_loadedIds.add(article.id)) {
            _articles.add(article);
          }
        }
        _currentPage = result.page;
        _hasMore = result.hasMore;
        _isLoadingMore = false;
      });
    } on UnauthorizedException {
      // ApiClient xử lý tập trung.
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadMoreError = e.message;
        _isLoadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadMoreError = 'Không thể tải thêm tin. Chạm để thử lại.';
        _isLoadingMore = false;
      });
    }
  }

  Future<void> _openArticleInBrowser(NewsArticle article) async {
    final uri = Uri.tryParse(article.articleUrl);
    if (uri == null) return;

    final launched = widget.urlLauncher != null
        ? await widget.urlLauncher!(uri)
        : await HutechLinks.openUrl(article.articleUrl);

    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Không thể mở trình duyệt cho ${article.articleUrl}'),
        ),
      );
    }
  }

  String _shortFirstName() {
    final raw = widget.studentName?.trim() ?? '';
    if (raw.isEmpty) return 'bạn';
    return raw.split(RegExp(r'\s+')).last;
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitialLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_articles.isEmpty && _errorMessage != null) {
      return RefreshIndicator(
        onRefresh: _loadFirstPage,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 80),
            const Icon(Icons.wifi_off_rounded, size: 56, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            Center(
              child: FilledButton.icon(
                onPressed: _loadFirstPage,
                icon: const Icon(Icons.refresh),
                label: const Text('Thử lại'),
              ),
            ),
          ],
        ),
      );
    }

    final bannerArticles = _articles.take(3).toList();
    final now = widget.nowProvider?.call() ?? DateTime.now();

    return RefreshIndicator(
      onRefresh: _loadFirstPage,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Xin chào, ${_shortFirstName()}',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Theo dõi tin tức, lịch thi và tiến độ học tập hôm nay.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ),
          if (widget.onOpenExams != null ||
              widget.onOpenQrAttendance != null ||
              widget.onOpenGrades != null ||
              widget.onOpenNotifications != null)
            SliverToBoxAdapter(
              child: _StudentQuickActions(
                notificationService: widget.notificationService,
                onOpenExams: widget.onOpenExams,
                onOpenQrAttendance: widget.onOpenQrAttendance,
                onOpenGrades: widget.onOpenGrades,
                onOpenNotifications: widget.onOpenNotifications,
              ),
            ),
          SliverToBoxAdapter(
            child: NewsBannerCarousel(
              articles: bannerArticles,
              onTapArticle: _openArticleInBrowser,
            ),
          ),
          if (_isFromCache)
            SliverToBoxAdapter(
              child: _OfflineBanner(cachedAt: _cachedAt, now: now),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
              child: Row(
                children: [
                  Text(
                    'Tin tức mới nhất',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                  ),
                  const Spacer(),
                  Text(
                    '${_articles.length} bài viết',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            sliver: SliverList.separated(
              itemCount: _articles.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final article = _articles[index];
                return _NewsCard(
                  article: article,
                  index: index,
                  onTap: () => _openArticleInBrowser(article),
                );
              },
            ),
          ),
          SliverToBoxAdapter(
            child: _buildFooter(),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    if (_isLoadingMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 10),
            Text(
              'Đang tải trang ${_currentPage + 1}...',
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    if (_loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        child: Center(
          child: TextButton.icon(
            onPressed: _loadNextPage,
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(_loadMoreError!),
          ),
        ),
      );
    }

    if (_isFromCache) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          'Đang ở chế độ ngoại tuyến · Kéo xuống để tải lại khi có mạng',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    if (!_hasMore && _articles.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          'Đã hiển thị tất cả ${_articles.length} tin tức',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return const SizedBox(height: 16);
  }
}

class _StudentQuickActions extends StatelessWidget {
  const _StudentQuickActions({
    required this.notificationService,
    required this.onOpenExams,
    required this.onOpenQrAttendance,
    required this.onOpenGrades,
    required this.onOpenNotifications,
  });

  final AppNotificationService? notificationService;
  final VoidCallback? onOpenExams;
  final VoidCallback? onOpenQrAttendance;
  final VoidCallback? onOpenGrades;
  final VoidCallback? onOpenNotifications;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF1B1E2E)
              : Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            if (!isDark)
              BoxShadow(
                color: const Color(0xFF6366F1).withValues(alpha: 0.06),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
          ],
        ),
        child: Row(
          children: [
            if (onOpenExams != null)
              Expanded(
                child: _QuickFeatureButton(
                  key: const Key('quick_exams_btn'),
                  icon: Icons.event_note_rounded,
                  label: 'Lịch thi',
                  bgStart: AppTheme.pastelPeachStart,
                  bgEnd: AppTheme.pastelPeachEnd,
                  iconColor: const Color(0xFFC2410C),
                  onTap: onOpenExams!,
                ),
              ),
            if (onOpenQrAttendance != null) ...[
              const SizedBox(width: 8),
              Expanded(
                child: _QuickFeatureButton(
                  key: const Key('quick_qr_btn'),
                  icon: Icons.qr_code_scanner_rounded,
                  label: 'Điểm danh',
                  bgStart: AppTheme.pastelMintStart,
                  bgEnd: AppTheme.pastelMintEnd,
                  iconColor: AppTheme.ongoingGreen,
                  onTap: onOpenQrAttendance!,
                ),
              ),
            ],
            if (onOpenGrades != null) ...[
              const SizedBox(width: 8),
              Expanded(
                child: _QuickFeatureButton(
                  key: const Key('quick_grades_btn'),
                  icon: Icons.insights_rounded,
                  label: 'Xem điểm',
                  bgStart: AppTheme.pastelBlueStart,
                  bgEnd: AppTheme.pastelBlueEnd,
                  iconColor: const Color(0xFF4338CA),
                  onTap: onOpenGrades!,
                ),
              ),
            ],
            if (onOpenNotifications != null) ...[
              const SizedBox(width: 8),
              Expanded(
                child: notificationService != null
                    ? ListenableBuilder(
                        listenable: notificationService!,
                        builder: (context, _) {
                          return _QuickFeatureButton(
                            key: const Key('quick_notifs_btn'),
                            icon: Icons.notifications_active_rounded,
                            label: 'Thông báo',
                            bgStart: AppTheme.pastelPinkStart,
                            bgEnd: AppTheme.pastelPinkEnd,
                            iconColor: const Color(0xFFBE185D),
                            badgeCount: notificationService!.unreadCount,
                            onTap: onOpenNotifications!,
                          );
                        },
                      )
                    : _QuickFeatureButton(
                        key: const Key('quick_notifs_btn'),
                        icon: Icons.notifications_active_rounded,
                        label: 'Thông báo',
                        bgStart: AppTheme.pastelPinkStart,
                        bgEnd: AppTheme.pastelPinkEnd,
                        iconColor: const Color(0xFFBE185D),
                        onTap: onOpenNotifications!,
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickFeatureButton extends StatelessWidget {
  const _QuickFeatureButton({
    super.key,
    required this.icon,
    required this.label,
    required this.bgStart,
    required this.bgEnd,
    required this.iconColor,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final Color bgStart;
  final Color bgEnd;
  final Color iconColor;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      iconColor.withValues(alpha: 0.24),
                      iconColor.withValues(alpha: 0.14),
                    ]
                  : [bgStart, bgEnd],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Badge(
                isLabelVisible: badgeCount > 0,
                label: Text(badgeCount > 99 ? '99+' : '$badgeCount'),
                backgroundColor: const Color(0xFFEF4444),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.25)
                        : Colors.white.withValues(alpha: 0.85),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 19, color: iconColor),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : AppTheme.matteBlack,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.cachedAt, required this.now});

  final DateTime? cachedAt;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final timeText = cachedAt != null
        ? AppDateFormatter.formatCacheTimestamp(cachedAt!, now: now)
        : 'không rõ';

    return Container(
      key: const Key('offline_cache_banner'),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.offlineAmberBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 18,
            color: AppTheme.offlineAmberText,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Dữ liệu cũ, cập nhật lúc $timeText',
              style: const TextStyle(
                color: AppTheme.offlineAmberText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewsCard extends StatelessWidget {
  const _NewsCard({
    required this.article,
    required this.index,
    required this.onTap,
  });

  final NewsArticle article;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tagBg = switch (index % 3) {
      0 => AppTheme.pastelPinkStart,
      1 => AppTheme.pastelBlueStart,
      _ => AppTheme.pastelPeachStart,
    };

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NewsImage(
                imageUrl: article.imageUrl,
                width: 88,
                height: 74,
                borderRadius: const BorderRadius.all(Radius.circular(14)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.1)
                                : tagBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            article.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : AppTheme.matteBlack,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          AppDateFormatter.formatFullDate(article.publishedAt),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      article.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
