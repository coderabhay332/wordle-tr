import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/models.dart';
import '../game/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/screen_header.dart';

/// Settings. When [showBack] is true it shows a back arrow (pushed route).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.showBack = false});

  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameState>();
    final s = context.s;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        ScreenHeader(
          title: s.settingsTitle,
          leading: showBack
              ? IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.of(context).maybePop(),
                )
              : null,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              _SettingRow(
                title: s.hardModeTitle,
                subtitle: s.hardModeSubtitle,
                value: game.hardMode,
                onChanged: game.setHardMode,
              ),
              _SettingRow(
                title: s.darkModeTitle,
                value: game.darkMode,
                onChanged: game.setDarkMode,
              ),
              _SettingRow(
                title: s.colorBlindTitle,
                subtitle: s.colorBlindSubtitle,
                value: game.colorBlind,
                onChanged: game.setColorBlind,
              ),
              _SettingRow(
                title: s.hapticsTitle,
                subtitle: s.hapticsSubtitle,
                value: game.haptics,
                onChanged: game.setHaptics,
              ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                title: Text(s.howToPlay,
                    style: text.titleMedium!.copyWith(fontWeight: FontWeight.w800)),
                trailing: Icon(Icons.play_circle_outline_rounded, color: c.text),
                onTap: () => Navigator.of(context).pushNamed('/how-to-play'),
              ),
              _LanguageRow(
                current: game.language,
                onChanged: game.setLanguage,
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  s.appVersion,
                  style: text.labelMedium!.copyWith(color: c.subtleText),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.emptyOutline.withOpacity(0.6))),
      ),
      child: SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        title: Text(title,
            style: text.titleMedium!.copyWith(fontWeight: FontWeight.w800)),
        subtitle: subtitle == null
            ? null
            : Text(subtitle!,
                style: text.bodySmall!.copyWith(color: c.subtleText)),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({required this.current, required this.onChanged});

  final AppLanguage current;
  final ValueChanged<AppLanguage> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.s;
    final text = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.emptyOutline.withOpacity(0.6))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.languageTitle,
                    style: text.titleMedium!.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(s.languageSubtitle,
                    style: text.bodySmall!.copyWith(color: c.subtleText)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _LangButton(
            label: '🇹🇷 TR',
            selected: current == AppLanguage.turkish,
            onTap: () => onChanged(AppLanguage.turkish),
          ),
          const SizedBox(width: 8),
          _LangButton(
            label: '🇬🇧 EN',
            selected: current == AppLanguage.english,
            onTap: () => onChanged(AppLanguage.english),
          ),
        ],
      ),
    );
  }
}

class _LangButton extends StatelessWidget {
  const _LangButton({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? c.correct : c.key,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : c.text,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
