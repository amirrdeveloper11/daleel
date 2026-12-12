import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/audio/audio_manager.dart';
import '../../../../core/design/damascus_background.dart';
import '../../../../core/design/damascus_colors.dart';
import '../../../../core/design/damascus_panel.dart';
import '../../../../core/design/entrance.dart';
import '../../../../core/design/game_buttons.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../shared/widgets/daleel_logo.dart';
import '../../../about/presentation/screens/about_screen.dart';
import '../../../guide/presentation/guide_emblem.dart';
import '../../../history/presentation/screens/history_screen.dart';
import '../../../instructions/presentation/screens/instructions_screen.dart';
import '../../../rooms/presentation/screens/create_room_screen.dart';
import '../../../rooms/presentation/screens/join_room_screen.dart';
import '../../../settings/presentation/screens/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(AudioManager.instance.playMusic('menu'));
  }

  void _open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return DamascusScaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: l10n.t('settings'),
            icon: const Icon(Icons.settings_rounded),
            onPressed: () {
              unawaited(AudioManager.instance.playEffect('settings_open'));
              _open(const SettingsScreen());
            },
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight - 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 8),
                  Entrance(
                    child: Column(
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Dm.gold.withValues(alpha: .28),
                                blurRadius: 44,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: const DaleelLogo(size: 104),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'دليل · DALEEL',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: Dm.gold,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.t('tagline'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: .75,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  Entrance(
                    delay: 2,
                    child: GoldButton(
                      icon: Icons.play_arrow_rounded,
                      label: l10n.t('create_room'),
                      onPressed: () => _open(const CreateRoomScreen()),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Entrance(
                    delay: 3,
                    child: GhostButton(
                      icon: Icons.qr_code_scanner_rounded,
                      label: l10n.t('join_room'),
                      onPressed: () => _open(const JoinRoomScreen()),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Entrance(
                    delay: 3,
                    child: Text(
                      l10n.t('host_warning'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(height: 26),
                  Entrance(
                    delay: 4,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(DmSpace.radiusMd),
                      onTap: () => _open(const InstructionsScreen()),
                      child: DamascusPanel(
                        tint: Dm.deepTeal,
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            const GuideEmblem(size: 48),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.t('guide_name'),
                                    style: const TextStyle(
                                      color: Dm.gold,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    l10n.t('how_to_play'),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: Dm.gold,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Entrance(
                    delay: 5,
                    child: Row(
                      children: [
                        Expanded(
                          child: _MiniAction(
                            icon: Icons.history_rounded,
                            label: l10n.t('match_history'),
                            onTap: () => _open(const HistoryScreen()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _MiniAction(
                            icon: Icons.info_outline_rounded,
                            label: l10n.t('about'),
                            onTap: () => _open(const AboutScreen()),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniAction extends StatelessWidget {
  const _MiniAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      GhostButton(compact: true, icon: icon, label: label, onPressed: onTap);
}
