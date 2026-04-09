import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nsd/nsd.dart' as nsd;
import 'dart:async';

class AppConnectionState {
  final String? baseUrl;
  final bool isSearching;
  final bool isManual;
  final String? error;

  const AppConnectionState({
    this.baseUrl,
    this.isSearching = false,
    this.isManual = false,
    this.error,
  });

  AppConnectionState copyWith({
    String? baseUrl,
    bool? isSearching,
    bool? isManual,
    String? error,
  }) {
    return AppConnectionState(
      baseUrl: baseUrl ?? this.baseUrl,
      isSearching: isSearching ?? this.isSearching,
      isManual: isManual ?? this.isManual,
      error: error ?? this.error,
    );
  }
}

class ConnectionNotifier extends StateNotifier<AppConnectionState> {
  ConnectionNotifier() : super(const AppConnectionState(isSearching: true)) {
    init();
  }

  static const String _serviceType = '_antigravity._tcp'; // Tipo de servicio estándar
  static const String _manualIpKey = 'manual_ip';

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final manualIp = prefs.getString(_manualIpKey);

    if (manualIp != null) {
      state = state.copyWith(
        baseUrl: manualIp,
        isSearching: false,
        isManual: true,
      );
    } else {
      startDiscovery();
    }
  }

  Future<void> startDiscovery() async {
    state = state.copyWith(isSearching: true, error: null, baseUrl: null);
    
    try {
      final discovery = await nsd.startDiscovery(_serviceType, ipLookupType: nsd.IpLookupType.v4);
      
      final timer = Timer(const Duration(seconds: 10), () {
        if (state.baseUrl == null) {
          nsd.stopDiscovery(discovery);
          state = state.copyWith(
            isSearching: false, 
            error: 'No se encontró el servidor automáticamente.'
          );
        }
      });

      discovery.addServiceListener((service, status) {
        if (status == nsd.ServiceStatus.found && service.name == 'AntigravityDownloader') {
          final host = service.addresses?.first.address ?? 'localhost';
          final port = service.port ?? 3000;
          final url = 'http://$host:$port';
          
          state = state.copyWith(baseUrl: url, isSearching: false);
          nsd.stopDiscovery(discovery);
          timer.cancel();
        }
      });
    } catch (e) {
      state = state.copyWith(isSearching: false, error: 'Error en descubrimiento: $e');
    }
  }

  Future<void> setManualIp(String ip) async {
    final url = ip.startsWith('http') ? ip : 'http://$ip';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_manualIpKey, url);
    
    state = state.copyWith(baseUrl: url, isSearching: false, isManual: true);
  }

  Future<void> clearManualIp() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_manualIpKey);
    state = state.copyWith(baseUrl: null, isManual: false);
    startDiscovery();
  }
}

final connectionProvider = StateNotifierProvider<ConnectionNotifier, AppConnectionState>((ref) {
  return ConnectionNotifier();
});
