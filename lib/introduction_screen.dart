import 'package:flutter/material.dart';
import 'package:hospital_tv_app/movie_model.dart'; // برای استفاده از مدل ویدیو
import 'package:hospital_tv_app/video_player_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:hospital_tv_app/home_screen.dart'; 

class IntroductionScreen extends StatefulWidget {
  final Function(int) onTabChange;
  
  const IntroductionScreen({super.key, required this.onTabChange});

  @override
  State<IntroductionScreen> createState() => _IntroductionScreenState();
}

class _IntroductionScreenState extends State<IntroductionScreen> {
  late Future<Map<String, dynamic>> _dataFuture;
  final double bottomMenuHeight = 100.0;

  @override
  void initState() {
    super.initState();
    _dataFuture = _fetchData();
  }

  Future<Map<String, dynamic>> _fetchData() async {
    try {
      final response = await http.get(Uri.parse(databaseUrl)).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        
        // 1. دریافت ویدیوها
        List<Movie> introVideos = [];
        if (data['introduction_videos'] != null) {
          final List<dynamic> videosJson = data['introduction_videos'];
          introVideos = videosJson.map((json) => Movie.fromJson(json)).toList();
        }
        
        // 2. دریافت بنر و متن
        String? bannerUrl = data['introductionBannerUrl'];
        String? text = data['introductionText'];

        return {
          'videos': introVideos, 
          'bannerUrl': bannerUrl,
          'text': text ?? "توضیحاتی یافت نشد."
        };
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
            return Center(child: Text('خطا: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
          }
          
          if (snapshot.hasData) {
            final List<Movie> videos = snapshot.data!['videos'];
            final String? bannerUrl = snapshot.data!['bannerUrl'];
            final String text = snapshot.data!['text'];
            
            return Column(
              children: [
                // --- بخش محتوا ---
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      // 1. هدر تصویری
                      SliverPadding(
                        padding: const EdgeInsets.only(top: 16, left: 16, right: 16),
                        sliver: SliverToBoxAdapter(
                          child: AspectRatio(
                            aspectRatio: 1024 / 337,
                            child: Container(
                              decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: Colors.grey[300]),
                              clipBehavior: Clip.antiAlias,
                              child: _buildBannerImage(bannerUrl),
                            ),
                          ),
                        ),
                      ),

                      // 2. باکس متن توضیحات
                      SliverPadding(
                        padding: const EdgeInsets.all(16.0),
                        sliver: SliverToBoxAdapter(
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 5)]
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "درباره بیمارستان",
                                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: Colors.blue[900]),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  text,
                                  style: const TextStyle(fontSize: 16, height: 1.8, color: Colors.black87),
                                  textAlign: TextAlign.justify,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // 3. عنوان ویدیوها
                      if (videos.isNotEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        sliver: SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              'ویدیوهای معرفی',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),

                      // 4. لیست ویدیوها
                      if (videos.isNotEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        sliver: SliverGrid.builder(
                          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 200.0, 
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 0.8, 
                          ),
                          itemCount: videos.length,
                          itemBuilder: (context, index) {
                            return MovieGridItem(
                                movie: videos[index],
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
                    border: Border(top: BorderSide(color: Colors.white.withOpacity(0.1), width: 1)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildMenuButton(Icons.home, "خانه", () => widget.onTabChange(0)),
                      _buildMenuButton(Icons.tv, "تلویزیون", () => widget.onTabChange(1)),
                      _buildMenuButton(Icons.movie, "فیلم", () => widget.onTabChange(2)),
                      _buildMenuButton(Icons.school, "آموزش", () => widget.onTabChange(3)),
                      _buildMenuButton(Icons.music_note, "موزیک", () => widget.onTabChange(4)),
                      _buildMenuButton(Icons.info, "معرفی بیمارستان", () => widget.onTabChange(5), isActive: true), 
                      _buildMenuButton(Icons.access_time, "اوقات شرعی", () => widget.onTabChange(6)),
                      _buildMenuButton(Icons.local_hospital, "امکانات", () => widget.onTabChange(7)),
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

  Widget _buildMenuButton(IconData icon, String label, VoidCallback onTap, {bool isActive = false}) {
    return FocusableActionDetector(
      actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) { onTap(); return null; })},
      child: Builder(
        builder: (context) {
          return Focus(
            onFocusChange: (_) => (context as Element).markNeedsBuild(),
            child: Builder(builder: (context) {
              final isFocused = Focus.of(context).hasFocus;
              final iconColor = isFocused ? Colors.black : (isActive ? Colors.amber : Colors.white70);
              final textColor = isFocused ? Colors.black : (isActive ? Colors.amber : Colors.white70);
              final bgColor = isFocused ? Colors.amber : Colors.transparent;

              return GestureDetector(
                onTap: onTap,
                child: Container(
                  // پدینگ کمتر برای جا شدن 6 دکمه
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8), 
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, color: iconColor, size: 26),
                      const SizedBox(height: 4),
                      Text(label, style: TextStyle(color: textColor, fontSize: 10)),
                    ],
                  ),
                ),
              );
            }),
          );
        }
      ),
    );
  }

  Widget _buildBannerImage(String? url) {
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const Center(child: CircularProgressIndicator(color: Colors.blue));
        },
        errorBuilder: (context, error, stackTrace) {
          return Container(color: Colors.grey, child: const Icon(Icons.local_hospital, size: 80, color: Colors.white54));
        },
      );
    } 
    return Container(color: Colors.grey, child: const Icon(Icons.local_hospital, size: 80, color: Colors.white54));
  }
}

// ویجت نمایش ویدیو (کپی شده از صفحات قبل)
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
    if (widget.movie.videoUrl.isNotEmpty) Navigator.push(context, MaterialPageRoute(builder: (context) => VideoPlayerScreen(streamUrl: widget.movie.videoUrl, channelName: widget.movie.title)));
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
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) { _openVideoPlayer(context); return null; })},
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          transform: _isFocused ? (Matrix4.identity()..scale(1.05)) : Matrix4.identity(),
          transformAlignment: Alignment.center,
          child: Card(
            elevation: _isFocused ? 12 : 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                Expanded(flex: 8, child: Image.network(widget.movie.coverUrl, fit: BoxFit.cover, errorBuilder: (c,e,s)=>const Icon(Icons.video_library, size:50))),
                Expanded(flex: 2, child: Container(decoration: BoxDecoration(color: _isFocused ? Theme.of(context).primaryColor : Colors.grey[800]), child: Center(child: Text(widget.movie.title, style: const TextStyle(color: Colors.white, fontSize: 11), maxLines: 1, textAlign: TextAlign.center)))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}