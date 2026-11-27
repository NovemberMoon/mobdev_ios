import 'package:flutter/foundation.dart';

import '../models/api_error.dart';
import '../services/api_service.dart';
import 'auth_controller.dart';

class ChannelsController extends ChangeNotifier {
  final ApiService _apiService;
  final AuthController _authController;

  int _boundSessionVersion = -1;
  bool _isDisposed = false;

  List<String> _channels = const [];
  bool _isLoading = false;
  bool _isRefreshing = false;
  ApiErrorType? _error;
  ApiErrorType? _refreshError;
  int _requestToken = 0;

  ChannelsController({
    required ApiService apiService,
    required AuthController authController,
  })  : _apiService = apiService,
        _authController = authController {
    _authController.addListener(_handleAuthChanged);
    _handleAuthChanged();
  }

  List<String> get channels => List<String>.unmodifiable(_channels);
  bool get isLoading => _isLoading;
  bool get isRefreshing => _isRefreshing;
  ApiErrorType? get error => _error;
  ApiErrorType? get refreshError => _refreshError;

  void clearRefreshError() {
    if (_refreshError == null) return;
    _refreshError = null;
    _safeNotify();
  }

  String ensureChannel(String rawName) {
    final trimmed = rawName.trim();
    final fullChannel =
        trimmed.endsWith('@channel') ? trimmed : '$trimmed@channel';

    if (!_channels.contains(fullChannel)) {
      _channels = [fullChannel, ..._channels];
      _error = null;
      _safeNotify();
    }
    return fullChannel;
  }

  Future<void> refreshChannels() => loadChannels(forceRefresh: true);

  Future<void> loadChannels({bool forceRefresh = false}) async {
    final session = _authController.session;
    if (session == null) return;
    if (!forceRefresh && (_isLoading || _channels.isNotEmpty)) return;
    if (forceRefresh && _isRefreshing) return;

    final sessionVersion = _authController.sessionVersion;
    final requestToken = ++_requestToken;

    if (_channels.isEmpty) {
      _isLoading = true;
      _error = null;
    } else {
      _isRefreshing = true;
    }
    _refreshError = null;
    _safeNotify();

    try {
      final loaded = await _apiService.getChannels(token: session.token);
      if (!_isCurrentRequest(sessionVersion, requestToken)) return;

      _channels = loaded.toSet().toList();
      _error = null;
    } catch (error) {
      if (!_isCurrentRequest(sessionVersion, requestToken)) return;

      if (error is ApiException && error.type == ApiErrorType.unauthorized) {
        await _authController.handleUnauthorized(sessionVersion);
        return;
      }

      final mapped = error is ApiException ? error.type : ApiErrorType.unknown;
      if (_channels.isEmpty) {
        _error = mapped;
      } else {
        _refreshError = mapped;
      }
    } finally {
      if (_isCurrentRequest(sessionVersion, requestToken)) {
        _isLoading = false;
        _isRefreshing = false;
        _safeNotify();
      }
    }
  }

  void _handleAuthChanged() {
    final session = _authController.session;
    final version = _authController.sessionVersion;

    if (session == null) {
      if (_boundSessionVersion != -1) {
        _boundSessionVersion = -1;
        _reset();
        _safeNotify();
      }
      return;
    }

    if (version == _boundSessionVersion) return;

    _boundSessionVersion = version;
    _reset();
    _safeNotify();
    loadChannels();
  }

  void _reset() {
    _requestToken++;
    _channels = const [];
    _isLoading = false;
    _isRefreshing = false;
    _error = null;
    _refreshError = null;
  }

  bool _isCurrentRequest(int sessionVersion, int requestToken) {
    return !_isDisposed &&
        _authController.session != null &&
        _authController.sessionVersion == sessionVersion &&
        _requestToken == requestToken;
  }

  void _safeNotify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _authController.removeListener(_handleAuthChanged);
    super.dispose();
  }
}
