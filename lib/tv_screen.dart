import 'package:flutter/material.dart'; // dart:ui
import 'package:hospital_tv_app/channel_model.dart';
import 'package:hospital_tv_app/video_player_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:hospital_tv_app/home_screen.dart';

class TvScreen extends StatefulWidget {
  final Function(int) onTabChange;

  const TvScreen({super.key, required this.onTabChange});

  @override
  State<TvScreen> createState() => _TvScreenState();
}

class _TvScreenState extends State<TvScreen> {
  late Future<List<Channel>> _channelsFuture;
  final double bottomMenuHeight = 100.0;

  @override
  void initState() {
    super.initState();
    _channelsFuture = _fetchChannels();
  }

  Future<List<Channel>> _fetchChannels() async {
    try {
      final response = await http
          .get(Uri.parse(databaseUrl))
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data['channels'] != null) {
          final List<dynamic> channelsJsonList = data['channels'];
          return channelsJsonList
              .map((json) => Channel.fromJson(json))
              .toList();
        } else {
          return [];
        }
      } else {
        throw Exception('Failed to load channels');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: FutureBuilder<List<Channel>>(
        future: _channelsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError)
            return Center(child: Text('خطا: ${snapshot.error}'));

          if (snapshot.hasData) {
            final channels = snapshot.data!;

            // ⚠️ تغییر اصلی: استفاده از Column به جای Stack
            return Column(
              children: [
                // --- بخش ۱: محتوای اصلی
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
                                color: Colors.grey[300],
                                image: const DecorationImage(
                                  image: AssetImage(
                                      'images/Gemini_Generated_Image_qrh5e3qrh5e3qrh5 (1).png'),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        sliver: SliverToBoxAdapter(
                          child: Padding(
                            padding:
                                const EdgeInsets.only(top: 24.0, bottom: 16.0),
                            child: Text('شبکه‌های تلویزیونی',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        sliver: SliverGrid.builder(
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 200.0,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 1 / 1.2,
                          ),
                          itemCount: channels.length,
                          itemBuilder: (context, index) {
                            return ChannelGridItem(
                                channel: channels[index],
                                autofocus: (index == 0));
                          },
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 20)),
                    ],
                  ),
                ),

                // --- بخش ۲: منوی پایین (ساده و غیر شفاف) ---               /
                Container(
                  height: bottomMenuHeight,
                  decoration: BoxDecoration(
                      color:
                          Colors.grey[900], // رنگ ساده تیره (دیگر شیشه‌ای نیست)
                      border: Border(
                          top: BorderSide(
                              color: Colors.white.withOpacity(0.1), width: 1)),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black26,
                            blurRadius: 10,
                            offset: Offset(0, -2))
                      ]),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildMenuButton(
                          Icons.home, "خانه", () => widget.onTabChange(0)),
                      _buildMenuButton(
                          Icons.movie, "فیلم", () => widget.onTabChange(2)),
                      _buildMenuButton(Icons.music_note, "موزیک",
                          () => widget.onTabChange(4)),
                      _buildMenuButton(Icons.school, "فیلم اموزشی",
                          () => widget.onTabChange(3)),
                      _buildMenuButton(Icons.info, "معرفی بیمارستان",
                          () => widget.onTabChange(5)),
                      _buildMenuButton(Icons.access_time, "اوقات شرعی",
                          () => widget.onTabChange(6)),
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
                  color: isFocused
                      ? Colors.amber
                      : Colors.transparent, // تغییر رنگ هنگام فوکوس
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
}

// (ChannelGridItem بدون تغییر)
class ChannelGridItem extends StatefulWidget {
  final Channel channel;
  final bool autofocus;
  const ChannelGridItem(
      {super.key, required this.channel, this.autofocus = false});
  @override
  State<ChannelGridItem> createState() => _ChannelGridItemState();
}

class _ChannelGridItemState extends State<ChannelGridItem> {
  bool _isFocused = false;
  void _openVideoPlayer(BuildContext context) {
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => VideoPlayerScreen(
                streamUrl: widget.channel.streamUrl,
                channelName: widget.channel.name)));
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
                    flex: 7,
                    child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Image.network(widget.channel.iconPath,
                            fit: BoxFit.contain,
                            errorBuilder: (c, e, s) =>
                                const Icon(Icons.tv, size: 60)))),
                Expanded(
                    flex: 3,
                    child: Container(
                        decoration: BoxDecoration(
                            color: _isFocused
                                ? Theme.of(context).primaryColor
                                : Colors.grey[800],
                            borderRadius: const BorderRadius.vertical(
                                bottom: Radius.circular(12))),
                        child: Center(
                            child: Text(widget.channel.name,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold))))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
