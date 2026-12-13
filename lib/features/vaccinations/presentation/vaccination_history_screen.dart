import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/theme/design_tokens.dart';
import '../../../shared/widgets/status_panel.dart';
import '../../home/presentation/home_controller.dart';
import '../domain/vaccination.dart';
import 'vaccination_identity.dart';
import 'vaccination_providers.dart';

class VaccinationHistoryScreen extends ConsumerWidget {
  const VaccinationHistoryScreen({
    super.key,
    required this.petId,
    required this.onRegister,
    required this.onOpenVaccination,
  });

  final int petId;
  final VoidCallback onRegister;
  final ValueChanged<int> onOpenVaccination;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messages = AppLocalizations.of(context);
    final identity = ref.watch(vaccinationIdentityProvider(petId));
    final historyProvider = vaccinationHistoryProvider(petId);
    final history = ref.watch(historyProvider);
    final retryHistory = StatusAction(
      label: messages.retry,
      onPressed: () => ref.invalidate(historyProvider),
    );
    final retryIdentity = StatusAction(
      label: messages.retry,
      onPressed: () => ref.invalidate(homeControllerProvider),
    );
    final register = StatusAction(
      label: messages.vaccinationRegister,
      onPressed: onRegister,
    );
    final loading = StatusPanel(
      kind: StatusKind.waiting,
      message: messages.vaccinationLoading,
    );
    final header = <Widget>[
      Semantics(
        header: true,
        child: Text(
          messages.vaccinationHistory,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
      ),
      const SizedBox(height: DesignTokens.space16),
    ];
    final snapshot = identity.when<VaccinationSnapshot?>(
      skipLoadingOnRefresh: false,
      loading: () {
        header.add(loading);
        return null;
      },
      error: (_, _) {
        header.add(
          StatusPanel(
            kind: StatusKind.error,
            message: messages.petDetailFailed,
            action: retryIdentity,
          ),
        );
        return null;
      },
      data: (entry) {
        if (entry == null) {
          header.add(
            StatusPanel(
              kind: StatusKind.error,
              message: messages.petDetailMissing,
              action: retryIdentity,
            ),
          );
          return null;
        }
        header.addAll([
          VaccinationIdentity(entry: entry),
          const SizedBox(height: DesignTokens.space24),
        ]);
        return history.when(
          skipLoadingOnRefresh: false,
          loading: () {
            header.add(loading);
            return null;
          },
          error: (_, _) {
            header.add(
              StatusPanel(
                kind: StatusKind.error,
                message: messages.vaccinationReadFailed,
                action: retryHistory,
              ),
            );
            return null;
          },
          data: (value) => value,
        );
      },
    );

    if (snapshot != null) {
      final hasReadableEntries = snapshot.history.isNotEmpty;
      if (snapshot.unreadableCount > 0) {
        header.add(
          StatusPanel(
            kind: StatusKind.error,
            message: messages.vaccinationPartial(snapshot.unreadableCount),
            action: retryHistory,
          ),
        );
        if (hasReadableEntries) {
          header.addAll([
            const SizedBox(height: DesignTokens.space12),
            Text(messages.vaccinationLimited),
            const SizedBox(height: DesignTokens.space16),
          ]);
        }
      } else if (!hasReadableEntries) {
        header.add(
          StatusPanel(
            kind: StatusKind.information,
            message: messages.vaccinationEmpty,
            action: register,
          ),
        );
      }
      if (hasReadableEntries) {
        header.addAll([
          FilledButton(
            onPressed: onRegister,
            style: FilledButton.styleFrom(
              minimumSize: const Size.square(DesignTokens.minimumTapTarget),
            ),
            child: Text(messages.vaccinationRegister),
          ),
          const SizedBox(height: DesignTokens.space16),
        ]);
      }
    }

    final completedIds = snapshot?.completions
        .map((link) => link.sourceId)
        .toSet();
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(
            DesignTokens.horizontalMargin,
            DesignTokens.space8,
            DesignTokens.horizontalMargin,
            DesignTokens.space24,
          ),
          itemCount: 1 + (snapshot?.history.length ?? 0),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: header,
              );
            }
            final entry = snapshot!.history[index - 1];
            return _VaccinationRow(
              entry: entry,
              ordinal: snapshot.ordinalById[entry.id],
              completed: completedIds!.contains(entry.id),
              onTap: () => onOpenVaccination(entry.id),
            );
          },
        ),
      ),
    );
  }
}

class _VaccinationRow extends StatelessWidget {
  const _VaccinationRow({
    required this.entry,
    required this.ordinal,
    required this.completed,
    required this.onTap,
  });

  final Vaccination entry;
  final VaccinationOrdinal? ordinal;
  final bool completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final messages = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final dates = MaterialLocalizations.of(context);
    String formatDate(String date) =>
        dates.formatCompactDate(DateTime.parse('${date}T00:00:00Z'));

    final position = ordinal;
    final name = position == null
        ? entry.name
        : messages.vaccinationOrdinal(
            entry.name,
            position.position,
            position.total,
          );
    final nextDueOn = entry.nextDueOn;
    final details = [
      messages.vaccinationApplied(formatDate(entry.appliedOn)),
      if (nextDueOn != null) messages.vaccinationDue(formatDate(nextDueOn)),
      if (completed) messages.vaccinationCompleted,
    ];

    return Semantics(
      container: true,
      excludeSemantics: true,
      button: true,
      label: [name, ...details].join('. '),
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
              for (final detail in details)
                Text(detail, style: textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}
