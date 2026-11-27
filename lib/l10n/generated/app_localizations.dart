import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ru')];

  /// No description provided for @appTitle.
  ///
  /// In ru, this message translates to:
  /// **'Чат'**
  String get appTitle;

  /// No description provided for @loginTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вход'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Войдите в аккаунт, чтобы открыть каналы'**
  String get loginSubtitle;

  /// No description provided for @loginFieldLabel.
  ///
  /// In ru, this message translates to:
  /// **'Логин'**
  String get loginFieldLabel;

  /// No description provided for @passwordFieldLabel.
  ///
  /// In ru, this message translates to:
  /// **'Пароль'**
  String get passwordFieldLabel;

  /// No description provided for @showPasswordTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Показать пароль'**
  String get showPasswordTooltip;

  /// No description provided for @hidePasswordTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Скрыть пароль'**
  String get hidePasswordTooltip;

  /// No description provided for @loginButton.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get loginButton;

  /// No description provided for @loginEmptyFieldsError.
  ///
  /// In ru, this message translates to:
  /// **'Введите логин и пароль'**
  String get loginEmptyFieldsError;

  /// No description provided for @registerPromptButton.
  ///
  /// In ru, this message translates to:
  /// **'Нет аккаунта? Зарегистрироваться'**
  String get registerPromptButton;

  /// No description provided for @registerTitle.
  ///
  /// In ru, this message translates to:
  /// **'Регистрация'**
  String get registerTitle;

  /// No description provided for @registerButton.
  ///
  /// In ru, this message translates to:
  /// **'Создать аккаунт'**
  String get registerButton;

  /// No description provided for @registerEmptyNameError.
  ///
  /// In ru, this message translates to:
  /// **'Введите имя пользователя'**
  String get registerEmptyNameError;

  /// No description provided for @registerSuccessTitle.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт создан'**
  String get registerSuccessTitle;

  /// No description provided for @registerSuccessBody.
  ///
  /// In ru, this message translates to:
  /// **'Ваш пароль: {password}\nСохраните его — данные уже подставлены в форму входа.'**
  String registerSuccessBody(String password);

  /// No description provided for @okButton.
  ///
  /// In ru, this message translates to:
  /// **'Понятно'**
  String get okButton;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In ru, this message translates to:
  /// **'Неверный логин или пароль'**
  String get errorInvalidCredentials;

  /// No description provided for @errorConnection.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось связаться с сервером'**
  String get errorConnection;

  /// No description provided for @errorServerUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Сервис временно недоступен'**
  String get errorServerUnavailable;

  /// No description provided for @errorUnexpected.
  ///
  /// In ru, this message translates to:
  /// **'Произошла ошибка. Попробуйте ещё раз'**
  String get errorUnexpected;

  /// No description provided for @sessionExpiredMessage.
  ///
  /// In ru, this message translates to:
  /// **'Сессия истекла. Войдите снова'**
  String get sessionExpiredMessage;

  /// No description provided for @chatsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Чаты'**
  String get chatsTitle;

  /// No description provided for @chatsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Список каналов пока пуст'**
  String get chatsEmpty;

  /// No description provided for @chatsLoadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить список каналов'**
  String get chatsLoadError;

  /// No description provided for @selectChatPrompt.
  ///
  /// In ru, this message translates to:
  /// **'Выберите чат'**
  String get selectChatPrompt;

  /// No description provided for @refreshTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Обновить'**
  String get refreshTooltip;

  /// No description provided for @newChannelTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Создать канал'**
  String get newChannelTooltip;

  /// No description provided for @newChannelTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новый канал'**
  String get newChannelTitle;

  /// No description provided for @newChannelHint.
  ///
  /// In ru, this message translates to:
  /// **'Название канала'**
  String get newChannelHint;

  /// No description provided for @createButton.
  ///
  /// In ru, this message translates to:
  /// **'Создать'**
  String get createButton;

  /// No description provided for @logoutTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из аккаунта'**
  String get logoutTooltip;

  /// No description provided for @logoutButton.
  ///
  /// In ru, this message translates to:
  /// **'Выйти'**
  String get logoutButton;

  /// No description provided for @retryButton.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get retryButton;

  /// No description provided for @backToChatsTooltip.
  ///
  /// In ru, this message translates to:
  /// **'К списку чатов'**
  String get backToChatsTooltip;

  /// No description provided for @messagesEmpty.
  ///
  /// In ru, this message translates to:
  /// **'В этом канале пока нет сообщений'**
  String get messagesEmpty;

  /// No description provided for @messagesLoadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить сообщения'**
  String get messagesLoadError;

  /// No description provided for @messagesLoadMoreButton.
  ///
  /// In ru, this message translates to:
  /// **'Загрузить предыдущие сообщения'**
  String get messagesLoadMoreButton;

  /// No description provided for @messagesLoadingMore.
  ///
  /// In ru, this message translates to:
  /// **'Загрузка предыдущих сообщений...'**
  String get messagesLoadingMore;

  /// No description provided for @messagesLoadMoreError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить предыдущие сообщения'**
  String get messagesLoadMoreError;

  /// No description provided for @messagesRefreshError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось обновить сообщения'**
  String get messagesRefreshError;

  /// No description provided for @messagesStartOfHistory.
  ///
  /// In ru, this message translates to:
  /// **'Начало истории'**
  String get messagesStartOfHistory;

  /// No description provided for @dateToday.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get dateToday;

  /// No description provided for @dateYesterday.
  ///
  /// In ru, this message translates to:
  /// **'Вчера'**
  String get dateYesterday;

  /// No description provided for @messageInputLabel.
  ///
  /// In ru, this message translates to:
  /// **'Сообщение'**
  String get messageInputLabel;

  /// No description provided for @messageInputHint.
  ///
  /// In ru, this message translates to:
  /// **'Сообщение...'**
  String get messageInputHint;

  /// No description provided for @sendButtonTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Отправить сообщение'**
  String get sendButtonTooltip;

  /// No description provided for @attachImageTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Прикрепить фото'**
  String get attachImageTooltip;

  /// No description provided for @imagePickError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось выбрать изображение'**
  String get imagePickError;

  /// No description provided for @statusSending.
  ///
  /// In ru, this message translates to:
  /// **'Отправляется'**
  String get statusSending;

  /// No description provided for @statusSent.
  ///
  /// In ru, this message translates to:
  /// **'Отправлено'**
  String get statusSent;

  /// No description provided for @statusSendUnconfirmed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось подтвердить отправку'**
  String get statusSendUnconfirmed;

  /// No description provided for @returnToEditorButton.
  ///
  /// In ru, this message translates to:
  /// **'В редактор'**
  String get returnToEditorButton;

  /// No description provided for @removeFailedMessageButton.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get removeFailedMessageButton;

  /// No description provided for @retryWarningTitle.
  ///
  /// In ru, this message translates to:
  /// **'Повторная отправка'**
  String get retryWarningTitle;

  /// No description provided for @retryWarningBody.
  ///
  /// In ru, this message translates to:
  /// **'Ответ от сервера не был получен, но сообщение могло быть уже доставлено. Повторная отправка может создать дубликат. Отправить ещё раз?'**
  String get retryWarningBody;

  /// No description provided for @retryWarningConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Отправить ещё раз'**
  String get retryWarningConfirm;

  /// No description provided for @cancelButton.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get cancelButton;

  /// No description provided for @imageOpenSemantic.
  ///
  /// In ru, this message translates to:
  /// **'Открыть изображение на весь экран'**
  String get imageOpenSemantic;

  /// No description provided for @imageFullScreenTitle.
  ///
  /// In ru, this message translates to:
  /// **'Изображение'**
  String get imageFullScreenTitle;

  /// No description provided for @imageLoadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить изображение'**
  String get imageLoadError;

  /// No description provided for @closeButtonTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get closeButtonTooltip;

  /// No description provided for @loadingLabel.
  ///
  /// In ru, this message translates to:
  /// **'Загрузка...'**
  String get loadingLabel;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
