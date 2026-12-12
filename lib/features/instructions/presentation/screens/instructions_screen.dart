import 'package:flutter/material.dart';

import '../../../../core/design/damascus_background.dart';
import '../../../../core/localization/app_localizations.dart';
import '../widgets/tutorial_pager.dart';

/// Replayable tutorial, reachable from the home screen.
class InstructionsScreen extends StatelessWidget {
  const InstructionsScreen({super.key});

  @override
  Widget build(BuildContext context) => DamascusScaffold(
    appBar: AppBar(title: Text(AppLocalizations.of(context).t('how_to_play'))),
    body: SafeArea(
      child: TutorialPager(onFinish: () => Navigator.of(context).pop()),
    ),
  );
}
