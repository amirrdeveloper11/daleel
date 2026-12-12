import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/utils/validators.dart';
import '../providers/room_provider.dart';
import 'qr_scanner_screen.dart';
import 'room_lobby_screen.dart';
import '../../../../core/design/damascus_background.dart';
import '../../../../core/design/damascus_colors.dart';
import '../../../../core/design/game_buttons.dart';

class JoinRoomScreen extends StatefulWidget {
  const JoinRoomScreen({super.key});
  @override
  State<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> {
  final _nickname = TextEditingController();
  final _host = TextEditingController();
  final _port = TextEditingController(text: '4040');
  final _code = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _nickname.dispose();
    _host.dispose();
    _port.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DamascusScaffold(
      appBar: AppBar(title: Text(l10n.t('join_room'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          GoldButton(
            onPressed: _submitting ? null : _scan,
            icon: Icons.qr_code_scanner_rounded,
            label: l10n.t('scan_qr'),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  l10n.t('manual_join'),
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
              const Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _nickname,
            textCapitalization: TextCapitalization.words,
            maxLength: 18,
            decoration: InputDecoration(
              labelText: l10n.t('your_name'),
              prefixIcon: const Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _host,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: l10n.t('host_ip'),
              hintText: '192.168.1.10',
              prefixIcon: const Icon(Icons.router_rounded),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _port,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l10n.t('port')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _code,
                  textCapitalization: TextCapitalization.characters,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 6,
                    color: Dm.gold,
                  ),
                  maxLength: 6,
                  decoration: InputDecoration(labelText: l10n.t('room_code')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GhostButton(
            onPressed: _submitting ? null : _manualJoin,
            icon: Icons.login_rounded,
            label: _submitting ? '…' : l10n.t('join'),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.t('network_tip'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _scan() async {
    final payload = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const QrScannerScreen()),
    );
    if (payload == null || !mounted) return;
    await _connectQr(payload);
  }

  Future<void> _manualJoin() async {
    final l10n = AppLocalizations.of(context);
    try {
      final host = Validators.ipv4(_host.text);
      final port = int.parse(_port.text.trim());
      if (port < 1 || port > 65535)
        throw const FormatException('Port must be between 1 and 65535.');
      final code = _code.text.trim().toUpperCase();
      if (!RegExp(r'^[A-Z2-9]{6}$').hasMatch(code))
        throw const FormatException('Room code must contain 6 characters.');
      if (_nickname.text.trim().length < 2)
        throw FormatException(l10n.t('nickname_error'));
      setState(() => _submitting = true);
      await context.read<RoomProvider>().joinRoom(
        host: host,
        port: port,
        roomCode: code,
        nickname: _nickname.text,
      );
      if (mounted)
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const RoomLobbyScreen()),
        );
    } catch (error) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        _showError(
          l10n.t(
            context.read<RoomProvider>().error ??
                (error is FormatException
                    ? 'invalid_input'
                    : 'connection_failed'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _connectQr(String payload) async {
    try {
      if (_nickname.text.trim().length < 2) {
        final controller = TextEditingController();
        final name = await showDialog<String>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(AppLocalizations.of(context).t('your_name')),
            content: TextField(
              controller: controller,
              autofocus: true,
              maxLength: 18,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(AppLocalizations.of(context).t('cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, controller.text),
                child: Text(AppLocalizations.of(context).t('join')),
              ),
            ],
          ),
        );
        if (name == null || name.trim().length < 2 || !mounted) return;
        _nickname.text = name;
      }
      setState(() => _submitting = true);
      await context.read<RoomProvider>().joinQr(
        payload: payload,
        nickname: _nickname.text,
      );
      if (mounted)
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const RoomLobbyScreen()),
        );
    } catch (error) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        _showError(
          l10n.t(
            context.read<RoomProvider>().error ??
                (error is FormatException ? 'qr_invalid' : 'connection_failed'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showError(String error) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(error)));
}
