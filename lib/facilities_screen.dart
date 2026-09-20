import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:hospital_tv_app/home_screen.dart'; // برای دسترسی به databaseUrl
import 'package:hospital_tv_app/food_menu_screen.dart'; // فایل جدید رو ایمپورت کن

// --- مدل داده ---
class ServiceItem {
  final String title;
  final String imageUrl;

  ServiceItem({required this.title, required this.imageUrl});

  factory ServiceItem.fromJson(Map<String, dynamic> json) {
    return ServiceItem(
      title: json['title'] ?? 'بدون عنوان',
      imageUrl: json['image_url'] ?? '',
    );
  }
}

class FacilitiesScreen extends StatefulWidget {
  final Function(int) onTabChange;

  const FacilitiesScreen({super.key, required this.onTabChange});

  @override
  State<FacilitiesScreen> createState() => _FacilitiesScreenState();
}

class _FacilitiesScreenState extends State<FacilitiesScreen> {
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

        List<ServiceItem> servicesList = [];
        if (data['facilities_list'] != null) {
          final List<dynamic> listJson = data['facilities_list'];
          servicesList =
              listJson.map((json) => ServiceItem.fromJson(json)).toList();
        }

        return {
          'services': servicesList,
          'bannerUrl': data['facilitiesBannerUrl'],
          'text': data['facilitiesText'] ?? "توضیحاتی ثبت نشده است."
        };
      } else {
        throw Exception('Failed to load data');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  // 👇👇 تابع اصلاح شده برای مدیریت کلیک 👇👇
  void _onServiceTap(ServiceItem item) {
    // برای اطمینان، عنوان را در کنسول چاپ می‌کنیم تا ببینیم چیست
    print("آیتم کلیک شده: ${item.title}");
    
    if (item.title.contains("غذا") || item.title.contains("منو")) {
      Navigator.push(
        context,
        MaterialPageRoute(
          // انتقال به صفحه مخصوص غذا
          builder: (context) => FoodMenuScreen(onTabChange: widget.onTabChange),
        ),
      );
    } else {
      // در غیر این صورت (برای بقیه آیتم‌ها)، عکس را بزرگ کن
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => FullScreenImagePage(item: item),
        ),
      );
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
            final List<ServiceItem> services = snapshot.data!['services'];
            final String? bannerUrl = snapshot.data!['bannerUrl'];
            final String text = snapshot.data!['text'];

            return Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      // 1. بنر بالای صفحه
                      SliverPadding(
                        padding: const EdgeInsets.all(16),
                        sliver: SliverToBoxAdapter(
                          child: AspectRatio(
                            aspectRatio: 1024 / 337,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: _buildImage(bannerUrl),
                            ),
                          ),
                        ),
                      ),

                      // 2. متن توضیحات
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverToBoxAdapter(
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("امکانات و خدمات",
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                            fontWeight: FontWeight.bold)),
                                const SizedBox(height: 10),
                                Text(text,
                                    style: const TextStyle(
                                        fontSize: 16, height: 1.8),
                                    textAlign: TextAlign.justify),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // 3. لیست عکس‌ها (گرید)
                      if (services.isNotEmpty)
                        SliverPadding(
                          padding: const EdgeInsets.all(16.0),
                          sliver: SliverGrid.builder(
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 220.0,
                              crossAxisSpacing: 16,
                              mainAxisSpacing: 16,
                              childAspectRatio: 0.85,
                            ),
                            itemCount: services.length,
                            itemBuilder: (context, index) {
                              return ServiceGridItem(
                                item: services[index],
                                // اتصال به تابع اصلاح شده
                                onTap: () => _onServiceTap(services[index]),
                                autofocus: (index == 0),
                              );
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
                          Icons.school, "آموزش", () => widget.onTabChange(3)),
                      _buildMenuButton(Icons.music_note, "موزیک",
                          () => widget.onTabChange(4)),
                      _buildMenuButton(
                          Icons.info, "معرفی", () => widget.onTabChange(5)),
                      _buildMenuButton(Icons.access_time, "اوقات شرعی",
                          () => widget.onTabChange(6)),
                      _buildMenuButton(Icons.local_hospital, "امکانات",
                          () => widget.onTabChange(7),
                          isActive: true),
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

  // --- ویجت دکمه منو ---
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
                    Text(label,
                        style: TextStyle(color: textColor, fontSize: 10)),
                  ],
                ),
              ),
            );
          }),
        );
      }),
    );
  }

  Widget _buildImage(String? url) {
    if (url == null || url.isEmpty) return Container(color: Colors.grey);
    return Image.network(url,
        fit: BoxFit.cover,
        errorBuilder: (c, e, s) =>
            Container(color: Colors.grey, child: const Icon(Icons.error)));
  }
}

// --- ویجت آیتم داخل لیست ---
class ServiceGridItem extends StatefulWidget {
  final ServiceItem item;
  final VoidCallback onTap;
  final bool autofocus;

  const ServiceGridItem(
      {super.key,
      required this.item,
      required this.onTap,
      this.autofocus = false});

  @override
  State<ServiceGridItem> createState() => _ServiceGridItemState();
}

class _ServiceGridItemState extends State<ServiceGridItem> {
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
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            widget.onTap();
            return null;
          })
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          transform: _isFocused
              ? (Matrix4.identity()..scale(1.05))
              : Matrix4.identity(),
          alignment: Alignment.center,
          child: Card(
            elevation: _isFocused ? 12 : 4,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: _isFocused
                    ? const BorderSide(color: Colors.amber, width: 2)
                    : BorderSide.none),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 4,
                  child: Hero(
                    tag: widget.item.imageUrl,
                    child: Image.network(
                      widget.item.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => Container(
                          color: Colors.grey[300],
                          child: const Icon(Icons.broken_image)),
                    ),
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Container(
                    color: _isFocused ? Colors.amber : Colors.white,
                    alignment: Alignment.center,
                    child: Text(
                      widget.item.title,
                      style: TextStyle(
                          color: _isFocused ? Colors.black : Colors.black87,
                          fontWeight: FontWeight.bold,
                          fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --- صفحه نمایش تمام صفحه (برای بقیه عکس‌ها) ---
class FullScreenImagePage extends StatelessWidget {
  final ServiceItem item;

  const FullScreenImagePage({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Center(
            child: Hero(
              tag: item.imageUrl,
              child: Image.network(
                item.imageUrl,
                fit: BoxFit.contain,
              ),
            ),
          ),
          Positioned(
            top: 40,
            left: 20,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 30),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Positioned(
            bottom: 40,
            right: 0,
            left: 0,
            child: Text(
              item.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold),
            ),
          )
        ],
      ),
    );
  }
}







