// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Чат';

  @override
  String get loginTitle => 'Вход';

  @override
  String get loginSubtitle => 'Войдите в аккаунт, чтобы открыть каналы';

  @override
  String get loginFieldLabel => 'Логин';

  @override
  String get passwordFieldLabel => 'Пароль';

  @override
  String get showPasswordTooltip => 'Показать пароль';

  @override
  String get hidePasswordTooltip => 'Скрыть пароль';

  @override
  String get loginButton => 'Войти';

  @override
  String get loginEmptyFieldsError => 'Введите логин и пароль';

  @override
  String get registerPromptButton => 'Нет аккаунта? Зарегистрироваться';

  @override
  String get registerTitle => 'Регистрация';

  @override
  String get registerButton => 'Создать аккаунт';

  @override
  String get registerEmptyNameError => 'Введите имя пользователя';

  @override
  String get registerSuccessTitle => 'Аккаунт создан';

  @override
  String registerSuccessBody(String password) {
    return 'Ваш пароль: $password\nСохраните его — данные уже подставлены в форму входа.';
  }

  @override
  String get okButton => 'Понятно';

  @override
  String get errorInvalidCredentials => 'Неверный логин или пароль';

  @override
  String get errorConnection => 'Не удалось связаться с сервером';

  @override
  String get errorServerUnavailable => 'Сервис временно недоступен';

  @override
  String get errorUnexpected => 'Произошла ошибка. Попробуйте ещё раз';

  @override
  String get sessionExpiredMessage => 'Сессия истекла. Войдите снова';

  @override
  String get chatsTitle => 'Чаты';

  @override
  String get chatsEmpty => 'Список каналов пока пуст';

  @override
  String get chatsLoadError => 'Не удалось загрузить список каналов';

  @override
  String get selectChatPrompt => 'Выберите чат';

  @override
  String get refreshTooltip => 'Обновить';

  @override
  String get newChannelTooltip => 'Создать канал';

  @override
  String get newChannelTitle => 'Новый канал';

  @override
  String get newChannelHint => 'Название канала';

  @override
  String get createButton => 'Создать';

  @override
  String get logoutTooltip => 'Выйти из аккаунта';

  @override
  String get logoutButton => 'Выйти';

  @override
  String get retryButton => 'Повторить';

  @override
  String get backToChatsTooltip => 'К списку чатов';

  @override
  String get messagesEmpty => 'В этом канале пока нет сообщений';

  @override
  String get messagesLoadError => 'Не удалось загрузить сообщения';

  @override
  String get messagesLoadMoreButton => 'Загрузить предыдущие сообщения';

  @override
  String get messagesLoadingMore => 'Загрузка предыдущих сообщений...';

  @override
  String get messagesLoadMoreError =>
      'Не удалось загрузить предыдущие сообщения';

  @override
  String get messagesRefreshError => 'Не удалось обновить сообщения';

  @override
  String get messagesStartOfHistory => 'Начало истории';

  @override
  String get dateToday => 'Сегодня';

  @override
  String get dateYesterday => 'Вчера';

  @override
  String get messageInputLabel => 'Сообщение';

  @override
  String get messageInputHint => 'Сообщение...';

  @override
  String get sendButtonTooltip => 'Отправить сообщение';

  @override
  String get attachImageTooltip => 'Прикрепить фото';

  @override
  String get imagePickError => 'Не удалось выбрать изображение';

  @override
  String get statusSending => 'Отправляется';

  @override
  String get statusSent => 'Отправлено';

  @override
  String get statusSendUnconfirmed => 'Не удалось подтвердить отправку';

  @override
  String get returnToEditorButton => 'В редактор';

  @override
  String get removeFailedMessageButton => 'Удалить';

  @override
  String get retryWarningTitle => 'Повторная отправка';

  @override
  String get retryWarningBody =>
      'Ответ от сервера не был получен, но сообщение могло быть уже доставлено. Повторная отправка может создать дубликат. Отправить ещё раз?';

  @override
  String get retryWarningConfirm => 'Отправить ещё раз';

  @override
  String get cancelButton => 'Отмена';

  @override
  String get imageOpenSemantic => 'Открыть изображение на весь экран';

  @override
  String get imageFullScreenTitle => 'Изображение';

  @override
  String get imageLoadError => 'Не удалось загрузить изображение';

  @override
  String get closeButtonTooltip => 'Закрыть';

  @override
  String get loadingLabel => 'Загрузка...';
}
