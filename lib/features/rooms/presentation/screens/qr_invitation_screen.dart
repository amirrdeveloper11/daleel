import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:provider/provider.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/daleel_theme.dart';
import '../providers/room_provider.dart';
import '../../../../core/design/damascus_background.dart';

class QrInvitationScreen extends StatelessWidget {
  const QrInvitationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final invitation = context.watch<RoomProvider>().invitation;
    if (invitation == null)
      return DamascusScaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.t('invitation_unavailable'))),
      );
    return DamascusScaffold(
      appBar: AppBar(title: Text(l10n.t('invitation'))),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .08),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: QrImageView(
                data: invitation.qrPayload,
                version: QrVersions.auto,
                size: 240,
                foregroundColor: DaleelPalette.deepTeal,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              invitation.roomCode,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                letterSpacing: 7,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              l10n.t('scan_instruction'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            SelectableText(
              '${invitation.hostAddress}:${invitation.port}',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: invitation.roomCode),
                );
                if (context.mounted)
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(l10n.t('copied'))));
              },
              icon: const Icon(Icons.copy_rounded),
              label: Text(l10n.t('copy_code')),
            ),
            const Spacer(),
            Text(
              l10n.t('host_warning'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
