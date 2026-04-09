import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/downloader_providers.dart';
import '../providers/connection_provider.dart';
import '../widgets/video_preview_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _ipController = TextEditingController();
  bool _isLoading = false;

  Future<void> _analyze() async {
    if (_urlController.text.isEmpty) return;

    setState(() => _isLoading = true);
    try {
      final apiClient = ref.read(apiClientProvider);
      if (apiClient == null) throw Exception('No hay conexión con el servidor.');

      final videoInfo = await apiClient.analyzeUrl(_urlController.text);
      ref.read(analyzedVideoProvider.notifier).state = videoInfo;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Configuración de Red'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Ingresa la IP o URL del servidor manualmente (ej: 192.168.1.50:3000):'),
            const SizedBox(height: 16),
            TextField(
              controller: _ipController,
              decoration: const InputDecoration(
                hintText: 'http://localhost:3000',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              ref.read(connectionProvider.notifier).clearManualIp();
              Navigator.pop(context);
            },
            child: const Text('Auto-descubrimiento'),
          ),
          ElevatedButton(
            onPressed: () {
              if (_ipController.text.isNotEmpty) {
                ref.read(connectionProvider.notifier).setManualIp(_ipController.text);
                Navigator.pop(context);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final videoInfo = ref.watch(analyzedVideoProvider);
    final connection = ref.watch(connectionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Antigravity Downloader'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showSettings,
          )
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ConnectionStatusBanner(connection: connection),
                const SizedBox(height: 16),
                const _LegalDisclaimer(),
                const SizedBox(height: 24),
                TextField(
                  controller: _urlController,
                  decoration: InputDecoration(
                    hintText: 'Pega la URL del video aquí',
                    prefixIcon: const Icon(Icons.link),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => _urlController.clear(),
                    ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true,
                  ),
                  onSubmitted: (_) => _analyze(),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: (_isLoading || connection.baseUrl == null) ? null : _analyze,
                  icon: _isLoading 
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.search),
                  label: const Text('Analizar Video'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                if (videoInfo != null) ...[
                  const SizedBox(height: 32),
                  VideoPreviewCard(video: videoInfo),
                ],
              ],
            ),
          ),
          if (connection.isSearching)
            Container(
              color: Colors.black87,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 24),
                    const Text('Buscando servidor en la red local...'),
                    const SizedBox(height: 32),
                    TextButton(
                      onPressed: _showSettings,
                      child: const Text('Configurar IP manualmente'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ConnectionStatusBanner extends StatelessWidget {
  final AppConnectionState connection;

  const _ConnectionStatusBanner({required this.connection});

  @override
  Widget build(BuildContext context) {
    if (connection.baseUrl == null && !connection.isSearching) {
      return Container(
        padding: const EdgeInsets.all(8),
        color: Colors.red.withOpacity(0.1),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 16),
            const SizedBox(width: 8),
            const Expanded(child: Text('Servidor no encontrado.', style: TextStyle(color: Colors.red, fontSize: 12))),
            TextButton(onPressed: () {}, child: const Text('Reintentar', style: TextStyle(fontSize: 12))),
          ],
        ),
      );
    }

    if (connection.baseUrl != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.green, size: 12),
            const SizedBox(width: 6),
            Text(
              'Conectado a: ${connection.baseUrl}',
              style: const TextStyle(color: Colors.green, fontSize: 10),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _LegalDisclaimer extends StatelessWidget {
  const _LegalDisclaimer();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.withOpacity(0.5)),
      ),
      child: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.amber),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Aviso Legal: El usuario es responsable del uso de este sistema. Solo descargar contenido propio o permitido.',
              style: TextStyle(fontSize: 12, color: Colors.amber),
            ),
          ),
        ],
      ),
    );
  }
}
