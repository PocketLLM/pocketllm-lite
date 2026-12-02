import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/constants/app_constants.dart';
import 'storage_service.dart';

class AppSecretService {
  static const String _tavilyKey = 'tavily_api_key_v1';
  static const String _searchPrefix = 'search_secret_v1_';
  static const String _bridgeTokenPrefix = 'bridge_token_v1_';
  final FlutterSecureStorage _storage;

  const AppSecretService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  Future<String?> readBridgeToken(String deviceId) =>
      _storage.read(key: '$_bridgeTokenPrefix$deviceId');

  Future<void> writeBridgeToken(String deviceId, String token) async {
    final normalized = token.trim();
    final key = '$_bridgeTokenPrefix$deviceId';
    if (normalized.isEmpty) {
      await _storage.delete(key: key);
    } else {
      await _storage.write(key: key, value: normalized);
    }
  }

  Future<void> deleteBridgeToken(String deviceId) =>
      _storage.delete(key: '$_bridgeTokenPrefix$deviceId');

  Future<String?> getTavilyApiKey() => _storage.read(key: _tavilyKey);

  Future<void> setTavilyApiKey(String value) async {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      await _storage.delete(key: _tavilyKey);
    } else {
      await _storage.write(key: _tavilyKey, value: normalized);
    }
  }

  /// Secure-storage slot for a web-search secret named after its environment
  /// variable (`BRAVE_SEARCH_API_KEY`). The Tavily key keeps its original
  /// slot so keys saved by earlier versions keep working.
  String _searchSlot(String envVar) =>
      envVar == 'TAVILY_API_KEY' ? _tavilyKey : '$_searchPrefix$envVar';

  Future<String?> readSearchSecret(String envVar) =>
      _storage.read(key: _searchSlot(envVar));

  /// Saves [value], or deletes the secret when it is blank.
  Future<void> writeSearchSecret(String envVar, String value) async {
    final normalized = value.trim();
    final slot = _searchSlot(envVar);
    if (normalized.isEmpty) {
      await _storage.delete(key: slot);
    } else {
      await _storage.write(key: slot, value: normalized);
    }
  }

  Future<void> migrateLegacySecrets(StorageService storage) async {
    final legacy = storage.getSetting(AppConstants.tavilyApiKeyKey);
    if (legacy is String && legacy.trim().isNotEmpty) {
      final existing = await getTavilyApiKey();
      if (existing == null || existing.isEmpty) {
        await setTavilyApiKey(legacy);
      }
    }
    await storage.deleteSetting(AppConstants.tavilyApiKeyKey);
  }
}
