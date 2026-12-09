import 'package:material_ui/material_ui.dart';

import '../theme/design_tokens.dart';

class SectionLayout extends StatelessWidget {
  const SectionLayout({
    super.key,
    this.title,
    required this.child,
    this.actions,
  });

  final String? title;
  final Widget child;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: DesignTokens.horizontalMargin,
          vertical: DesignTokens.space24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title case final heading?) ...[
              Semantics(
                header: true,
                child: Text(
                  heading,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: DesignTokens.space16),
            ],
            child,
            if (actions case final sectionActions?) ...[
              const SizedBox(height: DesignTokens.space16),
              sectionActions,
            ],
          ],
        ),
      ),
    );
  }
}
