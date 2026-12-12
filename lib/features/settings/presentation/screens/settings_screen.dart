import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/audio/audio_manager.dart';
import '../../../../core/design/damascus_background.dart';
import '../../../../core/design/damascus_colors.dart';
import '../../../../core/design/damascus_panel.dart';
import '../../../../core/design/game_buttons.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../guide/presentation/guide_emblem.dart';
import '../settings_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Consumer<SettingsProvider>(
    builder: (context, settings, _) {
      final l10n = AppLocalizations.of(context);
      return DamascusScaffold(
        appBar: AppBar(title: Text(l10n.t('settings'))),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              DamascusHeading(
                l10n.t('language_setting'),
                icon: Icons.translate_rounded,
              ),
              DamascusPanel(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: RadioGroup<String>(
                  groupValue: settings.locale.languageCode,
                  onChanged: (v) => settings.setLocale(v!),
                  child: Column(
                    children: [
                      RadioListTile<String>(
                        value: 'en',
                        title: Text(l10n.t('english')),
                      ),
                      RadioListTile<String>(
                        value: 'ar',
                        title: Text(l10n.t('arabic')),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              DamascusHeading(
                l10n.t('appearance'),
                icon: Icons.palette_outlined,
              ),
              DamascusPanel(
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: const Icon(Icons.brightness_auto_rounded),
                        label: Text(l10n.t('system')),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: const Icon(Icons.light_mode_rounded),
                        label: Text(l10n.t('light')),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: const Icon(Icons.dark_mode_rounded),
                        label: Text(l10n.t('dark')),
                      ),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (v) => settings.setTheme(v.first),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              DamascusHeading(l10n.t('audio'), icon: Icons.graphic_eq_rounded),
              DamascusPanel(
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.t('master_audio')),
                      value: settings.masterAudio,
                      onChanged: settings.setMasterAudio,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.t('music')),
                      value: settings.musicEnabled,
                      onChanged: settings.setMusicEnabled,
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.t('music_volume')),
                      subtitle: Slider(
                        value: settings.musicVolume,
                        onChanged: settings.previewMusicVolume,
                        onChangeEnd: settings.setMusicVolume,
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.t('sound_effects')),
                      value: settings.effectsEnabled,
                      onChanged: settings.setEffectsEnabled,
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.t('effects_volume')),
                      subtitle: Slider(
                        value: settings.effectsVolume,
                        onChanged: settings.previewEffectsVolume,
                        onChangeEnd: settings.setEffectsVolume,
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: GhostButton(
                            compact: true,
                            icon: Icons.music_note_rounded,
                            label: l10n.t('test_music'),
                            onPressed: AudioManager.instance.testMusic,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GhostButton(
                            compact: true,
                            icon: Icons.volume_up_rounded,
                            label: l10n.t('test_effect'),
                            onPressed: AudioManager.instance.testEffect,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              DamascusHeading(l10n.t('haptics'), icon: Icons.vibration_rounded),
              DamascusPanel(
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.t('haptics')),
                  subtitle: Text(l10n.t('haptics_hint')),
                  value: settings.hapticsEnabled,
                  onChanged: settings.setHaptics,
                ),
              ),
              const SizedBox(height: 22),
              DamascusPanel(
                tint: Dm.deepTeal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const GuideEmblem(size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.t('guide_offline_note'),
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.t('offline_note'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  height: 1.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
