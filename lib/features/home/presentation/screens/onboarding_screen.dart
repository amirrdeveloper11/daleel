import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/design/damascus_background.dart';
import '../../../instructions/presentation/widgets/tutorial_pager.dart';
import '../../../settings/presentation/settings_provider.dart';
import 'home_screen.dart';

/// First-launch tutorial. Finishing or skipping marks onboarding complete.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  Future<void> _finish(BuildContext context) async {
    await context.read<SettingsProvider>().completeOnboarding();
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) => DamascusScaffold(
    body: SafeArea(child: TutorialPager(onFinish: () => _finish(context))),
  );
}
