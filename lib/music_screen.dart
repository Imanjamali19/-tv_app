import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:hospital_tv_app/music_model.dart';
import 'package:just_audio/just_audio.dart'; 
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:hospital_tv_app/home_screen.dart'; 

class MusicScreen extends StatefulWidget {
  final AudioPlayer audioPlayer;
  final ConcatenatingAudioSource playlist;
  final Function(int) onTabChange;

  const MusicScreen({
    super.key,
    required this.audioPlayer,
    required this.playlist,
    required this.onTabChange,
  });

  @override
  State<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends State<MusicScreen> {
  late Future<Map<String, dynamic>> _dataFuture;
  
  // ارتفاع نوار پلیر کمی بیشتر شد تا نام آهنگ جا شود
  final double bottomMenuHeight = 80.0;
  final double playerBarHeight = 100.0;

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
        List<MusicTrack> loadedTracks = [];
        if (data['music'] != null) {
          loadedTracks = (data['music'] as List).map((json) => MusicTrack.fromJson(json)).toList();
        }
        String? bannerUrl = data['musicBannerUrl'];

        if (widget.playlist.children.isEmpty && loadedTracks.isNotEmpty) {
           final audioSources = loadedTracks.map((track) => AudioSource.uri(Uri.parse(track.audioUrl), tag: track)).toList();
           await widget.playlist.addAll(audioSources);
           if (widget.audioPlayer.processingState == ProcessingState.idle) {
                await widget.audioPlayer.setAudioSource(widget.playlist, initialIndex: 0, preload: false);
                await widget.audioPlayer.setLoopMode(LoopMode.all); 
           }
        }
        return {'tracks': loadedTracks, 'bannerUrl': bannerUrl};
      } else {
        throw Exception('Failed');
      }
    } catch (e) {
      if (widget.playlist.children.isNotEmpty) {
        final existingTracks = widget.playlist.children.map((source) => (source as dynamic).tag as MusicTrack).toList();
        return {'tracks': existingTracks, 'bannerUrl': null};
      }
      throw Exception('Error: $e');
    }
  }

  void _playSong(int index) async {
    if (widget.audioPlayer.currentIndex == index && widget.audioPlayer.playing) {
      widget.audioPlayer.pause();
    } else {
      if (widget.audioPlayer.audioSource == null) {
           await widget.audioPlayer.setAudioSource(widget.playlist, initialIndex: index, preload: false);
           await widget.audioPlayer.setLoopMode(LoopMode.all);
      } else {
           await widget.audioPlayer.seek(Duration.zero, index: index);
      }
      widget.audioPlayer.play();
    }
  }

  void _seekRelative(int seconds) {
    final currentPosition = widget.audioPlayer.position;
    final newPosition = currentPosition + Duration(seconds: seconds);
    widget.audioPlayer.seek(newPosition);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[900],
      body: FutureBuilder<Map<String, dynamic>>(
        future: _dataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasData) {
            final List<MusicTrack> tracks = snapshot.data!['tracks'];
            final String? bannerUrl = snapshot.data!['bannerUrl'];
            
            return Column(
              children: [
                Expanded(
                  child: Stack( 
                    children: [
                      CustomScrollView(
                        slivers: [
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
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                            sliver: SliverGrid.builder(
                              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200.0, crossAxisSpacing: 16, mainAxisSpacing: 16, childAspectRatio: 1.0),
                              itemCount: tracks.length,
                              itemBuilder: (context, index) {
                                return StreamBuilder<PlayerState>(
                                  stream: widget.audioPlayer.playerStateStream,
                                  builder: (context, snapshot) {
                                    final isPlaying = (snapshot.data?.playing ?? false) && (widget.audioPlayer.currentIndex == index);
                                    return MusicGridItem(track: tracks[index], isPlaying: isPlaying, autofocus: (index == 0), onTap: () => _playSong(index));
                                  }
                                );
                              },
                            ),
                          ),
                          // فضای خالی متغیر بسته به اینکه نوار پلیر هست یا نه
                          SliverToBoxAdapter(
                            child: StreamBuilder<PlayerState>(
                              stream: widget.audioPlayer.playerStateStream,
                              builder: (context, snapshot) {
                                 final bool showPlayerBar = snapshot.data?.processingState != null && snapshot.data?.processingState != ProcessingState.idle;
                                 return SizedBox(height: showPlayerBar ? (playerBarHeight + 30) : 30);
                              }
                            ),
                          ),
                        ],
                      ),
                      
                      // نوار پلیر (شرطی)
                      StreamBuilder<PlayerState>(
                        stream: widget.audioPlayer.playerStateStream,
                        builder: (context, snapshot) {
                           final processingState = snapshot.data?.processingState;
                           if (processingState != null && processingState != ProcessingState.idle) {
                             return Positioned(
                                left: 16, right: 16, bottom: 10,
                                child: _buildPlayerBar(),
                              );
                           }
                           return const SizedBox.shrink();
                        }
                      ),
                    ],
                  ),
                ),

                // منوی پایین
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
                      _buildMenuButton(Icons.music_note, "موزیک", () => widget.onTabChange(4), isActive: true),
                      _buildMenuButton(Icons.info, "معرفی بیمارستان", () => widget.onTabChange(5)),
                      _buildMenuButton(Icons.access_time_filled, "اوقات شرعی", () => widget.onTabChange(6)),
                      _buildMenuButton(Icons.local_hospital, "امکانات", () => widget.onTabChange(7)),
                    ],
                  ),
                ),
              ],
            );
          }
          return const Center(child: Text('در حال بارگذاری...', style: TextStyle(color: Colors.white)));
        },
      ),
    );
  }

  Widget _buildBannerImage(String? url) {
    if (url != null && url.isNotEmpty) {
      return Image.network(url, fit: BoxFit.cover, loadingBuilder: (context, child, loadingProgress) => loadingProgress == null ? child : const Center(child: CircularProgressIndicator(color: Colors.white)), errorBuilder: (c,e,s) => Image.asset('assets/images/music_banner.jpg', fit: BoxFit.cover));
    } 
    return Image.asset('assets/images/music_banner.jpg', fit: BoxFit.cover);
  }

  // ⚠️ [اصلاح شده] نوار پلیر با قابلیت نمایش نام آهنگ
  Widget _buildPlayerBar() {
     return Container(
          height: playerBarHeight,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), // پدینگ عمودی اضافه شد
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.95), // کمی تیره‌تر برای خوانایی متن
            borderRadius: BorderRadius.circular(16), 
            border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
            boxShadow: [const BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 5))]
          ),
          child: Column( // استفاده از ستون برای قرار دادن متن بالای دکمه‌ها
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 1. نمایش نام آهنگ در حال پخش
              StreamBuilder<SequenceState?>(
                stream: widget.audioPlayer.sequenceStateStream,
                builder: (context, snapshot) {
                  final state = snapshot.data;
                  if (state?.currentSource == null) return const SizedBox.shrink();
                  // گرفتن تگ از سورس و کست کردن به MusicTrack
                  final track = state!.currentSource!.tag as MusicTrack;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Text(
                      "${track.title} - ${track.artist}", 
                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }
              ),

              // 2. دکمه‌های کنترل
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   StreamBuilder<bool>(
                     stream: widget.audioPlayer.shuffleModeEnabledStream,
                     builder: (context, snapshot) {
                       final shuffleEnabled = snapshot.data ?? false;
                       return _buildControlBtn(Icons.shuffle, () async { final enable = !shuffleEnabled; if (enable) { await widget.audioPlayer.setShuffleModeEnabled(true); await widget.audioPlayer.shuffle(); } else { await widget.audioPlayer.setShuffleModeEnabled(false); } }, isActive: shuffleEnabled);
                     }
                   ),
                   const SizedBox(width: 10),
                   _buildControlBtn(Icons.replay_5, () => _seekRelative(-5)),
                   const SizedBox(width: 10),
                   _buildControlBtn(Icons.skip_previous, () => widget.audioPlayer.seekToPrevious()),
                   const SizedBox(width: 15),
                   StreamBuilder<PlayerState>(
                    stream: widget.audioPlayer.playerStateStream,
                    builder: (context, snapshot) {
                      final playing = snapshot.data?.playing ?? false;
                      return _buildControlBtn(playing ? Icons.pause : Icons.play_arrow, playing ? widget.audioPlayer.pause : widget.audioPlayer.play, isMain: true);
                    },
                  ),
                  const SizedBox(width: 15),
                  _buildControlBtn(Icons.skip_next, () => widget.audioPlayer.seekToNext()),
                  const SizedBox(width: 10),
                  _buildControlBtn(Icons.forward_5, () => _seekRelative(5)),
                ],
              ),
            ],
          ),
    );
  }
  
  Widget _buildControlBtn(IconData icon, VoidCallback onPressed, {bool isMain = false, bool isActive = false}) {
     return Focus(child: Builder(builder: (context) {
        final focused = Focus.of(context).hasFocus;
        final iconColor = focused ? Colors.black : (isActive ? Colors.greenAccent : Colors.white);
        final bgColor = focused ? Colors.amber : (isActive ? Colors.white.withOpacity(0.1) : Colors.transparent);
        return InkWell(onTap: onPressed, borderRadius: BorderRadius.circular(50), child: Container(padding: EdgeInsets.all(isMain ? 8 : 6), decoration: BoxDecoration(shape: BoxShape.circle, color: bgColor, border: isMain ? Border.all(color: Colors.white, width: 2) : null), child: Icon(icon, size: isMain ? 28 : 22, color: iconColor)));
     }));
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
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: iconColor, size: 26), const SizedBox(height: 4), Text(label, style: TextStyle(color: textColor, fontSize: 10))]),
                ),
              );
            }),
          );
        }
      ),
    );
  }
}

// (MusicGridItem بدون تغییر)
class MusicGridItem extends StatefulWidget {
  final MusicTrack track;
  final bool autofocus;
  final VoidCallback onTap;
  final bool isPlaying;
  const MusicGridItem({super.key, required this.track, this.autofocus = false, required this.onTap, required this.isPlaying});
  @override
  State<MusicGridItem> createState() => _MusicGridItemState();
}
class _MusicGridItemState extends State<MusicGridItem> {
  bool _isFocused = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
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
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) { widget.onTap(); return null; })},
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          transform: _isFocused ? (Matrix4.identity()..scale(1.1)) : Matrix4.identity(),
          transformAlignment: Alignment.center,
          child: Card(
             elevation: _isFocused ? 12 : 4,
             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
             clipBehavior: Clip.antiAlias,
             child: Stack(
               fit: StackFit.expand,
               children: [
                 Image.network(widget.track.coverUrl, fit: BoxFit.cover, errorBuilder: (c,e,s)=>const Icon(Icons.music_note)),
                 if (widget.isPlaying) Container(color: Colors.black54, child: const Icon(Icons.play_circle_fill, size: 50, color: Colors.white)),
               ],
             )
          ),
        ),
      ),
    );
  }
}