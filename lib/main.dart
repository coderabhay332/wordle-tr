import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'data/nakama_service.dart';
import 'data/save_manager.dart';
import 'data/word_repository.dart';
import 'game/game_controller.dart';
import 'game/game_state.dart';
import 'screens/game_screen.dart';
import 'screens/main_menu_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/shop_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final save = await SaveManager.create();
  final repo = await WordRepository.load(language: save.language);
  final game = GameState(repo: repo, save: save);
  await game.init();
  final nakama = MockNakamaService(save);

  runApp(WordleApp(game: game, nakama: nakama));
}

class WordleApp extends StatelessWidget {
  const WordleApp({super.key, required this.game, required this.nakama});

  final GameState game;
  final NakamaService nakama;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<GameState>.value(value: game),
        Provider<GameController>(create: (_) => GameController(game, nakama)),
      ],
      child: Consumer<GameState>(
        builder: (context, state, _) {
          final theme =
              AppTheme.build(dark: state.darkMode, colorBlind: state.colorBlind);
          return MaterialApp(
            title: 'Wordle TR',
            debugShowCheckedModeBanner: false,
            theme: theme,
            builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
              value: AppTheme.overlayStyle(state.darkMode),
              child: child!,
            ),
            initialRoute: '/',
            onGenerateRoute: _route,
          );
        },
      ),
    );
  }

  Route<dynamic> _route(RouteSettings settings) {
    switch (settings.name) {
      case '/game':
        return _slide(settings, const GameScreen());
      case '/shop':
        return _slide(settings, const ShopScreen());
      case '/settings':
        return _slide(
          settings,
          const _SettingsPage(),
        );
      case '/':
      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const MainMenuScreen(),
        );
    }
  }

  PageRoute<void> _slide(RouteSettings settings, Widget page) {
    return PageRouteBuilder<void>(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) {
        final curved =
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
                .animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

class _SettingsPage extends StatelessWidget {
  const _SettingsPage();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.colors.background,
        body: const SettingsScreen(showBack: true),
      );
}
