import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/video_info.dart';
import '../providers/downloader_providers.dart';

class VideoPreviewCard extends ConsumerWidget {
  final VideoInfo video;

  const VideoPreviewCard({super.key, required this.video});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CachedNetworkImage(
            imageUrl: video.thumbnail,
            height: 200,
            width: double.infinity,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(color: Colors.grey[900]),
            errorWidget: (context, url, error) => const Icon(Icons.error),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  video.title,
                  style: Theme.of(context).textTheme.titleLarge,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  'Autor: ${video.author} • ${video.duration}s',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                const SizedBox(height: 12),
                
                // Sección de Video
                if (video.formats.any((f) => !f.isAudio)) ...[
                  Text(
                    'Video',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.blue),
                  ),
                  const SizedBox(height: 8),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: video.formats.where((f) => !f.isAudio).length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final quality = video.formats.where((f) => !f.isAudio).toList()[index];
                      return _QualityItem(
                        quality: quality,
                        onDownload: () {
                          ref.read(downloadsProvider.notifier).startDownload(video, quality);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Descarga de video iniciada...')),
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                // Sección de Audio
                if (video.formats.any((f) => f.isAudio)) ...[
                  Text(
                    'Solo Audio (MP3)',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.orange),
                  ),
                  const SizedBox(height: 8),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: video.formats.where((f) => f.isAudio).length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final quality = video.formats.where((f) => f.isAudio).toList()[index];
                      return _QualityItem(
                        quality: quality,
                        isAudio: true,
                        onDownload: () {
                          ref.read(downloadsProvider.notifier).startDownload(video, quality);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Descarga de MP3 iniciada...')),
                          );
                        },
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QualityItem extends StatelessWidget {
  final VideoQuality quality;
  final VoidCallback onDownload;
  final bool isAudio;

  const _QualityItem({
    required this.quality, 
    required this.onDownload,
    this.isAudio = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isAudio ? Colors.orange.withOpacity(0.1) : Colors.blueGrey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            isAudio ? Icons.audiotrack : Icons.hd_outlined, 
            size: 20, 
            color: isAudio ? Colors.orange : Colors.blue,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAudio ? 'Calidad: ${quality.quality}' : 'Resolución: ${quality.quality}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  '${quality.sizeString} • ${quality.extension.toUpperCase()}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.download, color: isAudio ? Colors.orange : Colors.blue),
            onPressed: onDownload,
          ),
        ],
      ),
    );
  }
}
