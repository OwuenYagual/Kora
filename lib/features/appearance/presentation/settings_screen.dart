import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/theme/design_tokens.dart';
import '../../../shared/widgets/status_panel.dart';
import '../domain/appearance_choice.dart';
import 'appearance_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messages = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = ref.watch(appearanceControllerProvider);
    final controller = ref.read(appearanceControllerProvider.notifier);
    final saving = state.saveStatus == AppearanceSaveStatus.saving;
    final savePanel = switch (state.saveStatus) {
      AppearanceSaveStatus.saving => StatusPanel(
        kind: StatusKind.waiting,
        message: messages.themeSaving,
      ),
      AppearanceSaveStatus.failed => StatusPanel(
        kind: StatusKind.error,
        message: messages.themeSaveFailed,
        action: StatusAction(
          label: messages.retry,
          semanticsLabel: messages.retrySaveAppearance,
          onPressed: controller.retry,
        ),
      ),
      AppearanceSaveStatus.idle || AppearanceSaveStatus.saved => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(messages.appearance, style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: DesignTokens.space8),
        if (state.appearanceWarning) ...[
          StatusPanel(
            kind: StatusKind.error,
            message: messages.themeReadFailed,
          ),
          const SizedBox(height: DesignTokens.space16),
        ],
        for (final choice in AppearanceChoice.values)
          _AppearanceOption(
            label: switch (choice) {
              AppearanceChoice.system => messages.themeSystem,
              AppearanceChoice.light => messages.themeLight,
              AppearanceChoice.dark => messages.themeDark,
            },
            selected: state.effectiveChoice == choice,
            onTap: saving ? null : () => controller.select(choice),
          ),
        if (savePanel != null) ...[
          const SizedBox(height: DesignTokens.space16),
          savePanel,
        ],
      ],
    );
  }
}

class _AppearanceOption extends StatelessWidget {
  const _AppearanceOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Semantics(
        checked: selected,
        enabled: onTap != null,
        inMutuallyExclusiveGroup: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: DesignTokens.minimumTapTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.all(DesignTokens.space12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(label, style: theme.textTheme.labelLarge),
                  ),
                  const SizedBox(width: DesignTokens.space12),
                  SizedBox.square(
                    dimension: DesignTokens.space24,
                    child: selected
                        ? Icon(Icons.check, color: theme.colorScheme.primary)
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
