import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/theme/design_tokens.dart';
import '../../../shared/widgets/status_panel.dart';
import '../domain/vaccination.dart';
import 'vaccination_dialogs.dart' show formatVaccinationDate;
import 'vaccination_providers.dart';

/// Embedded in the pet profile and scrolled together with its other sections.
class UpcomingDosesSection extends ConsumerWidget {
  const UpcomingDosesSection({
    super.key,
    required this.petId,
    required this.onOpenVaccination,
  });

  final int petId;
  final ValueChanged<int> onOpenVaccination;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messages = AppLocalizations.of(context);
    final retry = StatusAction(
      label: messages.retry,
      onPressed: () => ref.invalidate(vaccinationHistoryProvider(petId)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            messages.vaccinationUpcoming,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: DesignTokens.space12),
        ref
            .watch(upcomingDosesProvider(petId))
            .when(
              skipLoadingOnRefresh: false,
              loading: () => StatusPanel(
                kind: StatusKind.waiting,
                message: messages.vaccinationLoading,
              ),
              error: (_, _) => StatusPanel(
                kind: StatusKind.error,
                message: messages.vaccinationReadFailed,
                action: retry,
              ),
              data: (doses) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (doses.unreadableCount > 0)
                    StatusPanel(
                      kind: StatusKind.error,
                      message: messages.vaccinationPartial(
                        doses.unreadableCount,
                      ),
                      action: retry,
                    )
                  else if (doses.entries.isEmpty)
                    StatusPanel(
                      kind: StatusKind.information,
                      message: messages.vaccinationNoUpcoming,
                    ),
                  for (final entry in doses.entries)
                    _UpcomingDoseRow(
                      key: ValueKey(entry.id),
                      entry: entry,
                      ordinal: doses.ordinalById[entry.id],
                      onTap: () => onOpenVaccination(entry.id),
                    ),
                ],
              ),
            ),
      ],
    );
  }
}

class _UpcomingDoseRow extends StatelessWidget {
  const _UpcomingDoseRow({
    super.key,
    required this.entry,
    required this.ordinal,
    required this.onTap,
  });

  final Vaccination entry;
  final VaccinationOrdinal? ordinal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final messages = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final position = ordinal;
    final name = position == null
        ? entry.name
        : messages.vaccinationOrdinal(
            entry.name,
            position.position,
            position.total,
          );
    final due = messages.vaccinationDue(
      formatVaccinationDate(context, entry.nextDueOn!),
    );
    final applied = messages.vaccinationApplied(
      formatVaccinationDate(context, entry.appliedOn),
    );

    return Semantics(
      container: true,
      excludeSemantics: true,
      button: true,
      label: '$name. $due. $applied',
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: DesignTokens.minimumTapTarget,
          ),
          padding: const EdgeInsets.symmetric(vertical: DesignTokens.space12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: textTheme.titleMedium),
              Text(due, style: textTheme.bodyMedium),
              Text(applied, style: textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}
