import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SecureAuthStorage extends LocalStorage implements GotrueAsyncStorage {
  const SecureAuthStorage(this._storage, this._sessionStorageKey);

  final FlutterSecureStorage _storage;
  final String _sessionStorageKey;

  @override
  Future<void> initialize() async {
    WidgetsFlutterBinding.ensureInitialized();
  }

  @override
  Future<bool> hasAccessToken() async =>
      await _storage.read(key: _sessionStorageKey) != null;

  @override
  Future<String?> accessToken() => _storage.read(key: _sessionStorageKey);

  @override
  Future<void> removePersistedSession() =>
      _storage.delete(key: _sessionStorageKey);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _storage.write(key: _sessionStorageKey, value: persistSessionString);

  @override
  Future<String?> getItem({required String key}) =>
      _storage.read(key: 'sthavya.pkce.$key');

  @override
  Future<void> removeItem({required String key}) =>
      _storage.delete(key: 'sthavya.pkce.$key');

  @override
  Future<void> setItem({required String key, required String value}) =>
      _storage.write(key: 'sthavya.pkce.$key', value: value);
}
