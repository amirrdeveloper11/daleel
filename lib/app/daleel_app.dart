import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import '../core/localization/app_localizations.dart';
import '../core/theme/daleel_theme.dart';
import '../features/home/presentation/screens/splash_screen.dart';
import '../features/settings/presentation/settings_provider.dart';

class DaleelApp extends StatelessWidget {
  const DaleelApp({super.key});

  @override
  Widget build(BuildContext context) => Consumer<SettingsProvider>(
    builder: (context, settings, _) => MaterialApp(
      title: 'DALEEL | دليل',
      debugShowCheckedModeBanner: false,
      theme: DaleelTheme.light(),
      darkTheme: DaleelTheme.dark(),
      themeMode: settings.themeMode,
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => Directionality(
        textDirection: settings.isArabic
            ? TextDirection.rtl
            : TextDirection.ltr,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const SplashScreen(),
    ),
  );
}
