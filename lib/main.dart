import 'package:flutter/material.dart';
import 'package:hospital_tv_app/splash_screen.dart';
// ⚠️ [جدید] ایمپورت media_kit
import 'package:media_kit/media_kit.dart';
void main() {
WidgetsFlutterBinding.ensureInitialized();
  
  // ⚠️ [اصلاح شد]
  // این تابع هیچ پارامتری نمی‌گیرد
  MediaKit.ensureInitialized();
  runApp(const MyApp());
}

// تعریف رنگ‌های سفارشی شما
const Color primaryColor = Color(0xFF21BCFF); // آبی
const Color secondaryColor = Color(0xFF31D492); // سبزآbi
const Color darkBgColor =
    Color(0xFF0D47A1); // رنگ پس‌زمینه تیره برای منوی پایین

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hospital TV',
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: Colors.grey[200],

        primaryColor: primaryColor,
        colorScheme: ColorScheme.light(
          primary: primaryColor,
          secondary: secondaryColor,
        ),

        // تم منوی پایین (BottomNavigationBar)
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: darkBgColor, // پس‌زمینه نوار منو
          selectedItemColor: primaryColor, // رنگ آیتم انتخاب شده
          unselectedItemColor: Colors.white70, // رنگ آیتم‌های غیرفعال
          selectedLabelStyle:
              TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          unselectedLabelStyle: TextStyle(fontSize: 11),
          type: BottomNavigationBarType.fixed,
        ),

        focusColor: primaryColor.withOpacity(0.3),
        highlightColor: secondaryColor.withOpacity(0.2),
      ),
      debugShowCheckedModeBanner: false,
      home: const SplashScreen(), // شروع با صفحه لودینگ
    );
  }
}
