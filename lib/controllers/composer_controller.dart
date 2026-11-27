import 'package:flutter/foundation.dart';

import '../models/api_error.dart';
import '../models/auth_session.dart';
import '../models/chat_message.dart';
import '../services/api_service.dart';
import '../services/draft_storage_service.dart';
import 'auth_controller.dart';

class ComposerController extends ChangeNotifier {
  final ApiService _apiService;
  final DraftStorageService _draftStorage;
  final AuthController _authController;

  int _boundSessionVersion = -1;
  bool _isDisposed = false;

  final Map<String, String> _drafts = {};
  final Map<String, List<ChatMessage>> _localByChannel = {};
  final Set<String> _sendingChannels = {};
  final Set<String> _uploadingImageChannels = {};
  final Set<String> _retryingKeys = {};
  int _draftRevision = 0;
  int _localCounter = 0;

  ComposerController({
    required ApiService apiService,
    required DraftStorageService draftStorage,
    required AuthController authController,
  })  : _apiService = apiService,
        _draftStorage = draftStorage,
        _authController = authController {
    _authController.addListener(_handleAuthChanged);
    _handleAuthChanged();
  }

  int get draftRevision => _draftRevision;

  String draftFor(String channel) => _drafts[channel] ?? '';

  bool isSending(String channel) => _sendingChannels.contains(channel);

  bool isUploadingImage(String channel) =>
      _uploadingImageChannels.contains(channel);

  bool canSend(String channel) =>
      !isSending(channel) && draftFor(channel).trim().isNotEmpty;

  List<ChatMessage> localMessagesFor(
    String channel, {
    required Set<String> syncedServerIds,
  }) {
    final local = _localByChannel[channel];
    if (local == null || local.isEmpty) return const [];

    return List<ChatMessage>.unmodifiable(
      local.where(
        (m) => m.serverId == null || !syncedServerIds.contains(m.serverId),
      ),
    );
  }

  void updateDraft(String channel, String text) {
    final session = _authController.session;
    if (session == null) return;

    if (text.isEmpty) {
      _drafts.remove(channel);
    } else {
      _drafts[channel] = text;
    }
    _safeNotify();

    _draftStorage.saveDraft(
      username: session.username,
      channel: channel,
      text: text,
    );
  }

  Future<bool> sendMessage(String channel) async {
    final session = _authController.session;
    if (session == null || _sendingChannels.contains(channel)) return false;

    final textToSend = (_drafts[channel] ?? '').trim();
    if (textToSend.isEmpty) return false;

    final sessionVersion = _authController.sessionVersion;
    final localKey = 'local_${++_localCounter}';
    final localMessage = ChatMessage(
      localKey: localKey,
      from: session.username,
      to: channel,
      text: textToSend,
      time: DateTime.now(),
      status: MessageSendStatus.sending,
      isLocal: true,
    );

    _sendingChannels.add(channel);
    _prependLocal(channel, localMessage);

    // Очищаем редактор в памяти; с диска удалим только после ответа 200 OK.
    _drafts.remove(channel);
    _draftRevision++;
    _safeNotify();

    try {
      return await _dispatchText(
        session,
        sessionVersion,
        channel,
        localKey,
        textToSend,
      );
    } finally {
      if (_isSessionActive(sessionVersion)) {
        _sendingChannels.remove(channel);
        _safeNotify();
      }
    }
  }

  Future<bool> sendImage(String channel, String filePath) async {
    final session = _authController.session;
    if (session == null ||
        filePath.isEmpty ||
        _uploadingImageChannels.contains(channel)) {
      return false;
    }

    final sessionVersion = _authController.sessionVersion;
    final localKey = 'local_${++_localCounter}';
    final localMessage = ChatMessage(
      localKey: localKey,
      from: session.username,
      to: channel,
      localImagePath: filePath,
      time: DateTime.now(),
      status: MessageSendStatus.sending,
      isLocal: true,
    );

    _uploadingImageChannels.add(channel);
    _prependLocal(channel, localMessage);
    _safeNotify();

    try {
      return await _dispatchImage(
        session,
        sessionVersion,
        channel,
        localKey,
        filePath,
      );
    } finally {
      if (_isSessionActive(sessionVersion)) {
        _uploadingImageChannels.remove(channel);
        _safeNotify();
      }
    }
  }

  Future<bool> retryMessage(String channel, String localKey) async {
    final session = _authController.session;
    if (session == null || _retryingKeys.contains(localKey)) return false;

    final existing = _findLocal(channel, localKey);
    if (existing == null || existing.status == MessageSendStatus.sending) {
      return false;
    }

    final sessionVersion = _authController.sessionVersion;
    _retryingKeys.add(localKey);
    _updateLocal(
      channel,
      localKey,
      (m) => m.copyWith(
        status: MessageSendStatus.sending,
        uncertainDelivery: false,
      ),
    );
    _safeNotify();

    try {
      if (existing.hasLocalImage) {
        return await _dispatchImage(
          session,
          sessionVersion,
          channel,
          localKey,
          existing.localImagePath!,
        );
      }
      if (existing.isText) {
        return await _dispatchText(
          session,
          sessionVersion,
          channel,
          localKey,
          existing.text!,
        );
      }
      return false;
    } finally {
      if (_isSessionActive(sessionVersion)) {
        _retryingKeys.remove(localKey);
        _safeNotify();
      }
    }
  }

  Future<void> returnToEditor(String channel, String localKey) async {
    final session = _authController.session;
    if (session == null) return;

    final existing = _findLocal(channel, localKey);
    if (existing == null ||
        existing.status != MessageSendStatus.unconfirmed ||
        existing.text == null) {
      return;
    }

    _removeLocal(channel, localKey);

    final currentText = _drafts[channel] ?? '';
    final restored = currentText.isEmpty
        ? existing.text!
        : '${existing.text!}\n$currentText';

    _drafts[channel] = restored;
    _draftRevision++;
    _safeNotify();

    await _draftStorage.saveDraft(
      username: session.username,
      channel: channel,
      text: restored,
    );
  }

  void dismissLocalMessage(String channel, String localKey) {
    final existing = _findLocal(channel, localKey);
    if (existing == null || existing.status != MessageSendStatus.unconfirmed) {
      return;
    }
    _removeLocal(channel, localKey);
    _safeNotify();
  }

  Future<bool> _dispatchText(
    AuthSession session,
    int sessionVersion,
    String channel,
    String localKey,
    String text,
  ) async {
    return _runDispatch(
      sessionVersion: sessionVersion,
      channel: channel,
      localKey: localKey,
      request: () => _apiService.sendMessage(
        token: session.token,
        from: session.username,
        to: channel,
        text: text,
      ),
      onConfirmed: () async {
        if ((_drafts[channel] ?? '').isEmpty) {
          await _draftStorage.removeDraft(
            username: session.username,
            channel: channel,
          );
        }
      },
    );
  }

  Future<bool> _dispatchImage(
    AuthSession session,
    int sessionVersion,
    String channel,
    String localKey,
    String filePath,
  ) async {
    return _runDispatch(
      sessionVersion: sessionVersion,
      channel: channel,
      localKey: localKey,
      request: () => _apiService.sendImage(
        token: session.token,
        from: session.username,
        to: channel,
        filePath: filePath,
      ),
    );
  }

  Future<bool> _runDispatch({
    required int sessionVersion,
    required String channel,
    required String localKey,
    required Future<String> Function() request,
    Future<void> Function()? onConfirmed,
  }) async {
    try {
      final serverId = await request();
      if (!_isSessionActive(sessionVersion)) return false;

      _updateLocal(
        channel,
        localKey,
        (m) => m.copyWith(
          serverId: serverId,
          status: MessageSendStatus.sent,
          uncertainDelivery: false,
        ),
      );
      if (onConfirmed != null) await onConfirmed();
      return true;
    } on ApiException catch (error) {
      if (!_isSessionActive(sessionVersion)) return false;
      if (error.type == ApiErrorType.unauthorized) {
        await _authController.handleUnauthorized(sessionVersion);
        return false;
      }
      _updateLocal(
        channel,
        localKey,
        (m) => m.copyWith(
          status: MessageSendStatus.unconfirmed,
          uncertainDelivery: error.mayHaveBeenDelivered,
        ),
      );
      return false;
    } catch (_) {
      if (!_isSessionActive(sessionVersion)) return false;
      _updateLocal(
        channel,
        localKey,
        (m) => m.copyWith(
          status: MessageSendStatus.unconfirmed,
          uncertainDelivery: true,
        ),
      );
      return false;
    }
  }

  Future<void> _loadUserDrafts(AuthSession session, int sessionVersion) async {
    final loaded = await _draftStorage.loadUserDrafts(session.username);
    if (!_isSessionActive(sessionVersion)) return;

    var changed = false;
    for (final entry in loaded.entries) {
      if (!_drafts.containsKey(entry.key) && entry.value.isNotEmpty) {
        _drafts[entry.key] = entry.value;
        changed = true;
      }
    }

    if (changed) {
      _draftRevision++;
      _safeNotify();
    }
  }

  void _prependLocal(String channel, ChatMessage message) {
    _localByChannel[channel] = [
      message,
      ...(_localByChannel[channel] ?? const []),
    ];
  }

  void _removeLocal(String channel, String localKey) {
    final remaining = (_localByChannel[channel] ?? const [])
        .where((m) => m.localKey != localKey)
        .toList();
    if (remaining.isEmpty) {
      _localByChannel.remove(channel);
    } else {
      _localByChannel[channel] = remaining;
    }
  }

  ChatMessage? _findLocal(String channel, String localKey) {
    final list = _localByChannel[channel];
    if (list == null) return null;
    for (final message in list) {
      if (message.localKey == localKey) return message;
    }
    return null;
  }

  void _updateLocal(
    String channel,
    String localKey,
    ChatMessage Function(ChatMessage current) transform,
  ) {
    final list = _localByChannel[channel];
    if (list == null) return;
    _localByChannel[channel] = [
      for (final message in list)
        if (message.localKey == localKey) transform(message) else message,
    ];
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
    _loadUserDrafts(session, version);
  }

  void _reset() {
    _drafts.clear();
    _localByChannel.clear();
    _sendingChannels.clear();
    _uploadingImageChannels.clear();
    _retryingKeys.clear();
    _draftRevision++;
  }

  bool _isSessionActive(int sessionVersion) {
    return !_isDisposed &&
        _authController.session != null &&
        _authController.sessionVersion == sessionVersion;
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
