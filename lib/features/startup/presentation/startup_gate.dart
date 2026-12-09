import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/section_layout.dart';
import '../../../shared/widgets/status_panel.dart';
import '../domain/startup_state.dart';
import 'startup_controller.dart';

class StartupGate extends ConsumerWidget {
  const StartupGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(startupControllerProvider)) {
      StartupReady() => child,
      StartupBlocked blocked => _accessScreen(context, ref, blocked),
    };
  }

  Widget _accessScreen(
    BuildContext context,
    WidgetRef ref,
    StartupBlocked blocked,
  ) {
    final messages = AppLocalizations.of(context);
    final checking = blocked == StartupBlocked.checking;
    final message = switch (blocked) {
      StartupBlocked.checking => messages.startupLoading,
      StartupBlocked.readUnavailable => messages.startupReadFailed,
      StartupBlocked.writeUnavailable => messages.startupWriteFailed,
      StartupBlocked.timedOut => messages.startupTimedOut,
    };

    return Scaffold(
      body: SectionLayout(
        child: StatusPanel(
          kind: checking ? StatusKind.waiting : StatusKind.error,
          message: message,
          action: checking
              ? null
              : StatusAction(
                  label: messages.retry,
                  onPressed: () =>
                      ref.read(startupControllerProvider.notifier).retry(),
                ),
        ),
      ),
    );
  }
}
