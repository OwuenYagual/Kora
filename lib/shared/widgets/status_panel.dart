import 'package:material_ui/material_ui.dart';

import '../theme/design_tokens.dart';

enum StatusKind { waiting, information, error }

class StatusAction {
  const StatusAction({
    required this.label,
    required this.onPressed,
    this.semanticsLabel,
  });

  final String label;
  final VoidCallback onPressed;
  final String? semanticsLabel;
}

class StatusPanel extends StatelessWidget {
  const StatusPanel({
    super.key,
    required this.kind,
    required this.message,
    this.action,
  });

  final StatusKind kind;
  final String message;
  final StatusAction? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final marker = switch (kind) {
      StatusKind.waiting => const SizedBox.square(
        dimension: DesignTokens.space24,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
      StatusKind.information => null,
      StatusKind.error => Icon(Icons.error_outline, color: colors.error),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (marker != null) ...[
              ExcludeSemantics(child: marker),
              const SizedBox(width: DesignTokens.space12),
            ],
            Expanded(
              child: Semantics(
                container: true,
                liveRegion: true,
                excludeSemantics: true,
                label: message,
                child: Text(
                  message,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: kind == StatusKind.error
                        ? colors.error
                        : colors.onSurface,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (action case final statusAction?) ...[
          const SizedBox(height: DesignTokens.space16),
          FilledButton(
            onPressed: statusAction.onPressed,
            style: FilledButton.styleFrom(
              minimumSize: const Size.square(DesignTokens.minimumTapTarget),
            ),
            child: Text(
              statusAction.label,
              semanticsLabel: statusAction.semanticsLabel,
            ),
          ),
        ],
      ],
    );
  }
}
