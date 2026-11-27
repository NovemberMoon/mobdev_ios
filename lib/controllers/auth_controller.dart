import 'package:flutter/foundation.dart';

import '../models/api_error.dart';
import '../models/auth_session.dart';
import '../services/api_service.dart';
import '../services/auth_storage_service.dart';
import '../services/draft_storage_service.dart';

class AuthController extends ChangeNotifier {
  final ApiService _apiService;
  final AuthStorageService _authStorage;
  final DraftStorageService _draftStorage;

  AuthSession? _session;
  int _sessionVersion = 0;
  bool _isInitializing = true;
  bool _isLoggingIn = false;
  ApiErrorType? _loginError;
  bool _hasEmptyFieldsError = false;
  bool _sessionExpired = false;
  bool _isDisposed = false;

  AuthController({
    required ApiService apiService,
    required AuthStorageService authStorage,
    required DraftStorageService draftStorage,
  })  : _apiService = apiService,
        _authStorage = authStorage,
        _draftStorage = draftStorage;

  AuthSession? get session => _session;
  int get sessionVersion => _sessionVersion;
  bool get isAuthenticated => _session != null;
  bool get isInitializing => _isInitializing;
  bool get isLoggingIn => _isLoggingIn;
  ApiErrorType? get loginError => _loginError;
  bool get hasEmptyFieldsError => _hasEmptyFieldsError;
  bool get sessionExpired => _sessionExpired;

  Future<void> restoreSession() async {
    final savedSession = await _authStorage.readSession();
    if (_isDisposed) return;

    if (savedSession != null) {
      _session = savedSession;
      _sessionVersion++;
    }

    _isInitializing = false;
    _safeNotify();
  }

  void clearLoginFeedback() {
    if (_loginError == null && !_hasEmptyFieldsError && !_sessionExpired) {
      return;
    }
    _loginError = null;
    _hasEmptyFieldsError = false;
    _sessionExpired = false;
    _safeNotify();
  }

  Future<({String? password, ApiErrorType? error})> registerUser(
    String username,
  ) async {
    final cleanUsername = username.trim();
    if (cleanUsername.isEmpty) {
      return (password: null, error: ApiErrorType.unknown);
    }

    try {
      final password = await _apiService.register(username: cleanUsername);
      return (password: password, error: null);
    } on ApiException catch (error) {
      return (password: null, error: error.type);
    } catch (_) {
      return (password: null, error: ApiErrorType.unknown);
    }
  }

  Future<bool> login({
    required String username,
    required String password,
  }) async {
    if (_isLoggingIn) return false;

    final cleanUsername = username.trim();
    if (cleanUsername.isEmpty || password.isEmpty) {
      _hasEmptyFieldsError = true;
      _loginError = null;
      _sessionExpired = false;
      _safeNotify();
      return false;
    }

    _isLoggingIn = true;
    _hasEmptyFieldsError = false;
    _loginError = null;
    _sessionExpired = false;
    _safeNotify();

    try {
      final token = await _apiService.login(
        username: cleanUsername,
        password: password,
      );

      final newSession = AuthSession(username: cleanUsername, token: token);
      await _authStorage.saveSession(newSession);
      if (_isDisposed) return false;

      _session = newSession;
      _sessionVersion++;
      _isLoggingIn = false;
      _safeNotify();
      return true;
    } on ApiException catch (error) {
      _loginError = error.type;
      _isLoggingIn = false;
      _safeNotify();
      return false;
    } catch (_) {
      _loginError = ApiErrorType.unknown;
      _isLoggingIn = false;
      _safeNotify();
      return false;
    }
  }

  Future<void> logout() async {
    final activeSession = _session;
    if (activeSession == null) return;

    // Сбрасываем сессию до await, чтобы незавершённые запросы сразу отбросились.
    _sessionVersion++;
    _session = null;
    _loginError = null;
    _hasEmptyFieldsError = false;
    _sessionExpired = false;
    _safeNotify();

    await _authStorage.clearSession();
    await _draftStorage.clearUserDrafts(activeSession.username);
    await _apiService.logout(token: activeSession.token);
  }

  Future<void> handleUnauthorized(int failedSessionVersion) async {
    if (_session == null || _sessionVersion != failedSessionVersion) return;

    _sessionVersion++;
    _session = null;
    _loginError = null;
    _hasEmptyFieldsError = false;
    _sessionExpired = true;
    _safeNotify();

    await _authStorage.clearSession();
  }

  void _safeNotify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
