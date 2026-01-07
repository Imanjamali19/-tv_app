class Movie {
  // ⚠️ [اصلاح شد] فیلد ID را از نوع int اضافه کردیم
  final int id; 
  final String title;
  final String coverUrl;
  final String videoUrl;
  final String category;

  const Movie({
    required this.id, // 👈 [جدید]
    required this.title,
    required this.coverUrl,
    required this.videoUrl,
    required this.category,
  });

  // ⚠️ [جدید] این تابع جادویی، متن JSON را به آبجکت Movie تبدیل می‌کند
  factory Movie.fromJson(Map<String, dynamic> json) {
    return Movie(
      id: json['id'] as int,
      title: json['title'] as String,
      coverUrl: json['coverUrl'] as String,
      videoUrl: json['videoUrl'] as String,
      category: json['category'] as String,
    );
  }
}