import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/models.dart';
import '../core/strings.dart';
import '../game/game_state.dart';

/// All color tokens used by the game widgets.
@immutable
class WordleColors extends ThemeExtension<WordleColors> {
  const WordleColors({
    required this.correct,
    required this.inWord,
    required this.wrong,
    required this.emptyTile,
    required this.emptyOutline,
    required this.filledOutline,
    required this.key,
    required this.keyText,
    required this.background,
    required this.text,
    required this.header,
    required this.surface,
    required this.subtleText,
  });

  final Color correct;
  final Color inWord;
  final Color wrong;
  final Color emptyTile;
  final Color emptyOutline;
  final Color filledOutline;
  final Color key;
  final Color keyText;
  final Color background;
  final Color text;
  final Color header;
  final Color surface;
  final Color subtleText;

  factory WordleColors.of({required bool dark, required bool colorBlind}) {
    return WordleColors(
      correct: colorBlind ? AppColors.correctBlind : AppColors.correct,
      inWord: colorBlind ? AppColors.inWordBlind : AppColors.inWord,
      wrong: dark ? AppColors.wrongDark : AppColors.wrongLight,
      emptyTile: dark ? AppColors.emptyTileDark : AppColors.emptyTileLight,
      emptyOutline:
          dark ? AppColors.emptyOutlineDark : AppColors.emptyOutlineLight,
      filledOutline: AppColors.filledOutline,
      key: dark ? AppColors.keyDark : AppColors.keyLight,
      keyText: dark ? AppColors.textDark : AppColors.textLight,
      background: dark ? AppColors.backgroundDark : AppColors.backgroundLight,
      text: dark ? AppColors.textDark : AppColors.textLight,
      header: dark ? AppColors.headerDark : AppColors.headerLight,
      surface: dark ? const Color(0xFF1E1E20) : const Color(0xFFF1F2F3),
      subtleText: dark ? const Color(0xFFA0A3A5) : const Color(0xFF6B6E70),
    );
  }

  /// Tile / key background for an evaluated letter.
  Color colorFor(LetterState s) {
    switch (s) {
      case LetterState.correct:
        return correct;
      case LetterState.inWord:
        return inWord;
      case LetterState.wrong:
        return wrong;
      case LetterState.none:
        return key;
    }
  }

  @override
  WordleColors copyWith() => this;

  @override
  WordleColors lerp(ThemeExtension<WordleColors>? other, double t) {
    if (other is! WordleColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return WordleColors(
      correct: l(correct, other.correct),
      inWord: l(inWord, other.inWord),
      wrong: l(wrong, other.wrong),
      emptyTile: l(emptyTile, other.emptyTile),
      emptyOutline: l(emptyOutline, other.emptyOutline),
      filledOutline: l(filledOutline, other.filledOutline),
      key: l(key, other.key),
      keyText: l(keyText, other.keyText),
      background: l(background, other.background),
      text: l(text, other.text),
      header: l(header, other.header),
      surface: l(surface, other.surface),
      subtleText: l(subtleText, other.subtleText),
    );
  }
}

extension WordleThemeContext on BuildContext {
  WordleColors get colors => Theme.of(this).extension<WordleColors>()!;
  S get s => S.of(read<GameState>().language);
}

class AppTheme {
  AppTheme._();

  static ThemeData build({required bool dark, required bool colorBlind}) {
    final c = WordleColors.of(dark: dark, colorBlind: colorBlind);
    final base = dark ? ThemeData.dark(useMaterial3: true) : ThemeData.light(useMaterial3: true);
    final textTheme = GoogleFonts.nunitoTextTheme(base.textTheme)
        .apply(bodyColor: c.text, displayColor: c.text);
    return base.copyWith(
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      colorScheme: base.colorScheme.copyWith(
        surface: c.background,
        onSurface: c.text,
        primary: c.correct,
        secondary: c.inWord,
      ),
      textTheme: textTheme,
      dividerColor: c.emptyOutline,
      appBarTheme: AppBarTheme(
        backgroundColor: c.header,
        foregroundColor: c.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: overlayStyle(dark),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Colors.white : c.key),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? c.correct : c.emptyOutline),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.header,
        indicatorColor: c.correct.withOpacity(0.25),
        labelTextStyle: WidgetStatePropertyAll(
            textTheme.labelMedium!.copyWith(fontWeight: FontWeight.w700)),
      ),
      extensions: [c],
    );
  }

  /// Transparent status bar; icons are light in dark mode.
  static SystemUiOverlayStyle overlayStyle(bool dark) => SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor:
            dark ? AppColors.headerDark : AppColors.headerLight,
        systemNavigationBarIconBrightness:
            dark ? Brightness.light : Brightness.dark,
      );
}
