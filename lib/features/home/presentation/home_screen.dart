import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/status_panel.dart';
import 'home_controller.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messages = AppLocalizations.of(context);

    return switch (ref.watch(homeControllerProvider)) {
      HomeState.loading => StatusPanel(
        kind: StatusKind.waiting,
        message: messages.homeLoading,
      ),
      HomeState.confirmedEmpty => StatusPanel(
        kind: StatusKind.information,
        message: messages.homeEmpty,
        action: StatusAction(
          label: messages.openSettings,
          onPressed: onOpenSettings,
        ),
      ),
      HomeState.queryFailed => StatusPanel(
        kind: StatusKind.error,
        message: messages.homeQueryFailed,
        action: StatusAction(
          label: messages.retry,
          onPressed: () => ref.read(homeControllerProvider.notifier).retry(),
        ),
      ),
    };
  }
}
