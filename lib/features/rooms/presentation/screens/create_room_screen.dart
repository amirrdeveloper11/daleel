import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../features/settings/presentation/settings_provider.dart';
import '../providers/room_provider.dart';
import 'room_lobby_screen.dart';
import '../../../../core/design/damascus_background.dart';
import '../../../../core/design/damascus_colors.dart';
import '../../../../core/design/damascus_panel.dart';
import '../../../../core/design/game_buttons.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key});
  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  final _nickname = TextEditingController();
  String _language = 'en';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _language = context.read<SettingsProvider>().locale.languageCode;
  }

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DamascusScaffold(
      appBar: AppBar(title: Text(l10n.t('create_room'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            l10n.t('your_name'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _nickname,
            textCapitalization: TextCapitalization.words,
            maxLength: 18,
            decoration: InputDecoration(
              hintText: l10n.t('your_name'),
              prefixIcon: const Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            l10n.t('language'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _language,
            items: [
              DropdownMenuItem(value: 'en', child: Text(l10n.t('english'))),
              DropdownMenuItem(value: 'ar', child: Text(l10n.t('arabic'))),
            ],
            onChanged: (value) => setState(() => _language = value ?? 'en'),
          ),
          const SizedBox(height: 18),
          _InfoPanel(text: l10n.t('host_warning')),
          const SizedBox(height: 10),
          _InfoPanel(text: l10n.t('network_tip')),
          const SizedBox(height: 28),
          GoldButton(
            onPressed: _create,
            loading: _submitting,
            icon: Icons.wifi_tethering_rounded,
            label: l10n.t('create'),
          ),
        ],
      ),
    );
  }

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context);
    if (_nickname.text.trim().length < 2) {
      _showMessage(l10n.t('nickname_error'));
      return;
    }
    setState(() => _submitting = true);
    try {
      await context.read<RoomProvider>().createRoom(
        nickname: _nickname.text,
        languageCode: _language,
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const RoomLobbyScreen()),
      );
    } catch (_) {
      if (mounted)
        _showMessage(AppLocalizations.of(context).t('connection_failed'));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showMessage(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => DamascusPanel(
    ornaments: false,
    padding: const EdgeInsets.all(14),
    child: Row(
      children: [
        const Icon(Icons.info_outline_rounded, color: Dm.gold),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
          ),
        ),
      ],
    ),
  );
}
