import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'dart:io';
import '../../data/datasources/downloader_api_client.dart';
import '../../domain/models/video_info.dart';
import '../../domain/models/download_task.dart';
import 'connection_provider.dart';

// Dio Provider
final dioProvider = Provider((ref) => Dio());

// API Client Provider - Ahora depende de connectionProvider
final apiClientProvider = Provider<DownloaderApiClient?>((ref) {
  final connection = ref.watch(connectionProvider);
  if (connection.baseUrl == null) return null;
  
  return DownloaderApiClient(
    ref.watch(dioProvider), 
    baseUrl: connection.baseUrl!,
  );
});

// State for analyzed video
final analyzedVideoProvider = StateProvider<VideoInfo?>((ref) => null);

// Downloads Notifier
class DownloadsNotifier extends StateNotifier<List<DownloadTask>> {
  final Ref _ref;

  DownloadsNotifier(this._ref) : super([]);

  Future<void> startDownload(VideoInfo video, VideoQuality quality) async {
    final apiClient = _ref.read(apiClientProvider);
    if (apiClient == null) return;

    final directory = await getApplicationDocumentsDirectory();
    
    // Saneamiento agresivo para Windows: 
    // 1. Solo letras, números y espacios.
    // 2. Limitar longitud a 40 caracteres para evitar errores de ruta larga.
    String safeTitle = video.title.replaceAll(RegExp(r'[^\w\s]'), '').trim();
    if (safeTitle.length > 40) {
      safeTitle = safeTitle.substring(0, 40);
    }
    
    final fileName = '${safeTitle}_${quality.quality}.${quality.extension}';
    // Usamos el separador de plataforma correcto
    final filePath = path.join(directory.path, fileName);

    final task = DownloadTask(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: video.title,
      thumbnail: video.thumbnail,
      filePath: filePath,
    );

    state = [...state, task];

    try {
      await apiClient.downloadVideo(
        videoUrl: video.originalUrl,
        itag: quality.itag,
        savePath: filePath,
        title: safeTitle,
        isAudio: quality.isAudio,
        onProgress: (progress) {
          state = [
            for (final t in state)
              if (t.id == task.id) t.copyWith(progress: progress) else t
          ];
        },
      );

      state = [
        for (final t in state)
          if (t.id == task.id) t.copyWith(progress: 1.0, isCompleted: true) else t
      ];
    } catch (e) {
      state = [
        for (final t in state)
          if (t.id == task.id) t.copyWith(isFailed: true, errorMessage: e.toString()) else t
      ];
    }
  }

  void removeTask(String id) {
    try {
      final task = state.firstWhere((t) => t.id == id);
      if (File(task.filePath).existsSync()) {
        File(task.filePath).deleteSync();
      }
      state = state.where((t) => t.id != id).toList();
    } catch (_) {}
  }
}

final downloadsProvider = StateNotifierProvider<DownloadsNotifier, List<DownloadTask>>((ref) {
  return DownloadsNotifier(ref);
});
