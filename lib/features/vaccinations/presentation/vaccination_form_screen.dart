import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/theme/design_tokens.dart';
import '../../../shared/widgets/section_layout.dart';
import '../../../shared/widgets/status_panel.dart';
import '../../home/presentation/home_controller.dart';
import '../domain/vaccination.dart';
import '../domain/vaccination_draft.dart';
import '../domain/vaccination_repository.dart';
import 'vaccination_dialogs.dart';
import 'vaccination_form_controller.dart';
import 'vaccination_identity.dart';
import 'vaccination_providers.dart';

class VaccinationFormScreen extends ConsumerStatefulWidget {
  const VaccinationFormScreen({super.key, required this.petId, this.original});

  final int petId;
  final Vaccination? original;

  @override
  ConsumerState<VaccinationFormScreen> createState() =>
      _VaccinationFormScreenState();
}

class _VaccinationFormScreenState extends ConsumerState<VaccinationFormScreen> {
  late final _provider = vaccinationFormControllerProvider(
    VaccinationFormRoute(petId: widget.petId, original: widget.original),
  );
  late final _name = _FormInput(widget.original?.name);
  late final _applied = _FormInput(widget.original?.appliedOn);
  late final _due = _FormInput(widget.original?.nextDueOn);
  late final _notes = _FormInput(widget.original?.notes);
  FocusNode? _lastFieldFocus;
  bool _confirmingDiscard = false;

  @override
  void initState() {
    super.initState();
    for (final input in [_name, _applied, _due, _notes]) {
      input.focus.addListener(() {
        if (input.focus.hasFocus) _lastFieldFocus = input.focus;
      });
    }
    ref.listenManual(_provider, (previous, next) {
      final result = next.result;
      if (identical(previous?.result, result)) return;
      switch (result) {
        case VaccinationSaved(:final id):
          Navigator.of(context).pop(id);
        case final VaccinationQuestion question:
          unawaited(_ask(question));
        case VaccinationInvalid(:final errors):
          final input = errors.name != null
              ? _name
              : errors.appliedOn != null
              ? _applied
              : errors.nextDueOn != null
              ? _due
              : _notes;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !identical(ref.read(_provider).result, result)) {
              return;
            }
            if (input.focus.context case final fieldContext?) {
              unawaited(Scrollable.ensureVisible(fieldContext));
            }
          });
        default:
          break;
      }
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _applied.dispose();
    _due.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _updateDraft(String _) {
    ref
        .read(_provider.notifier)
        .changeDraft(
          VaccinationDraft(
            name: _name.text.text,
            appliedOn: _applied.text.text,
            nextDueOn: _due.text.text,
            notes: _notes.text.text,
          ),
        );
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    unawaited(ref.read(_provider.notifier).save());
  }

  Future<void> _requestExit() async {
    final state = ref.read(_provider);
    if (!state.canLeave ||
        state.result is VaccinationQuestion ||
        _confirmingDiscard) {
      return;
    }
    if (!state.isDirty) {
      Navigator.of(context).pop();
      return;
    }

    _confirmingDiscard = true;
    final focused = FocusManager.instance.primaryFocus;
    final discard = await showVaccinationDiscard(context);
    _confirmingDiscard = false;
    if (!mounted) return;
    if (discard == true && ref.read(_provider).canLeave) {
      Navigator.of(context).pop();
    } else {
      focused?.requestFocus();
    }
  }

  Future<void> _ask(VaccinationQuestion question) async {
    late final Future<void> Function()? accept;
    final controller = ref.read(_provider.notifier);
    switch (question) {
      case VaccinationDuplicateQuestion():
        final confirmed = await showVaccinationDuplicate(context, question);
        accept = confirmed == true
            ? () => controller.saveAnyway(question)
            : null;
      case VaccinationForecastQuestion():
        final answer = await showVaccinationForecast(context, question);
        accept = switch (answer) {
          null => null,
          (sourceId: null) => () => controller.skipForecast(question),
          (sourceId: final int id) => () => controller.chooseForecast(
            question,
            id,
          ),
        };
      case VaccinationUnlinkQuestion():
        final confirmed = await showVaccinationUnlink(context, question);
        accept = confirmed == true
            ? () => controller.confirmUnlink(question)
            : null;
      case VaccinationDeleteQuestion():
        return;
    }
    if (!mounted) return;
    if (accept != null) {
      await accept();
    } else {
      controller.review(question);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ref.read(_provider).result == null) {
          _lastFieldFocus?.requestFocus();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    final messages = AppLocalizations.of(context);
    final identity = ref.watch(vaccinationIdentityProvider(widget.petId));
    final ready =
        !identity.isLoading && !identity.hasError && identity.value != null;
    final retryIdentity = StatusAction(
      label: messages.retry,
      onPressed: () => ref.invalidate(homeControllerProvider),
    );
    final retrySave = StatusAction(label: messages.retry, onPressed: _submit);
    final result = state.result;
    final errors = result is VaccinationInvalid ? result.errors : null;
    final busy =
        state.isSaving ||
        result is VaccinationQuestion ||
        result is VaccinationSaved;

    String? errorText(VaccinationFieldError? error, {String? lengthMessage}) =>
        switch (error) {
          VaccinationFieldError.required => messages.petRequiredError,
          VaccinationFieldError.tooLong => lengthMessage,
          VaccinationFieldError.invalidDate => messages.petInvalidDate,
          VaccinationFieldError.beforeBirth => messages.vaccinationBeforeBirth,
          VaccinationFieldError.future => messages.petFutureDate,
          VaccinationFieldError.dueNotAfterApplication =>
            messages.vaccinationDueInvalid,
          null => null,
        };

    final operation = switch (result) {
      _ when state.isSaving => StatusPanel(
        kind: StatusKind.waiting,
        message: messages.petSaving,
      ),
      VaccinationConflict() => StatusPanel(
        kind: StatusKind.error,
        message: messages.vaccinationChanged,
        action: StatusAction(
          label: messages.vaccinationReview,
          onPressed: () => ref.read(_provider.notifier).reviewConflict(result),
        ),
      ),
      VaccinationStorageFailure() ||
      VaccinationReadBlocked() ||
      VaccinationMissing() => StatusPanel(
        kind: StatusKind.error,
        message: switch (result) {
          VaccinationReadBlocked() => messages.vaccinationReadFailed,
          VaccinationMissing() => messages.vaccinationMissing,
          _ => messages.vaccinationSaveFailed,
        },
        action: ready ? retrySave : null,
      ),
      _ => FilledButton(
        onPressed: ready && !busy ? _submit : null,
        style: FilledButton.styleFrom(
          minimumSize: const Size.square(DesignTokens.minimumTapTarget),
        ),
        child: Text(messages.petSave),
      ),
    };

    return PopScope<int>(
      canPop: !busy && !state.isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_requestExit());
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: messages.petBack,
            onPressed: busy ? null : _requestExit,
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: SectionLayout(
          title: widget.original == null
              ? messages.vaccinationRegister
              : messages.vaccinationEdit,
          child: Form(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                identity.when(
                  skipLoadingOnRefresh: false,
                  loading: () => StatusPanel(
                    kind: StatusKind.waiting,
                    message: messages.vaccinationLoading,
                  ),
                  error: (_, _) => StatusPanel(
                    kind: StatusKind.error,
                    message: messages.petDetailFailed,
                    action: retryIdentity,
                  ),
                  data: (entry) => entry == null
                      ? StatusPanel(
                          kind: StatusKind.error,
                          message: messages.petDetailMissing,
                          action: retryIdentity,
                        )
                      : VaccinationIdentity(entry: entry),
                ),
                const SizedBox(height: DesignTokens.space24),
                _field(
                  key: 'vaccination-name',
                  label: messages.petRequiredField(messages.vaccinationName),
                  input: _name,
                  enabled: !busy,
                  error: errorText(
                    errors?.name,
                    lengthMessage: messages.petLengthError,
                  ),
                  capitalization: TextCapitalization.sentences,
                ),
                _field(
                  key: 'vaccination-applied',
                  label: messages.petRequiredField(
                    messages.vaccinationAppliedInput,
                  ),
                  input: _applied,
                  enabled: !busy,
                  error: errorText(errors?.appliedOn),
                  keyboard: TextInputType.datetime,
                ),
                _field(
                  key: 'vaccination-due',
                  label: messages.vaccinationDueInput,
                  input: _due,
                  enabled: !busy,
                  error: errorText(errors?.nextDueOn),
                  keyboard: TextInputType.datetime,
                ),
                _field(
                  key: 'vaccination-notes',
                  label: messages.vaccinationNotes,
                  input: _notes,
                  enabled: !busy,
                  error: errorText(
                    errors?.notes,
                    lengthMessage: messages.vaccinationNotesLength,
                  ),
                  capitalization: TextCapitalization.sentences,
                  keyboard: TextInputType.multiline,
                  maxLines: 4,
                ),
              ],
            ),
          ),
          actions: operation,
        ),
      ),
    );
  }

  Widget _field({
    required String key,
    required String label,
    required _FormInput input,
    required bool enabled,
    required String? error,
    TextCapitalization capitalization = TextCapitalization.none,
    TextInputType? keyboard,
    int maxLines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: DesignTokens.space16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(label, style: Theme.of(context).textTheme.titleMedium),
        ),
        const SizedBox(height: DesignTokens.space4),
        Semantics(
          label: label,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: DesignTokens.minimumTapTarget,
            ),
            child: TextFormField(
              key: ValueKey(key),
              controller: input.text,
              focusNode: input.focus,
              enabled: enabled,
              keyboardType: keyboard,
              textCapitalization: capitalization,
              minLines: maxLines == 1 ? 1 : 2,
              maxLines: maxLines,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                error: error == null
                    ? null
                    : Semantics(liveRegion: true, child: Text(error)),
              ),
              onChanged: _updateDraft,
            ),
          ),
        ),
      ],
    ),
  );
}

class _FormInput {
  _FormInput(String? initial) : text = TextEditingController(text: initial);

  final TextEditingController text;
  final FocusNode focus = FocusNode();

  void dispose() {
    text.dispose();
    focus.dispose();
  }
}
