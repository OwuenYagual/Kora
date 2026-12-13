import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/theme/design_tokens.dart';
import '../../../shared/widgets/section_layout.dart';
import '../../../shared/widgets/status_panel.dart';
import '../../home/presentation/home_controller.dart';
import '../domain/vaccination.dart';
import '../domain/vaccination_repository.dart';
import 'vaccination_delete_controller.dart';
import 'vaccination_dialogs.dart';
import 'vaccination_identity.dart';
import 'vaccination_providers.dart';

class VaccinationDetailScreen extends ConsumerStatefulWidget {
  const VaccinationDetailScreen({
    super.key,
    required this.petId,
    required this.vaccinationId,
    required this.onEdit,
  });

  final int petId;
  final int vaccinationId;
  final ValueChanged<Vaccination> onEdit;

  @override
  ConsumerState<VaccinationDetailScreen> createState() =>
      _VaccinationDetailScreenState();
}

class _VaccinationDetailScreenState
    extends ConsumerState<VaccinationDetailScreen> {
  late final _deletion = vaccinationDeleteControllerProvider(
    VaccinationDeleteRoute(petId: widget.petId, id: widget.vaccinationId),
  );

  @override
  void initState() {
    super.initState();
    ref.listenManual(_deletion, (previous, next) {
      final result = next.result;
      if (identical(previous?.result, result)) return;
      switch (result) {
        case VaccinationDeleted(:final id):
          Navigator.of(context).pop(id);
        case final VaccinationDeleteQuestion question:
          unawaited(_confirmDeletion(question));
        default:
          break;
      }
    });
  }

  Future<void> _confirmDeletion(VaccinationDeleteQuestion question) async {
    final controller = ref.read(_deletion.notifier);
    final identity = ref.read(vaccinationIdentityProvider(widget.petId));
    final pet = identity.asData?.value;
    if (pet == null || identity.isLoading) {
      controller.cancel(question);
      return;
    }
    final confirmed = await showVaccinationDelete(context, pet, question);
    if (!mounted) return;
    if (confirmed == true) {
      await controller.confirm(question);
    } else {
      controller.cancel(question);
    }
  }

  @override
  Widget build(BuildContext context) {
    final messages = AppLocalizations.of(context);
    final controller = ref.read(_deletion.notifier);
    final deletion = ref.watch(_deletion);
    final phase = deletion.phase;
    final identity = ref.watch(vaccinationIdentityProvider(widget.petId));
    final query = ref.watch(
      vaccinationDetailProvider((
        petId: widget.petId,
        id: widget.vaccinationId,
      )),
    );
    final pet = identity.isLoading ? null : identity.asData?.value;
    final detail = query.isLoading || phase == VaccinationDeletePhase.missing
        ? null
        : query.asData?.value;
    final canAct =
        pet != null &&
        (phase == VaccinationDeletePhase.idle ||
            phase == VaccinationDeletePhase.failed);
    final canChange = canAct && deletion.result is! VaccinationReadBlocked;
    final retryRead = StatusAction(
      label: messages.retry,
      onPressed: () {
        if (ref.read(_deletion).phase == VaccinationDeletePhase.missing) {
          ref.invalidate(_deletion);
        }
        ref.invalidate(vaccinationHistoryProvider(widget.petId));
      },
    );
    final retryIdentity = StatusAction(
      label: messages.retry,
      onPressed: () => ref.invalidate(homeControllerProvider),
    );
    final status = switch (phase) {
      VaccinationDeletePhase.deleting ||
      VaccinationDeletePhase.deleted => StatusPanel(
        kind: StatusKind.waiting,
        message: messages.vaccinationDeleting,
      ),
      VaccinationDeletePhase.checking => StatusPanel(
        kind: StatusKind.waiting,
        message: messages.vaccinationLoading,
      ),
      VaccinationDeletePhase.missing => StatusPanel(
        kind: StatusKind.error,
        message: messages.vaccinationMissing,
        action: retryRead,
      ),
      _ when query.isLoading => StatusPanel(
        kind: StatusKind.waiting,
        message: messages.vaccinationLoading,
      ),
      _ when query.hasError => StatusPanel(
        kind: StatusKind.error,
        message: messages.vaccinationReadFailed,
        action: retryRead,
      ),
      _ when detail == null => StatusPanel(
        kind: StatusKind.error,
        message: messages.vaccinationMissing,
        action: retryRead,
      ),
      VaccinationDeletePhase.failed => StatusPanel(
        kind: StatusKind.error,
        message: switch (deletion.result) {
          VaccinationConflict() => messages.vaccinationChanged,
          VaccinationReadBlocked() => messages.vaccinationReadFailed,
          _ => messages.vaccinationDeleteFailed,
        },
        action: canAct
            ? StatusAction(label: messages.retry, onPressed: controller.retry)
            : null,
      ),
      _ => null,
    };
    final buttonSize = const Size.square(DesignTokens.minimumTapTarget);
    final lockBack =
        !deletion.canLeave || phase == VaccinationDeletePhase.deleted;
    final statusAtActions =
        lockBack ||
        phase == VaccinationDeletePhase.checking ||
        (phase == VaccinationDeletePhase.failed && detail != null);

    return PopScope<int>(
      canPop: !lockBack,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: messages.petBack,
            onPressed: lockBack ? null : () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: SectionLayout(
          title: messages.vaccinationDetail,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (pet != null)
                VaccinationIdentity(entry: pet)
              else if (identity.isLoading)
                StatusPanel(
                  kind: StatusKind.waiting,
                  message: messages.vaccinationLoading,
                )
              else
                StatusPanel(
                  kind: StatusKind.error,
                  message: identity.hasError
                      ? messages.petDetailFailed
                      : messages.petDetailMissing,
                  action: retryIdentity,
                ),
              if (status != null && !statusAtActions) ...[
                const SizedBox(height: DesignTokens.space16),
                status,
              ],
              if (detail != null) ...[
                if (detail.unreadableCount > 0) ...[
                  const SizedBox(height: DesignTokens.space16),
                  StatusPanel(
                    kind: StatusKind.error,
                    message: messages.vaccinationPartial(
                      detail.unreadableCount,
                    ),
                    action: canAct && status == null ? retryRead : null,
                  ),
                ],
                const SizedBox(height: DesignTokens.space24),
                _VaccinationFields(detail: detail),
              ],
            ],
          ),
          actions: detail == null
              ? (statusAtActions ? status : null)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (statusAtActions && status != null) ...[
                      status,
                      const SizedBox(height: DesignTokens.space16),
                    ],
                    FilledButton(
                      onPressed: canChange
                          ? () => widget.onEdit(detail.application)
                          : null,
                      style: FilledButton.styleFrom(minimumSize: buttonSize),
                      child: Text(messages.vaccinationEdit),
                    ),
                    const SizedBox(height: DesignTokens.space8),
                    OutlinedButton(
                      onPressed: canChange
                          ? () => controller.request(detail.application)
                          : null,
                      style: OutlinedButton.styleFrom(minimumSize: buttonSize),
                      child: const Text('Eliminar vacuna'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _VaccinationFields extends StatelessWidget {
  const _VaccinationFields({required this.detail});

  final VaccinationDetail detail;

  @override
  Widget build(BuildContext context) {
    final messages = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    final entry = detail.application;
    final ordinal = detail.ordinal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            ordinal == null
                ? entry.name
                : messages.vaccinationOrdinal(
                    entry.name,
                    ordinal.position,
                    ordinal.total,
                  ),
            style: theme.titleLarge,
          ),
        ),
        const SizedBox(height: DesignTokens.space8),
        Text(
          messages.vaccinationApplied(
            formatVaccinationDate(context, entry.appliedOn),
          ),
        ),
        const SizedBox(height: DesignTokens.space8),
        if (entry.nextDueOn case final date?)
          Text(messages.vaccinationDue(formatVaccinationDate(context, date)))
        else ...[
          Text(messages.vaccinationUpcoming, style: theme.titleMedium),
          Text(messages.petUnknown),
        ],
        if (detail.completedBy case final actual?) ...[
          Text(messages.vaccinationCompleted),
          Text(
            messages.vaccinationActual(
              formatVaccinationDate(context, actual.appliedOn),
            ),
          ),
        ],
        if (entry.notes case final notes?) ...[
          const SizedBox(height: DesignTokens.space16),
          Text(messages.vaccinationNotes, style: theme.titleMedium),
          Text(notes),
        ],
      ],
    );
  }
}
