import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'dart:ui'; // برای افکت شیشه‌ای
import 'package:hospital_tv_app/home_screen.dart'; // برای databaseUrl

// --- مدل داده ---
class DailyMenu {
  final String dayName;
  final String menuImageUrl;

  DailyMenu({required this.dayName, required this.menuImageUrl});

  factory DailyMenu.fromJson(Map<String, dynamic> json) {
    return DailyMenu(
      dayName: json['day_name'] ?? 'نامشخص',
      menuImageUrl: json['menu_image_url'] ?? '',
    );
  }
}

class FoodMenuScreen extends StatefulWidget {
  final Function(int) onTabChange;

  const FoodMenuScreen({super.key, required this.onTabChange});

  @override
  State<FoodMenuScreen> createState() => _FoodMenuScreenState();
}

class _FoodMenuScreenState extends State<FoodMenuScreen> {
  late Future<List<DailyMenu>> _menuFuture;
  final double bottomMenuHeight = 100.0;

  @override
  void initState() {
    super.initState();
    _menuFuture = _fetchMenuData();
  }

  Future<List<DailyMenu>> _fetchMenuData() async {
    try {
      final response = await http.get(Uri.parse(databaseUrl)).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data['food_menu'] != null) {
          final List<dynamic> menuList = data['food_menu'];
          return menuList.map((json) => DailyMenu.fromJson(json)).toList();
        }
        return [];
      } else {
        throw Exception('Failed to load menu data');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  void _openMenuImage(DailyMenu item) {
    if (item.menuImageUrl.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MenuImageViewer(item: item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // بدنه اصلی با تصویر پس‌زمینه
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. تصویر پس‌زمینه (ثابت یا از دیتابیس)
          Image.asset(
            'assets/images/food_bg.jpg', // ⚠️ نکته: یک عکس غذا یا رستوران در پوشه assets بگذار
            fit: BoxFit.cover,
            errorBuilder: (c,e,s) => Container(color: Colors.blueGrey[900]),
          ),
          
          // 2. لایه تار روی عکس (Blur)
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(color: Colors.black.withOpacity(0.6)),
          ),

          // 3. محتوای اصلی
          Column(
            children: [
              // --- هدر ---
              Padding(
                padding: const EdgeInsets.only(top: 40, bottom: 20),
                child: Column(
                  children: [
                    const Icon(Icons.restaurant_menu_rounded, size: 60, color: Colors.amber),
                    const SizedBox(height: 10),
                    Text(
                      "برنامه غذایی هفتگی بیمارستان",
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Colors.white, 
                        fontWeight: FontWeight.bold,
                        shadows: [const Shadow(blurRadius: 10, color: Colors.black, offset: Offset(0, 2))]
                      ),
                    ),
                  ],
                ),
              ),

              // --- لیست کارت‌ها (Horizontal) ---
              Expanded(
                child: FutureBuilder<List<DailyMenu>>(
                  future: _menuFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Colors.amber));
                    if (snapshot.hasError) return Center(child: Text('خطا در دریافت منو', style: const TextStyle(color: Colors.white)));
                    
                    final days = snapshot.data ?? [];
                    if (days.isEmpty) return const Center(child: Text('منویی یافت نشد', style: TextStyle(color: Colors.white)));

                    return Center(
                      child: SizedBox(
                        height: 350, // ارتفاع لیست کارت‌ها
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(horizontal: 40),
                          itemCount: days.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.only(left: 20),
                              child: DayMenuCard(
                                item: days[index],
                                onTap: () => _openMenuImage(days[index]),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),

              // --- منوی پایین (همان کدی که درست کردیم) ---
              Container(
                height: bottomMenuHeight,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.8), 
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
                    _buildMenuButton(Icons.info, "معرفی", () => widget.onTabChange(5)),
                    _buildMenuButton(Icons.access_time, "اوقات شرعی", () => widget.onTabChange(6)),
                    _buildMenuButton(Icons.local_hospital, "امکانات", () => widget.onTabChange(7)),
                    _buildMenuButton(Icons.restaurant, "غذا", () => widget.onTabChange(8), isActive: true),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ویجت دکمه منو (نسخه اصلاح شده)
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
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), 
                  decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)),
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
}

// --- ویجت کارت روز (طراحی خاص و شیشه‌ای) ---
class DayMenuCard extends StatefulWidget {
  final DailyMenu item;
  final VoidCallback onTap;

  const DayMenuCard({super.key, required this.item, required this.onTap});

  @override
  State<DayMenuCard> createState() => _DayMenuCardState();
}

class _DayMenuCardState extends State<DayMenuCard> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: FocusableActionDetector(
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
          duration: const Duration(milliseconds: 200),
          width: _isFocused ? 240 : 200, // بزرگ شدن عرض هنگام فوکوس
          margin: EdgeInsets.symmetric(vertical: _isFocused ? 0 : 20), // حرکت به بالا هنگام فوکوس
          decoration: BoxDecoration(
            color: _isFocused ? Colors.amber : Colors.white.withOpacity(0.15), // رنگ فوکوس vs شیشه‌ای
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _isFocused ? Colors.white : Colors.white30, width: 2),
            boxShadow: _isFocused 
              ? [BoxShadow(color: Colors.amber.withOpacity(0.6), blurRadius: 30, spreadRadius: 2)]
              : [],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // عکس بالای کارت (نمایشی از منو)
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.all(4.0),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16), bottom: Radius.circular(8)),
                    child: Hero(
                      tag: widget.item.menuImageUrl, // تگ برای انیمیشن
                      child: Image.network(
                        widget.item.menuImageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (c,e,s) => Container(
                          color: Colors.black26, 
                          child: const Icon(Icons.restaurant, color: Colors.white54, size: 40)
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // نام روز هفته
              Expanded(
                flex: 1,
                child: Container(
                  alignment: Alignment.center,
                  child: Text(
                    widget.item.dayName,
                    style: TextStyle(
                      fontSize: _isFocused ? 22 : 18, 
                      fontWeight: FontWeight.bold,
                      color: _isFocused ? Colors.black : Colors.white
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- صفحه نمایش عکس منو (تمام صفحه) ---
class MenuImageViewer extends StatelessWidget {
  final DailyMenu item;

  const MenuImageViewer({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        alignment: Alignment.center,
        children: [
          // قابلیت زوم روی عکس
          InteractiveViewer(
            panEnabled: true, 
            minScale: 0.5,
            maxScale: 4,
            child: Center(
              child: Hero(
                tag: item.menuImageUrl,
                child: Image.network(
                  item.menuImageUrl,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          
          // دکمه بستن
          Positioned(
            top: 40,
            left: 20,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 35),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          
          // عنوان روز
          Positioned(
            top: 40,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
              child: Text(
                "منوی ${item.dayName}",
                style: const TextStyle(color: Colors.amber, fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
} 