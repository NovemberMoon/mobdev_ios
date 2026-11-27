import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'controllers/auth_controller.dart';
import 'controllers/channels_controller.dart';
import 'controllers/chat_controller.dart';
import 'controllers/composer_controller.dart';
import 'l10n/l10n.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/api_service.dart';
import 'services/auth_storage_service.dart';
import 'services/draft_storage_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ChatApp());
}

class ChatApp extends StatelessWidget {
  final ApiService? apiService;
  final AuthStorageService? authStorage;
  final DraftStorageService? draftStorage;

  const ChatApp({
    super.key,
    this.apiService,
    this.authStorage,
    this.draftStorage,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiService>(create: (_) => apiService ?? ApiService()),
        Provider<AuthStorageService>(
          create: (_) => authStorage ?? AuthStorageService(),
        ),
        Provider<DraftStorageService>(
          create: (_) => draftStorage ?? DraftStorageService(),
        ),
        ChangeNotifierProvider<AuthController>(
          create: (context) => AuthController(
            apiService: context.read<ApiService>(),
            authStorage: context.read<AuthStorageService>(),
            draftStorage: context.read<DraftStorageService>(),
          )..restoreSession(),
        ),
        ChangeNotifierProvider<ChannelsController>(
          create: (context) => ChannelsController(
            apiService: context.read<ApiService>(),
            authController: context.read<AuthController>(),
          ),
        ),
        ChangeNotifierProvider<ChatController>(
          create: (context) => ChatController(
            apiService: context.read<ApiService>(),
            authController: context.read<AuthController>(),
          ),
        ),
        ChangeNotifierProvider<ComposerController>(
          create: (context) => ComposerController(
            apiService: context.read<ApiService>(),
            draftStorage: context.read<DraftStorageService>(),
            authController: context.read<AuthController>(),
          ),
        ),
      ],
      child: MaterialApp(
        onGenerateTitle: (context) => context.l10n.appTitle,
        debugShowCheckedModeBanner: false,
        locale: const Locale('ru'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.indigo,
            brightness: Brightness.light,
          ),
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.indigo,
            brightness: Brightness.dark,
          ),
        ),
        themeMode: ThemeMode.system,
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final isInitializing = context.select<AuthController, bool>(
      (auth) => auth.isInitializing,
    );
    final isAuthenticated = context.select<AuthController, bool>(
      (auth) => auth.isAuthenticated,
    );

    if (isInitializing) {
      return Scaffold(
        body: Center(
          child: Semantics(
            label: context.l10n.loadingLabel,
            child: const CircularProgressIndicator(),
          ),
        ),
      );
    }

    return isAuthenticated ? const HomeScreen() : const LoginScreen();
  }
}
