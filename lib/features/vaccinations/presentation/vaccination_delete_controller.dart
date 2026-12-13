import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../domain/vaccination.dart';
import '../domain/vaccination_repository.dart';

final vaccinationDeleteControllerProvider = NotifierProvider.autoDispose
    .family<
      VaccinationDeleteController,
      VaccinationDeleteState,
      VaccinationDeleteRoute
    >(VaccinationDeleteController.new);

/// A separate key for each open detail route.
class VaccinationDeleteRoute {
  VaccinationDeleteRoute({required this.petId, required this.id});

  final int petId;
  final int id;
}

enum VaccinationDeletePhase {
  idle,
  checking,
  confirming,
  deleting,
  deleted,
  missing,
  failed,
}

class VaccinationDeleteState {
  const VaccinationDeleteState._(this.phase, [this.result]);

  final VaccinationDeletePhase phase;
  final VaccinationWriteResult? result;

  bool get canLeave => phase != VaccinationDeletePhase.deleting;
}

class VaccinationDeleteController extends Notifier<VaccinationDeleteState> {
  VaccinationDeleteController(this._route);

  final VaccinationDeleteRoute _route;
  Vaccination? _original;
  Object? _activeAttempt;

  @override
  VaccinationDeleteState build() {
    _original = null;
    _activeAttempt = null;
    return const VaccinationDeleteState._(VaccinationDeletePhase.idle);
  }

  Future<void> request(Vaccination original) async {
    if (!ref.mounted ||
        (state.phase != VaccinationDeletePhase.idle &&
            state.phase != VaccinationDeletePhase.failed) ||
        original.petId != _route.petId ||
        original.id != _route.id) {
      return;
    }
    await _attempt(original);
  }

  void cancel(VaccinationDeleteQuestion question) {
    if (!ref.mounted || !identical(state.result, question)) return;
    _original = null;
    state = const VaccinationDeleteState._(VaccinationDeletePhase.idle);
  }

  Future<void> confirm(VaccinationDeleteQuestion question) async {
    if (!ref.mounted || !identical(state.result, question)) return;
    await _attempt(question.original, approval: question.confirm());
  }

  Future<void> retry() async {
    if (!ref.mounted || state.phase != VaccinationDeletePhase.failed) return;
    final failure = state.result;
    final original = failure is VaccinationConflict
        ? failure.current ?? _original
        : _original;
    if (original != null) await _attempt(original);
  }

  Future<void> _attempt(
    Vaccination original, {
    VaccinationDecisions? approval,
  }) async {
    final token = _activeAttempt = Object();
    _original = original;
    state = VaccinationDeleteState._(
      approval == null
          ? VaccinationDeletePhase.checking
          : VaccinationDeletePhase.deleting,
    );

    final VaccinationWriteResult result;
    try {
      result = await ref
          .read(vaccinationRepositoryProvider)
          .delete(
            _route.petId,
            original,
            approval ?? const VaccinationDecisions(),
          );
    } catch (error, stackTrace) {
      _finish(token, VaccinationStorageFailure(error, stackTrace));
      return;
    }
    _finish(token, result);
  }

  void _finish(Object token, VaccinationWriteResult result) {
    if (!ref.mounted || !identical(_activeAttempt, token)) return;
    _activeAttempt = null;
    final phase = switch (result) {
      VaccinationDeleteQuestion() => VaccinationDeletePhase.confirming,
      VaccinationDeleted() => VaccinationDeletePhase.deleted,
      VaccinationMissing() => VaccinationDeletePhase.missing,
      _ => VaccinationDeletePhase.failed,
    };
    state = VaccinationDeleteState._(phase, result);
  }
}
