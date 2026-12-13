import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/theme/design_tokens.dart';
import '../../../shared/widgets/status_panel.dart';
import '../../pets/domain/pet_profile.dart';
import '../../pets/domain/pet_repository.dart';
import 'home_controller.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    required this.onRegister,
    required this.onOpenPet,
  });

  final VoidCallback onRegister;
  final ValueChanged<int> onOpenPet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messages = AppLocalizations.of(context);
    final retry = StatusAction(
      label: messages.retry,
      onPressed: () => ref.invalidate(homeControllerProvider),
    );

    return ref
        .watch(homeControllerProvider)
        .when(
          skipLoadingOnRefresh: false,
          loading: () => StatusPanel(
            kind: StatusKind.waiting,
            message: messages.homeLoading,
          ),
          error: (_, _) => StatusPanel(
            kind: StatusKind.error,
            message: messages.homeQueryFailed,
            action: retry,
          ),
          data: (snapshot) {
            if (snapshot.entries.isEmpty && snapshot.unreadableCount == 0) {
              return StatusPanel(
                kind: StatusKind.information,
                message: messages.homeEmpty,
                action: StatusAction(
                  label: messages.petRegister,
                  onPressed: onRegister,
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (snapshot.unreadableCount > 0) ...[
                  StatusPanel(
                    kind: StatusKind.error,
                    message: messages.homeUnreadable(snapshot.unreadableCount),
                    action: retry,
                  ),
                  if (snapshot.entries.isNotEmpty) const SizedBox(height: 16),
                ],
                FilledButton(
                  onPressed: onRegister,
                  child: Text(messages.petRegister),
                ),
                const SizedBox(height: DesignTokens.space8),
                for (final entry in snapshot.entries)
                  _PetRow(
                    key: ValueKey(entry.summary.id),
                    entry: entry,
                    onTap: () => onOpenPet(entry.summary.id),
                  ),
              ],
            );
          },
        );
  }
}

class _PetRow extends StatelessWidget {
  const _PetRow({super.key, required this.entry, required this.onTap});

  final PetListEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final summary = entry.summary;
    final messages = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final species = switch (summary.species) {
      PetSpecies.dog => messages.petSpeciesDog,
      PetSpecies.cat => messages.petSpeciesCat,
      PetSpecies.other => summary.otherSpecies!,
    };
    final ordinal = entry.ordinal;
    final description = ordinal == null
        ? species
        : messages.petSpeciesOrdinal(species, ordinal, entry.groupSize);
    final placeholder = Center(
      child: Icon(Icons.pets, color: theme.colorScheme.onSecondaryContainer),
    );
    final thumbnail = summary.thumbnailJpeg;

    return Semantics(
      container: true,
      label: messages.petRowLabel(summary.name, description),
      button: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        excludeFromSemantics: true,
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: DesignTokens.minimumTapTarget,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: ColoredBox(
                      color: theme.colorScheme.secondaryContainer,
                      child: thumbnail == null
                          ? placeholder
                          : Image.memory(
                              thumbnail,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => placeholder,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(summary.name, style: theme.textTheme.titleMedium),
                      Text(description, style: theme.textTheme.bodyLarge),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
