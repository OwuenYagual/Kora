import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/appearance/domain/appearance_choice.dart';
import '../features/appearance/presentation/appearance_controller.dart';
import '../features/startup/presentation/startup_gate.dart';
import '../l10n/app_localizations.dart';
import '../shared/theme/kora_theme.dart';
import 'navigation_shell.dart';

class KoraApp extends ConsumerWidget {
  const KoraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(
      appearanceControllerProvider.select((state) => state.effectiveChoice),
    );
    return MaterialApp(
      color: KoraTheme.light.colorScheme.primary,
      theme: KoraTheme.light,
      darkTheme: KoraTheme.dark,
      themeMode: switch (appearance) {
        AppearanceChoice.system => ThemeMode.system,
        AppearanceChoice.light => ThemeMode.light,
        AppearanceChoice.dark => ThemeMode.dark,
      },
      themeAnimationDuration: Duration.zero,
      locale: const Locale('es'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      debugShowCheckedModeBanner: false,
      home: const StartupGate(child: NavigationShell()),
    );
  }
}
