import 'dart:async';

import 'package:chat_app/controllers/auth_controller.dart';
import 'package:chat_app/controllers/channels_controller.dart';
import 'package:chat_app/controllers/chat_controller.dart';
import 'package:chat_app/controllers/composer_controller.dart';
import 'package:chat_app/models/api_error.dart';
import 'package:chat_app/models/auth_session.dart';
import 'package:chat_app/models/chat_message.dart';
import 'package:chat_app/services/draft_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

ChatMessage _msg(
  int id, {
  String channel = 'general@channel',
  String text = 'hi',
}) {
  return ChatMessage(
    localKey: 'server_$id',
    serverId: '$id',
    from: 'alice',
    to: channel,
    text: text,
    time: DateTime.fromMillisecondsSinceEpoch(1700000000000 + id * 1000),
  );
}

void main() {
  group('AuthController', () {
    test('handles invalid credentials, then valid login and session restore',
        () async {
      final api = FakeApiService()
        ..onLogin = (username, password) async {
          if (password != 'correct') {
            throw const ApiException(
              type: ApiErrorType.invalidCredentials,
              statusCode: 401,
            );
          }
          return 'valid_token';
        };
      final authStorage = FakeAuthStorageService();
      final draftStorage = FakeDraftStorageService();
      final auth = AuthController(
        apiService: api,
        authStorage: authStorage,
        draftStorage: draftStorage,
      );

      final wrongResult = await auth.login(username: 'alice', password: 'bad');
      expect(wrongResult, isFalse);
      expect(auth.isAuthenticated, isFalse);
      expect(auth.loginError, ApiErrorType.invalidCredentials);

      final okResult = await auth.login(username: 'alice', password: 'correct');
      expect(okResult, isTrue);
      expect(auth.isAuthenticated, isTrue);
      expect(authStorage.storedSession?.token, 'valid_token');

      final restoredAuth = AuthController(
        apiService: api,
        authStorage: authStorage,
        draftStorage: draftStorage,
      );
      await restoredAuth.restoreSession();
      expect(restoredAuth.isAuthenticated, isTrue);
      expect(restoredAuth.session?.username, 'alice');
    });

    test('concurrent 401 responses reset session only once', () async {
      final api = FakeApiService();
      final authStorage = FakeAuthStorageService()
        ..storedSession = const AuthSession(username: 'alice', token: 't1');
      final draftStorage = FakeDraftStorageService();
      final auth = AuthController(
        apiService: api,
        authStorage: authStorage,
        draftStorage: draftStorage,
      );
      await auth.restoreSession();

      final initialVersion = auth.sessionVersion;
      await Future.wait([
        auth.handleUnauthorized(initialVersion),
        auth.handleUnauthorized(initialVersion),
        auth.handleUnauthorized(initialVersion),
      ]);

      expect(auth.isAuthenticated, isFalse);
      expect(auth.sessionExpired, isTrue);
      expect(auth.sessionVersion, initialVersion + 1);
      expect(authStorage.clearCalls, 1);
    });
  });

  group('ChatController race conditions and pagination', () {
    test('stale response from previous channel does not overwrite current chat',
        () async {
      final slowChannelA = Completer<List<ChatMessage>>();
      final api = FakeApiService()
        ..onGetMessages = (channel, token, lastKnownId, limit) {
          if (channel == 'a@channel') return slowChannelA.future;
          return Future.value([_msg(20, channel: 'b@channel', text: 'from B')]);
        };
      final authStorage = FakeAuthStorageService()
        ..storedSession = const AuthSession(username: 'alice', token: 't1');
      final draftStorage = FakeDraftStorageService();
      final auth = AuthController(
        apiService: api,
        authStorage: authStorage,
        draftStorage: draftStorage,
      );
      await auth.restoreSession();

      final chat = ChatController(apiService: api, authController: auth);

      final futureA = chat.selectChannel('a@channel');
      await chat.selectChannel('b@channel');

      slowChannelA.complete([_msg(10, channel: 'a@channel', text: 'stale A')]);
      await futureA;

      expect(chat.selectedChannel, 'b@channel');
      expect(chat.messages.length, 1);
      expect(chat.messages.first.text, 'from B');
    });

    test('response arriving after logout does not restore data', () async {
      final pending = Completer<List<ChatMessage>>();
      final api = FakeApiService()
        ..onGetMessages =
            (channel, token, lastKnownId, limit) => pending.future;
      final authStorage = FakeAuthStorageService()
        ..storedSession = const AuthSession(username: 'alice', token: 't1');
      final draftStorage = FakeDraftStorageService();
      final auth = AuthController(
        apiService: api,
        authStorage: authStorage,
        draftStorage: draftStorage,
      );
      await auth.restoreSession();

      final chat = ChatController(apiService: api, authController: auth);
      final selectFuture = chat.selectChannel('general@channel');

      await auth.logout();
      pending.complete([_msg(1, text: 'secret')]);
      await selectFuture;

      expect(chat.selectedChannel, isNull);
      expect(chat.messages, isEmpty);
    });

    test('pagination deduplicates messages and keeps loaded data on error',
        () async {
      var callIndex = 0;
      final api = FakeApiService()
        ..onGetMessages = (channel, token, lastKnownId, limit) async {
          callIndex++;
          if (callIndex == 1) {
            return List.generate(20, (i) => _msg(40 - i));
          }
          if (callIndex == 2) {
            return [_msg(21), _msg(20), _msg(19)];
          }
          throw const ApiException(type: ApiErrorType.connection);
        };
      final authStorage = FakeAuthStorageService()
        ..storedSession = const AuthSession(username: 'alice', token: 't1');
      final draftStorage = FakeDraftStorageService();
      final auth = AuthController(
        apiService: api,
        authStorage: authStorage,
        draftStorage: draftStorage,
      );
      await auth.restoreSession();

      final chat = ChatController(apiService: api, authController: auth);
      await chat.selectChannel('general@channel');
      expect(chat.messages.length, 20);
      expect(chat.hasMore, isTrue);

      await chat.loadMoreMessages();
      expect(chat.messages.length, 22);
      expect(chat.messages.map((m) => m.serverId).toSet().length, 22);
      expect(chat.hasMore, isFalse);

      await chat.refreshMessages();
      expect(chat.messages.length, 22);
      expect(chat.refreshError, ApiErrorType.connection);
    });
  });

  group('Drafts and ComposerController', () {
    test('DraftStorageService isolates drafts per user and clears on logout',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = DraftStorageService();

      await storage.saveDraft(
        username: 'alice',
        channel: 'a@channel',
        text: 'alice draft A',
      );
      await storage.saveDraft(
        username: 'alice',
        channel: 'b@channel',
        text: 'alice draft B',
      );
      await storage.saveDraft(
        username: 'bob',
        channel: 'a@channel',
        text: 'bob draft A',
      );

      expect(await storage.loadUserDrafts('alice'), {
        'a@channel': 'alice draft A',
        'b@channel': 'alice draft B',
      });
      expect(await storage.loadUserDrafts('bob'), {'a@channel': 'bob draft A'});

      await storage.clearUserDrafts('alice');
      expect(await storage.loadUserDrafts('alice'), isEmpty);
      expect(await storage.loadUserDrafts('bob'), {'a@channel': 'bob draft A'});
    });

    test('preserves new draft typed while previous message is still sending',
        () async {
      final sendCompleter = Completer<String>();
      final api = FakeApiService()
        ..onSendMessage = (token, from, to, text) => sendCompleter.future;
      final authStorage = FakeAuthStorageService()
        ..storedSession = const AuthSession(username: 'alice', token: 't1');
      final draftStorage = FakeDraftStorageService();
      final auth = AuthController(
        apiService: api,
        authStorage: authStorage,
        draftStorage: draftStorage,
      );
      await auth.restoreSession();

      final composer = ComposerController(
        apiService: api,
        draftStorage: draftStorage,
        authController: auth,
      );

      composer.updateDraft('general@channel', 'first message');
      final sendFuture = composer.sendMessage('general@channel');

      composer.updateDraft('general@channel', 'second draft');

      sendCompleter.complete('501');
      final ok = await sendFuture;

      expect(ok, isTrue);
      expect(composer.draftFor('general@channel'), 'second draft');
      expect(
        (await draftStorage.loadUserDrafts('alice'))['general@channel'],
        'second draft',
      );
    });

    test('failed send keeps message, retry updates in place without duplicates',
        () async {
      var failOnce = true;
      final api = FakeApiService()
        ..onSendMessage = (token, from, to, text) async {
          if (failOnce) {
            failOnce = false;
            throw const ApiException(
              type: ApiErrorType.timeoutOrUncertain,
              mayHaveBeenDelivered: true,
            );
          }
          return '777';
        };
      final authStorage = FakeAuthStorageService()
        ..storedSession = const AuthSession(username: 'alice', token: 't1');
      final draftStorage = FakeDraftStorageService();
      final auth = AuthController(
        apiService: api,
        authStorage: authStorage,
        draftStorage: draftStorage,
      );
      await auth.restoreSession();

      final composer = ComposerController(
        apiService: api,
        draftStorage: draftStorage,
        authController: auth,
      );

      composer.updateDraft('general@channel', 'important text');
      final firstAttempt = await composer.sendMessage('general@channel');
      expect(firstAttempt, isFalse);

      final failedList = composer.localMessagesFor(
        'general@channel',
        syncedServerIds: const {},
      );
      expect(failedList.length, 1);
      expect(failedList.first.status, MessageSendStatus.unconfirmed);
      expect(failedList.first.uncertainDelivery, isTrue);

      final retryOk = await composer.retryMessage(
        'general@channel',
        failedList.first.localKey,
      );
      expect(retryOk, isTrue);

      final updatedList = composer.localMessagesFor(
        'general@channel',
        syncedServerIds: const {},
      );
      expect(updatedList.length, 1);
      expect(updatedList.first.status, MessageSendStatus.sent);
      expect(updatedList.first.serverId, '777');

      final afterSync = composer.localMessagesFor(
        'general@channel',
        syncedServerIds: const {'777'},
      );
      expect(afterSync, isEmpty);
    });

    test('returnToEditor restores failed message text into draft', () async {
      final api = FakeApiService()
        ..onSendMessage = (token, from, to, text) async {
          throw const ApiException(type: ApiErrorType.connection);
        };
      final authStorage = FakeAuthStorageService()
        ..storedSession = const AuthSession(username: 'alice', token: 't1');
      final draftStorage = FakeDraftStorageService();
      final auth = AuthController(
        apiService: api,
        authStorage: authStorage,
        draftStorage: draftStorage,
      );
      await auth.restoreSession();

      final composer = ComposerController(
        apiService: api,
        draftStorage: draftStorage,
        authController: auth,
      );

      composer.updateDraft('general@channel', 'unsent text');
      await composer.sendMessage('general@channel');

      final failed = composer
          .localMessagesFor('general@channel', syncedServerIds: const {}).first;
      await composer.returnToEditor('general@channel', failed.localKey);

      expect(composer.draftFor('general@channel'), 'unsent text');
      expect(
        composer.localMessagesFor('general@channel', syncedServerIds: const {}),
        isEmpty,
      );
    });

    test('ChannelsController adds new channel locally with @channel suffix',
        () async {
      final api = FakeApiService();
      final authStorage = FakeAuthStorageService()
        ..storedSession = const AuthSession(username: 'alice', token: 't1');
      final draftStorage = FakeDraftStorageService();
      final auth = AuthController(
        apiService: api,
        authStorage: authStorage,
        draftStorage: draftStorage,
      );
      await auth.restoreSession();

      final channels =
          ChannelsController(apiService: api, authController: auth);
      await Future<void>.delayed(Duration.zero);

      final created = channels.ensureChannel('study');
      expect(created, 'study@channel');
      expect(channels.channels.first, 'study@channel');
    });
  });
}
