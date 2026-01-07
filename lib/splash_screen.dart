import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hospital_tv_app/home_screen.dart'; // فایل صفحه اصلی

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin { 
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    _animationController.forward();

    Timer(const Duration(seconds: 4), () { 
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose(); 
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // پس‌زمینه از تم اصلی خوانده می‌شود (Colors.grey[200])
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // ۱. انیمیشن لوگو
            FadeTransition(
              opacity: _fadeAnimation,
              child: Image.asset(
                'images/LOG2O Qr.png', // ⚠️ لوگوی شما
                width: 200, 
              ),
            ),
            const SizedBox(height: 30),

            // ۲. لودینگ
            // به صورت خودکار رنگ آبی (primaryColor) را از تم می‌گیرد
            const CircularProgressIndicator(), 
            const SizedBox(height: 10),
            Text(
              '...در حال بارگذاری',
              // رنگ متن هم از تم خوانده می‌شود
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}