// ignore_for_file: curly_braces_in_flow_control_structures, prefer_const_declarations

import 'dart:async';
import 'dart:io'; // اضافه شده برای تشخیص نسخه اندروید
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:hospital_tv_app/educational_screen.dart' show EducationalScreen;
import 'package:hospital_tv_app/introduction_screen.dart' show IntroductionScreen;
import 'package:hospital_tv_app/prayer_screen.dart' show PrayerScreen;
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:marquee/marquee.dart';
import 'package:just_audio/just_audio.dart';

import 'package:hospital_tv_app/tv_screen.dart';
import 'package:hospital_tv_app/movies_screen.dart';
import 'package:hospital_tv_app/music_screen.dart';
import 'package:hospital_tv_app/facilities_screen.dart';
import 'package:hospital_tv_app/update_service.dart';

const String databaseUrl = 'http://172.30.16.49/db.json';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  int _bottomMenuFocusedIndex = -1;
  String? _tickerText;

  late final AudioPlayer _audioPlayer;
  late final ConcatenatingAudioSource _playlist;
  late final List<Widget> _pages;
  Timer? _updateCheckTimer;

  @override
  void initState() {
    super.initState();

    _audioPlayer = AudioPlayer();
    _playlist = ConcatenatingAudioSource(children: []);

    // بررسی بروزرسانی: یک بار موقع باز شدن برنامه و سپس هر ۳ ساعت
    WidgetsBinding.instance.addPostFrameCallback((_) {
      UpdateService.checkForUpdate(context: context);
    });
    _updateCheckTimer = Timer.periodic(const Duration(hours: 3), (_) {
      UpdateService.checkForUpdate(context: context);
    });

    _pages = <Widget>[
      const HomePageContent(),
      TvScreen(
        onTabChange: (index) => _changeTab(index),
      ),
      MoviesScreen(
        onTabChange: (index) => _changeTab(index),
      ),
      EducationalScreen(
        onTabChange: (index) => _changeTab(index),
      ),
      MusicScreen(
        audioPlayer: _audioPlayer,
        playlist: _playlist,
        onTabChange: (index) => _changeTab(index),
      ),
      IntroductionScreen(
        onTabChange: (index) => _changeTab(index),
      ),
      PrayerScreen(
        onTabChange: (index) => _changeTab(index),
      ),
      FacilitiesScreen(
        onTabChange: (index) => _changeTab(index),
      ),
    ];
    
    _fetchTickerData();
  }

  // تابعی برای تغییر تب از داخل صفحات دیگر
  void _changeTab(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  void dispose() {
    _updateCheckTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _fetchTickerData() async {
    try {
      final response = await http
          .get(Uri.parse(databaseUrl))
          .timeout(const Duration(seconds: 5));
          
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data['tickerText'] != null) {
          setState(() {
            _tickerText = data['tickerText'] as String;
          });
        }
      }
    } catch (e) {
      print("Failed to load ticker text: $e");
      setState(() {
        _tickerText = "به بیمارستان فوق تخصصی یثربی خوش آمدید.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          // --- لایه ۱: محتوای اصلی ---
          IndexedStack(
            index: _selectedIndex,
            children: _pages,
          ),

          // --- لایه ۲: نوار متن متحرک (فقط در صفحه خانه) ---
          if (_tickerText != null && _selectedIndex == 0)
            Positioned(
              bottom: 100,
              left: 0,
              right: 0,
              child: _buildTicker(),
            ),

          // --- لایه ۳: منوی شیشه‌ای پایین (فقط در صفحه خانه) ---
          if (_selectedIndex == 0)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildGlassBottomBar(),
            ),
        ],
      ),
    );
  }

  Widget _buildTicker() {
    return Container(
      height: 40,
      color: Colors.black.withOpacity(0.6),
      child: Marquee(
        text: _tickerText!,style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
        scrollAxis: Axis.horizontal,
        crossAxisAlignment: CrossAxisAlignment.center,
        blankSpace: 20.0,
        velocity: -50.0,
        pauseAfterRound: const Duration(seconds: 2),
        startPadding: 10.0,
        accelerationDuration: const Duration(seconds: 1),
        accelerationCurve: Curves.linear,
        decelerationDuration: const Duration(milliseconds: 500),
        decelerationCurve: Curves.easeOut,
      ),
    );
  }

  Widget _buildGlassBottomBar() {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(25),
        topRight: Radius.circular(25),
      ),
      // --- استفاده از ویجت هوشمند جایگزین BackdropFilter ---
      child: AdaptiveGlass(
        blurAmount: 10.0,
        child: Container(
          height: 100,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.3),
            border: Border(
              top: BorderSide(color: Colors.white.withOpacity(0.2)),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildBottomBarItem(
                    icon: Icons.home_outlined,
                    selectedIcon: Icons.home,
                    label: 'صفحه اصلی',
                    index: 0,
                    autofocus: true),
                _buildBottomBarItem(
                    icon: Icons.tv_outlined,
                    selectedIcon: Icons.tv,
                    label: 'تلویزیون',
                    index: 1),
                _buildBottomBarItem(
                    icon: Icons.movie_outlined,
                    selectedIcon: Icons.movie,
                    label: 'فیلم',
                    index: 2),
                _buildBottomBarItem(
                    icon: Icons.school_outlined,
                    selectedIcon: Icons.school,
                    label: 'فیلم اموزشی',
                    index: 3),
                _buildBottomBarItem(
                    icon: Icons.music_note_outlined,
                    selectedIcon: Icons.music_note,
                    label: 'موسیقی',
                    index: 4),
                _buildBottomBarItem(
                    icon: Icons.info_outline,
                    selectedIcon: Icons.info,
                    label: 'معرفی بیمارستان',
                    index: 5),
                _buildBottomBarItem(
                    icon: Icons.access_time,
                    selectedIcon: Icons.access_time_filled,
                    label: 'اوقات شرعی',
                    index: 6),
                _buildBottomBarItem(
                    icon: Icons.local_hospital_outlined,
                    selectedIcon: Icons.local_hospital,
                    label: 'امکانات',
                    index: 7),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBarItem({
    required IconData icon,
    required IconData selectedIcon,
    required String label,
    required int index,
    bool autofocus = false,
  }) {
    final bool isSelected = (_selectedIndex == index);
    final bool isFocused = (_bottomMenuFocusedIndex == index);

    final Color selectedColor = Colors.black;
    final Color unselectedColor = Colors.black.withOpacity(0.9);
    final Color color = isSelected ? selectedColor : unselectedColor;
    final Color focusHighlight =
        Theme.of(context).primaryColor.withOpacity(0.3);
        
    return FocusableActionDetector(
      autofocus: autofocus,
      onFocusChange: (bool hasFocus) {
        if (hasFocus) {
          setState(() {
            _bottomMenuFocusedIndex = index;
          });
        } else if (_bottomMenuFocusedIndex == index) {
          setState(() {
            _bottomMenuFocusedIndex = -1;
          });
        }
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (ActivateIntent intent) {
            _changeTab(index);
            return null;
          },
        ),
      },
      child: GestureDetector(
        onTap: () => _changeTab(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: isFocused ? focusHighlight : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          transform:
              isFocused ? (Matrix4.identity()..scale(1.1)) : Matrix4.identity(),
          transformAlignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(isSelected ? selectedIcon : icon, color: color, size: 36),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: isSelected ? 16 : 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomePageContent extends StatefulWidget {
  const HomePageContent({super.key});

  @override
  State<HomePageContent> createState() => _HomePageContentState();
}

class _HomePageContentState extends State<HomePageContent> {
  late final Player _player;
  late final VideoController _videoController;
  String? _backgroundVideoUrl;
  
  @override
  void initState() {
    super.initState();
    _player = Player();
    _videoController = VideoController(_player);
    _fetchHomeVideoUrl();
  }

  Future<void> _fetchHomeVideoUrl() async {
    try { 
      final response = await http
          .get(Uri.parse(databaseUrl))
          .timeout(const Duration(seconds: 5));
          
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final videoUrl = data['homeBackgroundVideoUrl'] as String;
        setState(() {
          _backgroundVideoUrl = videoUrl;
        });
        _player.open(Media(videoUrl));
        _player.setVolume(0.0);
        _player.setPlaylistMode(PlaylistMode.single);
      } else {
        throw Exception('Failed to load home video URL');
      }
    } catch (e) {
      setState(() {
        _backgroundVideoUrl = "ERROR";
      });
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_backgroundVideoUrl == null)
      return const Center(child: CircularProgressIndicator());
    if (_backgroundVideoUrl == "ERROR")
      return const Center(
          child: Text('خطا در بارگذاری ویدئو',
              style: TextStyle(color: Colors.red)));
              
    return Video(
      controller: _videoController,
      fit: BoxFit.cover,
      controls: null,
    );
  }
}

class PlaceholderPage extends StatelessWidget {
  final String title;
  const PlaceholderPage({super.key, required this.title});
  
  @override
  Widget build(BuildContext context) {
    return Center(
      
      child: Text(title, style: Theme.of(context).textTheme.headlineLarge),
    );
  }
}

// --- کلاس هوشمند برای تشخیص سخت‌افزار ---
class AdaptiveGlass extends StatelessWidget {
  final Widget child;
  final double blurAmount;

  const AdaptiveGlass({
    super.key, 
    required this.child, 
    this.blurAmount = 10.0,
  });

  bool _isWeakDevice() {
    if (Platform.isAndroid) {
      final osVersion = Platform.operatingSystemVersion;
      // بررسی می‌کنیم که اگر نسخه اندروید 9 یا پایین‌تر بود، دستگاه را ضعیف در نظر بگیرد
      if (osVersion.contains("API 28") || 
          osVersion.contains("API 27") || 
          osVersion.contains("API 26") || 
          osVersion.contains("API 25") || 
          osVersion.contains("API 24")) { 
        return true;
      }
    }
    return false; 
  }

  @override
  Widget build(BuildContext context) {
    if (_isWeakDevice()) {
      //برای اندرویدباکس‌های قدیمی: یک رنگ تیره شفاف به جای افکت بلور تا گرافیک کرش نکند
      return Container(
        color: Colors.black.withOpacity(0.8), 
        child: child,
      );
    }

    // برای دستگاه‌های جدید: افکت بلور (Glassmorphism) اصلی اجرا می‌شود
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: blurAmount, sigmaY: blurAmount / 2),
      child: child,
    );
  }
}