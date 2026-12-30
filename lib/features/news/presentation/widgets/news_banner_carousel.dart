import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../data/models/news_article.dart';
import 'news_image.dart';

/// Banner 3 tin mới nhất tự chuyển bằng PageView + Timer.periodic.
class NewsBannerCarousel extends StatefulWidget {
  const NewsBannerCarousel({
    super.key,
    required this.articles,
    required this.onTapArticle,
    this.autoSlideDuration = const Duration(seconds: 4),
  });

  final List<NewsArticle> articles;
  final ValueChanged<NewsArticle> onTapArticle;
  final Duration autoSlideDuration;

  @override
  State<NewsBannerCarousel> createState() => _NewsBannerCarouselState();
}

class _NewsBannerCarouselState extends State<NewsBannerCarousel> {
  final PageController _pageController = PageController();
  Timer? _autoSlideTimer;
  int _currentIndex = 0;

  List<NewsArticle> get _bannerItems => widget.articles.take(3).toList();

  @override
  void initState() {
    super.initState();
    _restartTimer();
  }

  @override
  void didUpdateWidget(covariant NewsBannerCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.articles.length != widget.articles.length) {
      if (_currentIndex >= _bannerItems.length) {
        _currentIndex = 0;
      }
      _restartTimer();
    }
  }

  void _restartTimer() {
    _autoSlideTimer?.cancel();
    if (_bannerItems.length <= 1) return;

    _autoSlideTimer = Timer.periodic(widget.autoSlideDuration, (_) {
      if (!mounted || !_pageController.hasClients || _bannerItems.isEmpty) return;
      final nextIndex = (_currentIndex + 1) % _bannerItems.length;
      _pageController.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = _bannerItems;
    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: SizedBox(
        height: 176,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                itemCount: items.length,
                onPageChanged: (index) => setState(() => _currentIndex = index),
                itemBuilder: (context, index) {
                  final article = items[index];
                  return GestureDetector(
                    onTap: () => widget.onTapArticle(article),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        NewsImage(
                          imageUrl: article.imageUrl,
                          borderRadius: BorderRadius.zero,
                        ),
                        // Lớp phủ gradient xanh đặc trưng E-Hutech giúp chữ luôn rõ nét
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppTheme.hutechBlueDark.withValues(alpha: 0.85),
                                AppTheme.hutechBlue.withValues(alpha: 0.72),
                                const Color(0xFF0EA5E9).withValues(alpha: 0.65),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${article.category} · ${AppDateFormatter.formatFullDate(article.publishedAt)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                article.title,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              Positioned(
                left: 16,
                bottom: 14,
                child: Row(
                  children: List.generate(items.length, (index) {
                    final active = index == _currentIndex;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.only(right: 6),
                      width: active ? 18 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: active
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
