import 'dart:io';

class DownloadTask {
  final String id;
  final String title;
  final String thumbnail;
  final String filePath;
  final double progress;
  final bool isCompleted;
  final bool isFailed;
  final String? errorMessage;

  DownloadTask({
    required this.id,
    required this.title,
    required this.thumbnail,
    required this.filePath,
    this.progress = 0.0,
    this.isCompleted = false,
    this.isFailed = false,
    this.errorMessage,
  });

  DownloadTask copyWith({
    String? id,
    String? title,
    String? thumbnail,
    String? filePath,
    double? progress,
    bool? isCompleted,
    bool? isFailed,
    String? errorMessage,
  }) {
    return DownloadTask(
      id: id ?? this.id,
      title: title ?? this.title,
      thumbnail: thumbnail ?? this.thumbnail,
      filePath: filePath ?? this.filePath,
      progress: progress ?? this.progress,
      isCompleted: isCompleted ?? this.isCompleted,
      isFailed: isFailed ?? this.isFailed,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  bool get exists => File(filePath).existsSync();
}
