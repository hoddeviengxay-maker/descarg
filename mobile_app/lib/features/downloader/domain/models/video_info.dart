class VideoInfo {
  final String title;
  final String thumbnail;
  final int duration;
  final String author;
  final List<VideoQuality> formats;
  final String originalUrl; // Añadido

  VideoInfo({
    required this.title,
    required this.thumbnail,
    required this.duration,
    required this.author,
    required this.formats,
    required this.originalUrl,
  });

  factory VideoInfo.fromJson(Map<String, dynamic> json, String url) {
    return VideoInfo(
      title: json['title'] ?? 'Unknown',
      thumbnail: json['thumbnail'] ?? '',
      duration: (json['duration'] as num?)?.toInt() ?? 0,
      author: json['author'] ?? 'Unknown',
      originalUrl: url,
      formats: (json['formats'] as List)
          .map((f) => VideoQuality.fromJson(f))
          .toList(),
    );
  }
}

class VideoQuality {
  final String quality;
  final String extension;
  final int? size;
  final String url;
  final String itag; // Cambiado a String

  VideoQuality({
    required this.quality,
    required this.extension,
    this.size,
    required this.url,
    required this.itag,
  });

  factory VideoQuality.fromJson(Map<String, dynamic> json) {
    return VideoQuality(
      quality: json['quality'] ?? 'Unknown',
      extension: json['extension'] ?? 'mp4',
      size: (json['size'] as num?)?.toInt(),
      url: json['url'] ?? '',
      itag: json['itag']?.toString() ?? '',
    );
  }

  bool get isAudio => extension == 'mp3' || itag == 'bestaudio';

  String get sizeString {
    if (size == null) return 'Unknown size';
    final mb = size! / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}
