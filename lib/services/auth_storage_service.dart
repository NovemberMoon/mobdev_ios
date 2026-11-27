import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/auth_session.dart';

class AuthStorageService {
  static const String _tokenKey = 'chat_auth_token';
  static const String _usernameKey = 'chat_auth_username';

  final FlutterSecureStorage _storage;

  AuthStorageService({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  Future<AuthSession?> readSession() async {
    try {
      final token = await _storage.read(key: _tokenKey);
      final username = await _storage.read(key: _usernameKey);

      if (token == null ||
          token.trim().isEmpty ||
          username == null ||
          username.trim().isEmpty) {
        return null;
      }

      return AuthSession(username: username.trim(), token: token.trim());
    } catch (_) {
      // Если ключи шифрования ОС повреждены после сброса, сбрасываем восстановление сессии.
      return null;
    }
  }

  Future<void> saveSession(AuthSession session) async {
    await _storage.write(key: _tokenKey, value: session.token);
    await _storage.write(key: _usernameKey, value: session.username);
  }

  Future<void> clearSession() async {
    try {
      await _storage.delete(key: _tokenKey);
      await _storage.delete(key: _usernameKey);
    } catch (_) {
      // Выход из аккаунта должен завершаться даже при ошибке хранилища.
    }
  }
}
