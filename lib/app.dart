import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/pomoflow_theme.dart';
import 'core/theme/pomoflow_tokens.dart';
import 'data/providers.dart';
import 'features/shell/app_shell.dart';
import 'l10n/app_localizations.dart';

class PomoflowApp extends ConsumerWidget {
  const PomoflowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final (lightTokens, darkTokens) = PomoflowTokens.resolveFamily(
      settings.themeFamily,
    );
    final lightTheme = PomoflowTheme.build(lightTokens, Brightness.light);
    final darkTheme = PomoflowTheme.build(darkTokens, Brightness.dark);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      locale: const Locale('tr'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: settings.themeMode,
      theme: lightTheme,
      darkTheme: darkTheme,
      home: const AppShell(),
    );
  }
}
