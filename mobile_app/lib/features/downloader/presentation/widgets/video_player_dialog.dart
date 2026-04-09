import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'dart:io';

class VideoPlayerDialog extends StatefulWidget {
  final String filePath;
  final String title;

  const VideoPlayerDialog({super.key, required this.filePath, required this.title});

  @override
  State<VideoPlayerDialog> createState() => _VideoPlayerDialogState();
}

class _VideoPlayerDialogState extends State<VideoPlayerDialog> {
  // El "Player" es el motor de reproducción
  late final Player player = Player();
  // El "VideoController" es el encargado de renderizar el video en Flutter
  late final VideoController controller = VideoController(player);

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    final file = File(widget.filePath);
    if (!file.existsSync()) {
      setState(() => _errorMessage = 'El archivo de video no existe en el disco.');
      return;
    }

    try {
      // Abrimos el archivo directamente con media_kit
      await player.open(Media(file.path));
      setState(() {});
    } catch (e) {
      setState(() => _errorMessage = 'Error al inicializar el reproductor pro: $e');
    }
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: Text(widget.title, style: const TextStyle(color: Colors.white)),
          leading: IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Center(
          child: _errorMessage != null
              ? Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
                )
              : Video(
                  controller: controller,
                  fill: Colors.black,
                ),
        ),
      ),
    );
  }
}
