import 'package:flutter/foundation.dart';

import '../models/api_error.dart';
import '../models/chat_message.dart';
import '../services/api_service.dart';
import 'auth_controller.dart';

class ChatController extends ChangeNotifier {
  final ApiService _apiService;
  final AuthController _authController;

  int _boundSessionVersion = -1;
  bool _isDisposed = false;

  String? _selectedChannel;
  List<ChatMessage> _messages = const [];
  bool _isLoading = false;
  bool _isRefreshing = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  ApiErrorType? _error;
  ApiErrorType? _refreshError;
  ApiErrorType? _loadMoreError;
  int _requestToken = 0;

  String? _openedImageLink;
  final Map<String, double> _scrollOffsets = {};

  ChatController({
    required ApiService apiService,
    required AuthController authController,
  })  : _apiService = apiService,
        _authController = authController {
    _authController.addListener(_handleAuthChanged);
    _handleAuthChanged();
  }

  String? get selectedChannel => _selectedChannel;
  List<ChatMessage> get messages => List<ChatMessage>.unmodifiable(_messages);
  Set<String> get syncedServerIds => {
        for (final message in _messages)
          if (message.serverId != null) message.serverId!,
      };
  bool get isLoading => _isLoading;
  bool get isRefreshing => _isRefreshing;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  ApiErrorType? get error => _error;
  ApiErrorType? get refreshError => _refreshError;
  ApiErrorType? get loadMoreError => _loadMoreError;
  String? get openedImageLink => _openedImageLink;

  String thumbnailUrl(String link) => _apiService.thumbnailUrl(link);
  String fullImageUrl(String link) => _apiService.fullImageUrl(link);
  double scrollOffsetFor(String channel) => _scrollOffsets[channel] ?? 0.0;

  void saveScrollOffset(String channel, double offset) {
    _scrollOffsets[channel] = offset < 0 ? 0.0 : offset;
  }

  void openImage(String link) {
    if (link.isEmpty) return;
    _openedImageLink = link;
    _safeNotify();
  }

  void closeImage() {
    if (_openedImageLink == null) return;
    _openedImageLink = null;
    _safeNotify();
  }

  void clearRefreshError() {
    if (_refreshError == null) return;
    _refreshError = null;
    _safeNotify();
  }

  Future<void> retryLoadMessages() async {
    final channel = _selectedChannel;
    if (channel != null) {
      await selectChannel(channel, forceReload: true);
    }
  }

  Future<void> selectChannel(String channel, {bool forceReload = false}) async {
    final session = _authController.session;
    if (session == null) return;
    if (!forceReload && _selectedChannel == channel && _error == null) {
      return;
    }

    final sessionVersion = _authController.sessionVersion;
    final requestToken = ++_requestToken;

    _selectedChannel = channel;
    _scrollOffsets.remove(channel);
    _openedImageLink = null;
    _messages = const [];
    _error = null;
    _refreshError = null;
    _loadMoreError = null;
    _hasMore = true;
    _isLoading = true;
    _isRefreshing = false;
    _isLoadingMore = false;
    _safeNotify();

    try {
      final loaded = await _apiService.getMessages(
        channel: channel,
        token: session.token,
        limit: ApiService.defaultPageSize,
      );
      if (!_isActiveRequest(sessionVersion, channel, requestToken)) return;

      _messages = _mergeMessages(loaded, const []);
      _hasMore = loaded.length >= ApiService.defaultPageSize;
    } catch (error) {
      if (!_isActiveRequest(sessionVersion, channel, requestToken)) return;
      _error = await _classifyError(error, sessionVersion);
    } finally {
      if (_isActiveRequest(sessionVersion, channel, requestToken)) {
        _isLoading = false;
        _safeNotify();
      }
    }
  }

  Future<void> refreshMessages({bool silent = false}) async {
    final channel = _selectedChannel;
    final session = _authController.session;
    if (channel == null || session == null || _isRefreshing) return;

    if (_messages.isEmpty && !_isLoading && !silent) {
      await retryLoadMessages();
      return;
    }

    final sessionVersion = _authController.sessionVersion;
    final requestToken = _requestToken;

    if (!silent) {
      _isRefreshing = true;
      _refreshError = null;
      _safeNotify();
    }

    try {
      final latest = await _apiService.getMessages(
        channel: channel,
        token: session.token,
        limit: ApiService.defaultPageSize,
      );
      if (!_isActiveRequest(sessionVersion, channel, requestToken)) return;

      _messages = _mergeMessages(latest, _messages);
      _error = null;
    } catch (error) {
      if (!_isActiveRequest(sessionVersion, channel, requestToken)) return;
      final classified = await _classifyError(error, sessionVersion);
      if (!silent) _refreshError = classified;
    } finally {
      if (_isActiveRequest(sessionVersion, channel, requestToken)) {
        _isRefreshing = false;
        _safeNotify();
      }
    }
  }

  Future<void> loadMoreMessages() async {
    final channel = _selectedChannel;
    final session = _authController.session;
    if (channel == null || session == null) return;
    if (_isLoading || _isLoadingMore || !_hasMore) return;

    final oldestId = _oldestServerId();
    if (oldestId == null) {
      _hasMore = false;
      _safeNotify();
      return;
    }

    final sessionVersion = _authController.sessionVersion;
    final requestToken = _requestToken;

    _isLoadingMore = true;
    _loadMoreError = null;
    _safeNotify();

    try {
      final older = await _apiService.getMessages(
        channel: channel,
        token: session.token,
        lastKnownId: oldestId,
        limit: ApiService.defaultPageSize,
      );
      if (!_isActiveRequest(sessionVersion, channel, requestToken)) return;

      final merged = _mergeMessages(older, _messages);
      final addedCount = merged.length - _messages.length;
      _messages = merged;

      if (older.length < ApiService.defaultPageSize || addedCount == 0) {
        _hasMore = false;
      }
    } catch (error) {
      if (!_isActiveRequest(sessionVersion, channel, requestToken)) return;
      _loadMoreError = await _classifyError(error, sessionVersion);
    } finally {
      if (_isActiveRequest(sessionVersion, channel, requestToken)) {
        _isLoadingMore = false;
        _safeNotify();
      }
    }
  }

  void closeSelectedChannel() {
    if (_selectedChannel == null) return;
    _requestToken++;
    _selectedChannel = null;
    _openedImageLink = null;
    _messages = const [];
    _error = null;
    _refreshError = null;
    _loadMoreError = null;
    _isLoading = false;
    _isRefreshing = false;
    _isLoadingMore = false;
    _hasMore = true;
    _safeNotify();
  }

  Future<ApiErrorType?> _classifyError(Object error, int sessionVersion) async {
    if (error is ApiException) {
      if (error.type == ApiErrorType.unauthorized) {
        await _authController.handleUnauthorized(sessionVersion);
        return null;
      }
      return error.type;
    }
    return ApiErrorType.unknown;
  }

  List<ChatMessage> _mergeMessages(
    List<ChatMessage> incoming,
    List<ChatMessage> existing,
  ) {
    final byKey = <String, ChatMessage>{
      for (final message in existing)
        (message.serverId ?? message.localKey): message,
      for (final message in incoming)
        (message.serverId ?? message.localKey): message,
    };

    return byKey.values.toList()..sort(_compareNewestFirst);
  }

  int _compareNewestFirst(ChatMessage a, ChatMessage b) {
    final idA = a.serverId == null ? null : int.tryParse(a.serverId!);
    final idB = b.serverId == null ? null : int.tryParse(b.serverId!);
    if (idA != null && idB != null) return idB.compareTo(idA);

    final timeA = a.time?.millisecondsSinceEpoch ?? 0;
    final timeB = b.time?.millisecondsSinceEpoch ?? 0;
    return timeB.compareTo(timeA);
  }

  String? _oldestServerId() {
    for (var i = _messages.length - 1; i >= 0; i--) {
      final id = _messages[i].serverId;
      if (id != null && id.isNotEmpty) return id;
    }
    return null;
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
  }

  void _reset() {
    _requestToken++;
    _selectedChannel = null;
    _openedImageLink = null;
    _messages = const [];
    _error = null;
    _refreshError = null;
    _loadMoreError = null;
    _isLoading = false;
    _isRefreshing = false;
    _isLoadingMore = false;
    _hasMore = true;
    _scrollOffsets.clear();
  }

  bool _isActiveRequest(
    int sessionVersion,
    String channel,
    int requestToken,
  ) {
    return !_isDisposed &&
        _authController.session != null &&
        _authController.sessionVersion == sessionVersion &&
        _selectedChannel == channel &&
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
