import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:io';
import '../../domain/models/download_task.dart';
import '../providers/downloader_providers.dart';
import '../widgets/video_player_dialog.dart';

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloads = ref.watch(downloadsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Descargas'),
      ),
      body: downloads.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.download_done_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No hay descargas aún', style: TextStyle(color: Colors.grey)),
                ],
              ),
            )
          : ListView.builder(
              itemCount: downloads.length,
              itemBuilder: (context, index) {
                final task = downloads[index];
                return _DownloadItem(task: task);
              },
            ),
    );
  }
}

class _DownloadItem extends ConsumerWidget {
  final DownloadTask task;

  const _DownloadItem({required this.task});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Image.network(task.thumbnail, width: 60, height: 60, fit: BoxFit.cover),
      ),
      title: Text(task.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          if (!task.isCompleted && !task.isFailed)
            LinearProgressIndicator(value: task.progress),
          if (task.isCompleted)
            const Text('Completado', style: TextStyle(color: Colors.green, fontSize: 12)),
          if (task.isFailed)
            Text(
              task.errorMessage ?? 'Error en descarga', 
              style: const TextStyle(color: Colors.red, fontSize: 10),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (task.isCompleted)
            IconButton(
              icon: const Icon(Icons.play_arrow, color: Colors.green),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (_) => VideoPlayerDialog(filePath: task.filePath, title: task.title),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => ref.read(downloadsProvider.notifier).removeTask(task.id),
          ),
        ],
      ),
    );
  }
}
