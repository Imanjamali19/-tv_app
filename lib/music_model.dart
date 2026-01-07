class MusicTrack {
  final String title;
  final String artist;
  final String coverUrl; // آدرس URL عکس کاور
  final String audioUrl; // آدرس URL فایل MP3

  const MusicTrack({
    required this.title,
    required this.artist,
    required this.coverUrl,
    required this.audioUrl,
  });

  // ⚠️ [جدید] این تابع، متن JSON را به آبجکت MusicTrack تبدیل می‌کند
  factory MusicTrack.fromJson(Map<String, dynamic> json) {
    return MusicTrack(
      title: json['title'] as String,
      artist: json['artist'] as String,
      coverUrl: json['coverUrl'] as String,
      audioUrl: json['audioUrl'] as String,
    );
  }
}