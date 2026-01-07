class Channel {
  final String name;
  final String iconPath;   // 👈 این آدرس کامل از db.json است (http://...)
  final String streamUrl;  

  const Channel({
    required this.name,
    required this.iconPath,
    required this.streamUrl,
  });

  // ⚠️ [جدید] این تابع، متن JSON را به آبجکت Channel تبدیل می‌کند
  factory Channel.fromJson(Map<String, dynamic> json) {
    return Channel(
      name: json['name'] as String,
      iconPath: json['iconPath'] as String,
      streamUrl: json['streamUrl'] as String,
    );
  }
}