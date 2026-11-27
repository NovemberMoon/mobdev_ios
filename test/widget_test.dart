import 'package:chat_app/main.dart';
import 'package:chat_app/models/api_error.dart';
import 'package:chat_app/models/chat_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  testWidgets('login error then success, open chat and rotate without refetch',
      (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final api = FakeApiService()
      ..onLogin = (username, password) async {
        if (password != 'ok') {
          throw const ApiException(
            type: ApiErrorType.invalidCredentials,
            statusCode: 401,
          );
        }
        return 'tok_1';
      }
      ..onGetMessages = (channel, token, lastKnownId, limit) async {
        return [
          ChatMessage(
            localKey: 'server_1',
            serverId: '1',
            from: 'bob',
            to: channel,
            text: 'Привет из канала',
            time: DateTime(2026, 11, 27, 12, 0),
          ),
        ];
      };
    final authStorage = FakeAuthStorageService();
    final draftStorage = FakeDraftStorageService();

    await tester.pumpWidget(
      ChatApp(
        apiService: api,
        authStorage: authStorage,
        draftStorage: draftStorage,
      ),
    );
    await tester.pumpAndSettle();

    // 1. Вход с неверным паролем.
    await tester.enterText(find.byType(TextField).at(0), 'alice');
    await tester.enterText(find.byType(TextField).at(1), 'wrong');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();
    expect(find.text('Неверный логин или пароль'), findsOneWidget);

    // 2. Вход с правильным паролем.
    await tester.enterText(find.byType(TextField).at(1), 'ok');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();
    expect(find.text('general@channel'), findsOneWidget);
    expect(api.getChannelsCalls, 1);

    // 3. Открытие чата и ввод черновика.
    await tester.tap(find.text('general@channel'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Привет из канала'), findsOneWidget);
    expect(api.getMessagesCalls, 1);

    await tester.enterText(find.byType(TextField), 'Мой черновик');
    await tester.pump();

    // 4. Поворот экрана в ландшафт: чат и черновик сохраняются, сеть не дёргается.
    tester.view.physicalSize = const Size(900, 500);
    await tester.pumpAndSettle();

    expect(find.text('general@channel'), findsWidgets);
    expect(find.textContaining('Привет из канала'), findsOneWidget);
    expect(find.text('Мой черновик'), findsOneWidget);
    expect(api.getChannelsCalls, 1);
    expect(api.getMessagesCalls, 1);
  });
}
