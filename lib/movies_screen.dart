import 'package:flutter/material.dart';
import 'package:hospital_tv_app/movie_model.dart';
import 'package:hospital_tv_app/video_player_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:hospital_tv_app/home_screen.dart';

class MoviesScreen extends StatefulWidget {
  final Function(int) onTabChange;

  const MoviesScreen({super.key, required this.onTabChange});

  @override
  State<MoviesScreen> createState() => _MoviesScreenState();
}

class _MoviesScreenState extends State<MoviesScreen> {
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
        List<Movie> movies = [];
        if (data['movies'] != null) {
          movies = (data['movies'] as List)
              .map((json) => Movie.fromJson(json))
              .toList();
        }
        return {'movies': movies, 'bannerUrl': data['moviesBannerUrl']};
      } else {
        throw Exception('Failed');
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
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError)
            return Center(child: Text('خطا: ${snapshot.error}'));

          if (snapshot.hasData) {
            final List<Movie> allMovies = snapshot.data!['movies'];
            final String? bannerUrl = snapshot.data!['bannerUrl'];
            final cinemaMovies =
                allMovies.where((m) => m.category == 'فیلم سینمایی').toList();
            final animationMovies =
                allMovies.where((m) => m.category == 'انیمیشن').toList();

            return Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    slivers: [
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
                              child: _buildBannerImage(bannerUrl),
                            ),
                          ),
                        ),
                      ),
                      _buildCategorySliver(
                          context: context,
                          title: 'فیلم سینمایی',
                          movies: cinemaMovies,
                          autofocusFirstItem: true),
                      _buildCategorySliver(
                          context: context,
                          title: 'انیمیشن',
                          movies: animationMovies),
                      const SliverToBoxAdapter(child: SizedBox(height: 20)),
                    ],
                  ),
                ),

                // منوی پایین (ساده و غیر شفاف)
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
                      _buildMenuButton(Icons.music_note, "موزیک",
                          () => widget.onTabChange(4)),
                      _buildMenuButton(
                          Icons.school, "آموزش", () => widget.onTabChange(3)),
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
          return const Center(child: Text('داده‌ای یافت نشد.'));
        },
      ),
    );
  }

  Widget _buildMenuButton(IconData icon, String label, VoidCallback onTap) {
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
            return GestureDetector(
              onTap: onTap,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: isFocused ? Colors.amber : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon,
                        color: isFocused ? Colors.black : Colors.white70,
                        size: 30),
                    const SizedBox(height: 4),
                    Text(label,
                        style: TextStyle(
                            color: isFocused ? Colors.black : Colors.white70,
                            fontSize: 12)),
                  ],
                ),
              ),
            );
          }),
        );
      }),
    );
  }

  Widget _buildBannerImage(String? url) {
    if (url != null && url.isNotEmpty) {
      return Image.network(url,
          fit: BoxFit.cover,
          errorBuilder: (c, e, s) => Image.asset(
              'assets/images/tv_banner_yathrebi.jpg',
              fit: BoxFit.cover));
    }
    return Image.asset('assets/images/tv_banner_yathrebi.jpg',
        fit: BoxFit.cover);
  }

  Widget _buildCategorySliver(
      {required BuildContext context,
      required String title,
      required List<Movie> movies,
      bool autofocusFirstItem = false}) {
    if (movies.isEmpty)
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    return SliverList(
      delegate: SliverChildListDelegate([
        Padding(
            padding: const EdgeInsets.all(16),
            child: Text(title,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold))),
        SizedBox(
          height: 300,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            itemCount: movies.length,
            itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(right: 16),
                child: SizedBox(
                    width: 200,
                    child: MovieGridItem(
                        movie: movies[index],
                        autofocus: (autofocusFirstItem && index == 0)))),
          ),
        ),
      ]),
    );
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
              ? (Matrix4.identity()..scale(1.1))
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
                            const Icon(Icons.movie, size: 60))),
                Expanded(
                    flex: 2,
                    child: Container(
                        decoration: BoxDecoration(
                            color: _isFocused
                                ? Theme.of(context).primaryColor
                                : Colors.grey[800]),
                        child: Center(
                            child: Text(widget.movie.title,
                                style: const TextStyle(color: Colors.white),
                                maxLines: 1)))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
