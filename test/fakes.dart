import 'package:chat_app/models/auth_session.dart';
import 'package:chat_app/models/chat_message.dart';
import 'package:chat_app/services/api_service.dart';
import 'package:chat_app/services/auth_storage_service.dart';
import 'package:chat_app/services/draft_storage_service.dart';

class FakeAuthStorageService extends AuthStorageService {
  AuthSession? storedSession;
  int clearCalls = 0;

  @override
  Future<AuthSession?> readSession() async => storedSession;

  @override
  Future<void> saveSession(AuthSession session) async {
    storedSession = session;
  }

  @override
  Future<void> clearSession() async {
    clearCalls++;
    storedSession = null;
  }
}

class FakeDraftStorageService extends DraftStorageService {
  final Map<String, Map<String, String>> storage = {};

  @override
  Future<Map<String, String>> loadUserDrafts(String username) async {
    return Map<String, String>.from(storage[username] ?? const {});
  }

  @override
  Future<void> saveDraft({
    required String username,
    required String channel,
    required String text,
  }) async {
    final userDrafts = storage.putIfAbsent(username, () => <String, String>{});
    if (text.isEmpty) {
      userDrafts.remove(channel);
    } else {
      userDrafts[channel] = text;
    }
  }

  @override
  Future<void> removeDraft({
    required String username,
    required String channel,
  }) async {
    storage[username]?.remove(channel);
  }

  @override
  Future<void> clearUserDrafts(String username) async {
    storage.remove(username);
  }
}

class FakeApiService extends ApiService {
  Future<String> Function(String username, String password)? onLogin;
  Future<List<String>> Function(String token)? onGetChannels;
  Future<List<ChatMessage>> Function(
    String channel,
    String token,
    String? lastKnownId,
    int limit,
  )? onGetMessages;
  Future<String> Function(String token, String from, String to, String text)?
      onSendMessage;
  Future<String> Function(String token, String from, String to, String path)?
      onSendImage;
  Future<String> Function(String username)? onRegister;

  int loginCalls = 0;
  int logoutCalls = 0;
  int getChannelsCalls = 0;
  int getMessagesCalls = 0;
  int sendMessageCalls = 0;

  @override
  Future<String> register({required String username}) async {
    if (onRegister != null) return onRegister!(username);
    return 'secret123';
  }

  @override
  Future<String> login({
    required String username,
    required String password,
  }) async {
    loginCalls++;
    if (onLogin != null) return onLogin!(username, password);
    return 'token_$username';
  }

  @override
  Future<void> logout({required String token}) async {
    logoutCalls++;
  }

  @override
  Future<List<String>> getChannels({required String token}) async {
    getChannelsCalls++;
    if (onGetChannels != null) return onGetChannels!(token);
    return const ['general@channel', 'random@channel'];
  }

  @override
  Future<List<ChatMessage>> getMessages({
    required String channel,
    required String token,
    String? lastKnownId,
    int limit = ApiService.defaultPageSize,
  }) async {
    getMessagesCalls++;
    if (onGetMessages != null) {
      return onGetMessages!(channel, token, lastKnownId, limit);
    }
    return const [];
  }

  @override
  Future<String> sendMessage({
    required String token,
    required String from,
    required String to,
    required String text,
  }) async {
    sendMessageCalls++;
    if (onSendMessage != null) return onSendMessage!(token, from, to, text);
    return '1000';
  }

  @override
  Future<String> sendImage({
    required String token,
    required String from,
    required String to,
    required String filePath,
  }) async {
    if (onSendImage != null) return onSendImage!(token, from, to, filePath);
    return '2000';
  }
}
