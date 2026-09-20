import 'dart:async';
import 'dart:io'; // برای HttpDate
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:hospital_tv_app/home_screen.dart';
import 'package:adhan/adhan.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:intl/intl.dart' as intl;

class PrayerScreen extends StatefulWidget {
  final Function(int) onTabChange;

  const PrayerScreen({super.key, required this.onTabChange});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  late Future<Map<String, dynamic>> _configFuture;
  final double bottomMenuHeight = 100.0;

  String _currentTime = "";
  late Timer _timer;

  // ⚠️ متغیر جدید برای ذخیره اختلاف ساعت دستگاه با سرور
  Duration _serverOffset = Duration.zero;

  @override
  void initState() {
    super.initState();
    _configFuture = _fetchConfig();
    _updateTime();
    _timer =
        Timer.periodic(const Duration(seconds: 1), (timer) => _updateTime());
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _updateTime() {
    // ⚠️ استفاده از آفست برای نمایش ساعت دقیق سرور
    final now = DateTime.now().add(_serverOffset);
    if (mounted) {
      setState(() {
        _currentTime = intl.DateFormat('HH:mm:ss').format(now);
      });
    }
  }

  Future<Map<String, dynamic>> _fetchConfig() async {
    try {
      final response = await http
          .get(Uri.parse(databaseUrl))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        // ⚠️ --- محاسبه اختلاف ساعت با سرور ---
        try {
          if (response.headers['date'] != null) {
            // خواندن ساعت سرور از هدر پاسخ
            DateTime serverTime = HttpDate.parse(response.headers['date']!);
            // تبدیل به تایم زون محلی (چون هدر معمولا GMT است)
            serverTime = serverTime.add(DateTime.now().timeZoneOffset);

            // محاسبه اختلاف
            _serverOffset = serverTime.difference(DateTime.now());
            print("Server Time synced. Offset: $_serverOffset");
          }
        } catch (e) {
          print("Error syncing time: $e");
        }
        // ----------------------------------------

        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return data['prayer_config'] ?? {};
      }
      throw Exception('Failed');
    } catch (e) {
      return {
        "city_name": "کاشان",
        "latitude": 33.9850,
        "longitude": 51.4100,
        "backgroundUrl": null
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    // ⚠️ محاسبه زمان فعلی با اعمال اختلاف سرور
    final DateTime realNow = DateTime.now().add(_serverOffset);

    // تبدیل تاریخ میلادی (اصلاح شده) به شمسی
    final Jalali nowJalali = Jalali.fromDateTime(realNow);
    final String dateStr =
        '${nowJalali.day} ${nowJalali.formatter.mN} ${nowJalali.year}';
    final String dayName = nowJalali.formatter.wN;

    return Scaffold(
      backgroundColor: Colors.indigo[900],
      body: FutureBuilder<Map<String, dynamic>>(
        future: _configFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: Colors.white));
          }

          final config = snapshot.data!;
          final String city = config['city_name'] ?? "کاشان";
          final double lat = config['latitude'] ?? 33.9850;
          final double long = config['longitude'] ?? 51.4100;
          final String? bgUrl = config['backgroundUrl'];

          // محاسبه اوقات شرعی بر اساس تاریخ دقیق (realNow)
          final myCoordinates = Coordinates(lat, long);
          final params = CalculationMethod.tehran.getParameters();
          params.madhab = Madhab.shafi;

          // استفاده از DateComponents برای تاریخ دقیق امروز سرور
          final dateComponents =
              DateComponents(realNow.year, realNow.month, realNow.day);
          final prayerTimes =
              PrayerTimes(myCoordinates, dateComponents, params);

          final nextPrayer = prayerTimes.nextPrayer();

          return Stack(
            fit: StackFit.expand,
            children: [
              // 1. پس‌زمینه
              if (bgUrl != null)
                Image.network(bgUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (c, e, s) =>
                        Container(color: Colors.indigo[900]))
              else
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [Color(0xFF1A237E), Color(0xFF000000)],
                    ),
                  ),
                ),

              Container(color: Colors.black.withOpacity(0.4)),

              // 2. محتوا
              Column(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        // --- سمت راست: ساعت و تاریخ ---
                        Expanded(
                          flex: 4,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _currentTime,
                                style: const TextStyle(
                                    fontSize: 80,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    fontFamily: 'monospace'),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                "$dayName، $dateStr",
                                style: const TextStyle(
                                    fontSize: 30,
                                    color: Colors.amberAccent,
                                    fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 20),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 8),
                                decoration: BoxDecoration(
                                    border: Border.all(color: Colors.white54),
                                    borderRadius: BorderRadius.circular(20)),
                                child: Text(
                                  "اوقات شرعی به افق $city",
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 18),
                                ),
                              )
                            ],
                          ),
                        ),

                        // --- سمت چپ: لیست اذان ---
                        Expanded(
                          flex: 3,
                          child: Container(
                            margin: const EdgeInsets.all(24),
                            padding: const EdgeInsets.symmetric(
                                vertical: 24, horizontal: 16),
                            decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: Colors.white10)),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildPrayerRow("اذان صبح", prayerTimes.fajr,
                                    nextPrayer == Prayer.fajr),
                                _buildPrayerRow(
                                    "طلوع آفتاب",
                                    prayerTimes.sunrise,
                                    nextPrayer == Prayer.sunrise),
                                _buildPrayerRow("اذان ظهر", prayerTimes.dhuhr,
                                    nextPrayer == Prayer.dhuhr),
                                _buildPrayerRow(
                                    "غروب آفتاب",
                                    prayerTimes.maghrib,
                                    nextPrayer == Prayer.maghrib),
                                _buildPrayerRow(
                                    "اذان مغرب",
                                    prayerTimes.maghrib,
                                    nextPrayer == Prayer.maghrib),
                                _buildPrayerRow("نیمه شب", prayerTimes.isha,
                                    nextPrayer == Prayer.isha),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 3. منوی پایین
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
                            Icons.school, "آموزش", () => widget.onTabChange(3)),
                        _buildMenuButton(Icons.music_note, "موزیک",
                            () => widget.onTabChange(4)),
                        _buildMenuButton(Icons.info, "معرفی بیمارستان",
                            () => widget.onTabChange(5)),
                        _buildMenuButton(Icons.access_time_filled, "اوقات شرعی",
                            () => widget.onTabChange(6),
                            isActive: true),
                        _buildMenuButton(Icons.local_hospital, "امکانات",
                            () => widget.onTabChange(7)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPrayerRow(String label, DateTime time, bool isNext) {
    // اصلاح نمایش ساعت برای اینکه اگر تنظیمات تایم زون دستگاه غلط بود، ساعت درست را نشان دهد
    // ما باید اختلاف زمانی که محاسبه کردیم را روی زمان اذان هم اعمال نکنیم!
    // زمان اذان بر اساس تاریخ درست محاسبه شده، پس درسته.
    final timeStr = intl.DateFormat('HH:mm').format(time);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isNext ? Colors.amber : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 20,
                  color: isNext ? Colors.black : Colors.white,
                  fontWeight: FontWeight.bold)),
          Text(timeStr,
              style: TextStyle(
                  fontSize: 22,
                  color: isNext ? Colors.black : Colors.white,
                  fontWeight: FontWeight.bold)),
        ],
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
            return GestureDetector(
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                decoration: BoxDecoration(
                  color: isFocused ? Colors.amber : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon,
                        color: isFocused
                            ? Colors.black
                            : (isActive ? Colors.amber : Colors.white70),
                        size: 26),
                    const SizedBox(height: 4),
                    Text(label,
                        style: TextStyle(
                            color: isFocused
                                ? Colors.black
                                : (isActive ? Colors.amber : Colors.white70),
                            fontSize: 10)),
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
