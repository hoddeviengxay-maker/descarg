import 'package:dio/dio.dart';
import '../../domain/models/video_info.dart';

class DownloaderApiClient {
  final Dio _dio;
  final String baseUrl; // Ya no es una constante estática fija

  DownloaderApiClient(this._dio, {required this.baseUrl});

  Future<VideoInfo> analyzeUrl(String url) async {
    try {
      final response = await _dio.post('$baseUrl/analyze', data: {'url': url});
      return VideoInfo.fromJson(response.data, url);
    } catch (e) {
      throw Exception('Error al analizar la URL: $e');
    }
  }

  Future<void> downloadVideo({
    required String videoUrl,
    required String itag,
    required String savePath,
    required String title,
    bool isAudio = false,
    required Function(double) onProgress,
  }) async {
    try {
      await _dio.download(
        '$baseUrl/download',
        savePath,
        queryParameters: {
          'videoUrl': videoUrl, 
          'itag': itag, 
          'title': title,
          'type': isAudio ? 'audio' : 'video'
        },
        onReceiveProgress: (received, total) {
          if (total != -1) {
            onProgress(received / total);
          }
        },
      );
    } catch (e) {
      throw Exception('Error al descargar el video: $e');
    }
  }
}
