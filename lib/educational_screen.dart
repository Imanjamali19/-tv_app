import 'package:flutter/material.dart';
import 'package:hospital_tv_app/movie_model.dart';
import 'package:hospital_tv_app/video_player_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:hospital_tv_app/home_screen.dart';

class EducationalScreen extends StatefulWidget {
  final Function(int) onTabChange;

  const EducationalScreen({super.key, required this.onTabChange});

  @override
  State<EducationalScreen> createState() => _EducationalScreenState();
}

class _EducationalScreenState extends State<EducationalScreen> {
  late Future<Map<String, dynamic>> _dataFuture;
  final double bottomMenuHeight = 100.0;

  @override
  void initState() {
    super.initState();
    _dataFuture = _fetchData();
  }

  Future<Map<String, dynamic>> _fetchData() async {
    try {
      final response = await http
          .get(Uri.parse(databaseUrl))
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));

        List<Movie> educationalMovies = [];

        // 1. دریافت فیلم‌های آموزشی
        if (data['educational_movies'] != null) {
          final List<dynamic> moviesJson = data['educational_movies'];
          educationalMovies =
              moviesJson.map((json) => Movie.fromJson(json)).toList();
        }

        // 2. ⚠️ دریافت بنر اختصاصی آموزش
        // اگر این کلید در دیتابیس نباشد، null برمی‌گرداند و عکس پیش‌فرض نمایش داده می‌شود
        String? bannerUrl = data['educationalBannerUrl'];

        return {'movies': educationalMovies, 'bannerUrl': bannerUrl};
      } else {
        throw Exception('Failed to load data');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: FutureBuilder<Map<String, dynamic>>(
        future: _dataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text('خطا: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red)));
          }

          if (snapshot.hasData) {
            final List<Movie> movies = snapshot.data!['movies'];
            // دریافت آدرس بنر از خروجی
            final String? bannerUrl = snapshot.data!['bannerUrl'];

            return Column(
              children: [
                // --- بخش محتوا ---
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      // بنر
                      SliverPadding(
                        padding:
                            const EdgeInsets.only(top: 16, left: 16, right: 16),
                        sliver: SliverToBoxAdapter(
                          child: AspectRatio(
                            aspectRatio: 1024 / 337,
                            child: Container(
                              decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  color: Colors.grey[300]),
                              clipBehavior: Clip.antiAlias,
                              // ارسال آدرس بنر به تابع نمایش دهنده
                              child: _buildBannerImage(bannerUrl),
                            ),
                          ),
                        ),
                      ),

                      // عنوان
                      SliverPadding(
                        padding: const EdgeInsets.all(16.0),
                        sliver: SliverToBoxAdapter(
                          child: Row(
                            children: [
                              Icon(Icons.school, color: Colors.grey[800]),
                              const SizedBox(width: 8),
                              Text(
                                'فیلم‌های آموزشی سلامت',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey[800]),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // گرید فیلم‌ها
                      movies.isEmpty
                          ? const SliverToBoxAdapter(
                              child: Center(
                                  child: Padding(
                                      padding: EdgeInsets.all(30),
                                      child: Text("محتوای آموزشی یافت نشد"))))
                          : SliverPadding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16.0),
                              sliver: SliverGrid.builder(
                                gridDelegate:
                                    const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 200.0,
                                  crossAxisSpacing: 16,
                                  mainAxisSpacing: 16,
                                  childAspectRatio: 0.8,
                                ),
                                itemCount: movies.length,
                                itemBuilder: (context, index) {
                                  return MovieGridItem(
                                      movie: movies[index],
                                      autofocus: (index == 0));
                                },
                              ),
                            ),

                      const SliverToBoxAdapter(child: SizedBox(height: 20)),
                    ],
                  ),
                ),

                // --- منوی پایین ---
                Container(
                  height: bottomMenuHeight,
                  decoration: BoxDecoration(
                    color: Colors.grey[900],
                    border: Border(
                        top: BorderSide(
                            color: Colors.white.withOpacity(0.1), width: 1)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildMenuButton(
                          Icons.home, "خانه", () => widget.onTabChange(0)),
                      _buildMenuButton(
                          Icons.tv, "تلویزیون", () => widget.onTabChange(1)),
                      _buildMenuButton(
                          Icons.movie, "فیلم", () => widget.onTabChange(2)),
                      _buildMenuButton(
                          Icons.school, "آموزش", () => widget.onTabChange(3),
                          isActive: true),
                      _buildMenuButton(Icons.music_note, "موزیک",
                          () => widget.onTabChange(4)),
                      _buildMenuButton(Icons.info, "معرفی بیمارستان",
                          () => widget.onTabChange(5)),
                      _buildMenuButton(Icons.access_time, "اوقات شرعی",
                          () => widget.onTabChange(6)),
                      _buildMenuButton(Icons.local_hospital, "امکانات",
                          () => widget.onTabChange(7)),
                    ],
                  ),
                ),
              ],
            );
          }
          return const Center(child: Text('در حال بارگذاری...'));
        },
      ),
    );
  }

  Widget _buildMenuButton(IconData icon, String label, VoidCallback onTap,
      {bool isActive = false}) {
    return FocusableActionDetector(
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          onTap();
          return null;
        })
      },
      child: Builder(builder: (context) {
        return Focus(
          onFocusChange: (_) => (context as Element).markNeedsBuild(),
          child: Builder(builder: (context) {
            final isFocused = Focus.of(context).hasFocus;
            final iconColor = isFocused
                ? Colors.black
                : (isActive ? Colors.amber : Colors.white70);
            final textColor = isFocused
                ? Colors.black
                : (isActive ? Colors.amber : Colors.white70);
            final bgColor = isFocused ? Colors.amber : Colors.transparent;

            return GestureDetector(
              onTap: onTap,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: iconColor, size: 28),
                    const SizedBox(height: 4),
                    Text(label,
                        style: TextStyle(color: textColor, fontSize: 11)),
                  ],
                ),
              ),
            );
          }),
        );
      }),
    );
  }

  // ⚠️ ویجت هوشمند نمایش بنر
  Widget _buildBannerImage(String? url) {
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const Center(
              child: CircularProgressIndicator(color: Colors.blue));
        },
        errorBuilder: (context, error, stackTrace) {
          // اگر نتوانست دانلود کند، عکس پیش‌فرض را نشان بده
          return _buildDefaultBanner();
        },
      );
    }
    // اگر آدرس نداشت، عکس پیش‌فرض
    return _buildDefaultBanner();
  }

  // عکس پیش‌فرض در صورتی که دیتابیس آدرس نداده باشد
  Widget _buildDefaultBanner() {
    return Container(
      color: Colors.blueGrey,
      child: const Center(
        child: Icon(Icons.school, size: 80, color: Colors.white54),
      ),
    );
    // نکته: اگر فایل عکس لوکال دارید (مثلا assets/images/edu_banner.jpg)
    // می‌توانید به جای کدهای بالا از Image.asset استفاده کنید.
  }
}

// (MovieGridItem بدون تغییر)
class MovieGridItem extends StatefulWidget {
  final Movie movie;
  final bool autofocus;
  const MovieGridItem({super.key, required this.movie, this.autofocus = false});
  @override
  State<MovieGridItem> createState() => _MovieGridItemState();
}

class _MovieGridItemState extends State<MovieGridItem> {
  bool _isFocused = false;
  void _openVideoPlayer(BuildContext context) {
    if (widget.movie.videoUrl.isNotEmpty)
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (context) => VideoPlayerScreen(
                  streamUrl: widget.movie.videoUrl,
                  channelName: widget.movie.title)));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _openVideoPlayer(context),
      child: FocusableActionDetector(
        autofocus: widget.autofocus,
        onFocusChange: (f) {
          setState(() => _isFocused = f);
          if (f) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) {
                Scrollable.ensureVisible(context,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    alignment: 0.5);
              }
            });
          }
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            _openVideoPlayer(context);
            return null;
          })
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          transform: _isFocused
              ? (Matrix4.identity()..scale(1.05))
              : Matrix4.identity(),
          transformAlignment: Alignment.center,
          child: Card(
            elevation: _isFocused ? 12 : 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                Expanded(
                    flex: 8,
                    child: Image.network(widget.movie.coverUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (c, e, s) =>
                            const Icon(Icons.school, size: 60))),
                Expanded(
                    flex: 2,
                    child: Container(
                        decoration: BoxDecoration(
                            color: _isFocused
                                ? Theme.of(context).primaryColor
                                : Colors.grey[800]),
                        child: Center(
                            child: Text(widget.movie.title,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 12),
                                maxLines: 1,
                                textAlign: TextAlign.center)))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
