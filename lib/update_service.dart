// سرویس بروزرسانی خودکار برنامه: نسخهٔ نصب‌شده را با نسخهٔ اعلام‌شده در دیتابیس
// مقایسه می‌کند، در صورت وجود نسخهٔ جدیدتر، APK را در پس‌زمینه دانلود کرده و
// صفحهٔ نصب اندروید را باز می‌کند.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import 'package:hospital_tv_app/home_screen.dart' show databaseUrl;

class UpdateService {
  UpdateService._();

  static bool _isBusy = false;

  /// بررسی می‌کند که آیا نسخهٔ جدیدی از برنامه در دیتابیس اعلام شده یا نه.
  /// اگر [context] داده شود، وضعیت دانلود با یک SnackBar کوچک نمایش داده می‌شود.
  static Future<void> checkForUpdate({BuildContext? context}) async {
    if (_isBusy) return;
    _isBusy = true;
    try {
      final response = await http
          .get(Uri.parse(databaseUrl))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return;

      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final Map<String, dynamic>? updateInfo = data['appUpdate'];
      if (updateInfo == null) return;

      final int latestVersionCode =
          int.tryParse('${updateInfo['latestVersionCode']}') ?? 0;
      final String apkUrl = (updateInfo['apkUrl'] ?? '') as String;
      if (latestVersionCode <= 0 || apkUrl.isEmpty) return;

      final packageInfo = await PackageInfo.fromPlatform();
      final int currentVersionCode =
          int.tryParse(packageInfo.buildNumber) ?? 0;

      if (latestVersionCode <= currentVersionCode) return;

      debugPrint(
          'Update available: $currentVersionCode -> $latestVersionCode');
      await _downloadAndInstall(apkUrl, context);
    } catch (e) {
      debugPrint('Update check failed: $e');
    } finally {
      _isBusy = false;
    }
  }

  static Future<void> _downloadAndInstall(
      String apkUrl, BuildContext? context) async {
    _showMessage(context, 'در حال دانلود بروزرسانی جدید برنامه...');

    final dir = await getTemporaryDirectory();
    final filePath = '${dir.path}/hospital_tv_update.apk';
    final file = File(filePath);

    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(apkUrl));
      final streamedResponse = await client.send(request);
      if (streamedResponse.statusCode != 200) {
        debugPrint('Update download failed: ${streamedResponse.statusCode}');
        return;
      }

      final sink = file.openWrite();
      await streamedResponse.stream.pipe(sink);
      await sink.close();
    } finally {
      client.close();
    }

    _showMessage(context, 'بروزرسانی دانلود شد؛ در حال نصب...');
    await OpenFilex.open(filePath);
  }

  static void _showMessage(BuildContext? context, String text) {
    if (context == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 3)),
    );
  }
}
