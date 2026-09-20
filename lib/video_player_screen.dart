import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; 
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

class VideoPlayerScreen extends StatefulWidget {
  final String streamUrl;
  final String channelName;

  const VideoPlayerScreen({
    super.key, 
    required this.streamUrl,
    required this.channelName,
  });

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late final Player _player;
  late final VideoController _videoController;

  @override
  void initState() {
    super.initState();
    
    // ورود به حالت Fullscreen
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    // ۱. ساخت پلیر (بدون هیچ تنظیمات پیچیده‌ای)
    _player = Player();
    
    // 👇👇 این همان خط جادویی برای تکرار بی‌نهایت (Loop) است 👇👇
    _player.setPlaylistMode(PlaylistMode.single);
    
    // ۲. ساخت کنترلر ویدئو
    _videoController = VideoController(_player);
    
    // ۳. باز کردن لینک
    _player.open(
      Media(widget.streamUrl),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Video(
          controller: _videoController,
          controls: AdaptiveVideoControls, 
        ),
      ),
    );
  }

  @override
  void dispose() {
    // خروج از حالت Fullscreen
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);

    _player.dispose();
    super.dispose();
  }
}