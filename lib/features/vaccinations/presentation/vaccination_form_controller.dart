import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../domain/vaccination.dart';
import '../domain/vaccination_draft.dart';
import '../domain/vaccination_repository.dart';

final vaccinationFormControllerProvider = NotifierProvider.autoDispose
    .family<
      VaccinationFormController,
      VaccinationFormState,
      VaccinationFormRoute
    >(VaccinationFormController.new);

/// Each route creates its own key, including two routes for the same pet.
class VaccinationFormRoute {
  VaccinationFormRoute({required this.petId, this.original});

  final int petId;
  final Vaccination? original;
}

class VaccinationFormState {
  const VaccinationFormState._({
    required this.original,
    required this.draft,
    this.isSaving = false,
    this.result,
  });

  final Vaccination? original;
  final VaccinationDraft draft;
  final bool isSaving;
  final VaccinationWriteResult? result;

  bool get canLeave => !isSaving;
  bool get isDirty =>
      result is! VaccinationSaved &&
      !_sameDraft(draft, _initialDraft(original));
}

class VaccinationFormController extends Notifier<VaccinationFormState> {
  VaccinationFormController(this._route);

  final VaccinationFormRoute _route;
  VaccinationDecisions _decisions = const VaccinationDecisions();
  Object? _activeWrite;

  @override
  VaccinationFormState build() {
    _activeWrite = null;
    _decisions = const VaccinationDecisions();
    return VaccinationFormState._(
      original: _route.original,
      draft: _initialDraft(_route.original),
    );
  }

  void changeDraft(VaccinationDraft draft) {
    if (!ref.mounted ||
        state.isSaving ||
        state.result is VaccinationSaved ||
        _sameDraft(state.draft, draft)) {
      return;
    }
    _decisions = const VaccinationDecisions();
    final result = state.result;
    state = VaccinationFormState._(
      original: state.original,
      draft: draft,
      result: result is VaccinationConflict && result.current != null
          ? result
          : null,
    );
  }

  Future<void> save() async {
    if (!ref.mounted ||
        state.isSaving ||
        state.result is VaccinationQuestion ||
        state.result is VaccinationConflict ||
        state.result is VaccinationSaved) {
      return;
    }
    await _write();
  }

  void review(VaccinationQuestion question) {
    if (!ref.mounted || !identical(state.result, question)) return;
    _reset(state.original);
  }

  /// Retains the draft and uses the newly reviewed record for future attempts.
  void reviewConflict(VaccinationConflict conflict) {
    if (!ref.mounted || !identical(state.result, conflict)) return;
    _reset(conflict.current ?? state.original);
  }

  Future<void> saveAnyway(VaccinationDuplicateQuestion question) =>
      _answer(question, question.approve);

  Future<void> skipForecast(VaccinationForecastQuestion question) =>
      _answer(question, question.skip);

  Future<void> chooseForecast(
    VaccinationForecastQuestion question,
    int sourceId,
  ) => _answer(question, () => question.choose(sourceId));

  Future<void> confirmUnlink(VaccinationUnlinkQuestion question) =>
      _answer(question, question.confirm);

  void _reset(Vaccination? original) {
    _decisions = const VaccinationDecisions();
    state = VaccinationFormState._(original: original, draft: state.draft);
  }

  Future<void> _answer(
    VaccinationQuestion question,
    VaccinationDecisions Function() response,
  ) async {
    if (!ref.mounted || !identical(state.result, question)) return;
    _decisions = response();
    await _write();
  }

  Future<void> _write() async {
    final token = _activeWrite = Object();
    final previous = state;
    state = VaccinationFormState._(
      original: previous.original,
      draft: previous.draft,
      isSaving: true,
    );

    final original = previous.original;
    final draft = previous.draft;
    final VaccinationWriteResult result;
    try {
      final repository = ref.read(vaccinationRepositoryProvider);
      result = await (original == null
          ? repository.create(_route.petId, draft, _decisions)
          : repository.update(_route.petId, original, draft, _decisions));
    } catch (error, stackTrace) {
      _finish(token, previous, VaccinationStorageFailure(error, stackTrace));
      return;
    }
    _finish(token, previous, result);
  }

  void _finish(
    Object token,
    VaccinationFormState previous,
    VaccinationWriteResult result,
  ) {
    if (!ref.mounted || !identical(_activeWrite, token)) return;
    _activeWrite = null;
    state = VaccinationFormState._(
      original: previous.original,
      draft: previous.draft,
      result: result,
    );
  }
}

VaccinationDraft _initialDraft(Vaccination? original) => VaccinationDraft(
  name: original?.name ?? '',
  appliedOn: original?.appliedOn ?? '',
  nextDueOn: original?.nextDueOn ?? '',
  notes: original?.notes ?? '',
);

bool _sameDraft(VaccinationDraft first, VaccinationDraft second) =>
    first.name == second.name &&
    first.appliedOn == second.appliedOn &&
    first.nextDueOn == second.nextDueOn &&
    first.notes == second.notes;
