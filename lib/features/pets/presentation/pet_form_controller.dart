import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../domain/pet_draft.dart';
import '../domain/pet_photo_source.dart';
import '../domain/pet_profile.dart';
import '../domain/pet_repository.dart';

/// Create one key per route and reuse it across rebuilds.
class PetFormRoute {
  PetFormRoute({this.initial});

  final PetProfile? initial;
}

enum PetFormOperation { idle, selectingPhoto, saving }

class PetFormState {
  const PetFormState({
    required this.draft,
    this.operation = PetFormOperation.idle,
    this.fieldErrors = const {},
    this.photoError,
    this.writeResult,
  });

  final PetDraft draft;
  final PetFormOperation operation;
  final Map<PetDraftField, PetDraftError> fieldErrors;
  final PetPhotoFailureReason? photoError;
  final PetWriteResult? writeResult;

  bool get hasChanges => writeResult is! PetWriteSuccess && draft.hasChanges;
  bool get canEdit =>
      operation == PetFormOperation.idle && writeResult is! PetWriteSuccess;
  bool get canLeave => operation != PetFormOperation.saving;

  PetPhoto? get photo => switch (draft.photoChange) {
    KeepPetPhoto() => draft.initial?.photo,
    ReplacePetPhoto(:final photo) => photo,
    RemovePetPhoto() => null,
  };
}

final petFormControllerProvider = NotifierProvider.autoDispose
    .family<PetFormController, PetFormState, PetFormRoute>(
      PetFormController.new,
    );

class PetFormController extends Notifier<PetFormState> {
  PetFormController(this._route);

  final PetFormRoute _route;

  @override
  PetFormState build() {
    final initial = _route.initial;
    if (initial == null) return const PetFormState(draft: PetDraft());

    final subscription = ref
        .read(petRepositoryProvider)
        .watchById(initial.id)
        .listen(
          _acceptProfile,
          // Keep the draft available when refreshing the saved profile fails.
          onError: (Object _, StackTrace _) {},
        );
    ref.onDispose(subscription.cancel);
    return PetFormState(draft: PetDraft.fromProfile(initial));
  }

  void _acceptProfile(PetDetailResult result) {
    if (result case PetDetailFound(:final profile)
        when state.canEdit && !state.hasChanges) {
      final previous = state;
      state = PetFormState(
        draft: PetDraft.fromProfile(profile),
        fieldErrors: previous.fieldErrors,
        photoError: previous.photoError,
        writeResult: previous.writeResult,
      );
    }
  }

  void edit(PetDraft Function(PetDraft draft) change) {
    if (!state.canEdit) return;
    state = PetFormState(draft: change(state.draft));
  }

  Future<void> capturePhoto() => _selectPhoto((source) => source.capture());

  Future<void> pickPhoto() => _selectPhoto((source) => source.pick());

  void removePhoto() =>
      edit((draft) => draft.copyWith(photoChange: const RemovePetPhoto()));

  Future<void> _selectPhoto(
    Future<PetPhotoResult> Function(PetPhotoSource source) select,
  ) async {
    if (!state.canEdit) return;
    final previous = state;
    state = PetFormState(
      draft: previous.draft,
      operation: PetFormOperation.selectingPhoto,
      fieldErrors: previous.fieldErrors,
      writeResult: previous.writeResult,
    );

    PetPhotoResult result;
    try {
      result = await select(ref.read(petPhotoSourceProvider));
    } catch (_) {
      result = const PetPhotoFailed(PetPhotoFailureReason.unavailable);
    }
    if (!ref.mounted) return;

    state = PetFormState(
      draft: switch (result) {
        PetPhotoSelected(:final photo) => previous.draft.copyWith(
          photoChange: ReplacePetPhoto(photo),
        ),
        _ => previous.draft,
      },
      fieldErrors: previous.fieldErrors,
      photoError: switch (result) {
        PetPhotoFailed(:final reason) => reason,
        _ => null,
      },
      writeResult: previous.writeResult,
    );
  }

  Future<void> submit() async {
    if (!state.canEdit) return;
    final draft = state.draft;
    state = PetFormState(draft: draft, operation: PetFormOperation.saving);
    final result = await _save(draft);
    if (!ref.mounted) return;

    state = PetFormState(
      draft: draft,
      fieldErrors: switch (result) {
        PetWriteInvalid(:final validation) => validation.errors,
        _ => const {},
      },
      writeResult: result,
    );
  }

  Future<PetWriteResult> _save(PetDraft draft) async {
    try {
      final repository = ref.read(petRepositoryProvider);
      final id = _route.initial?.id;
      return id == null
          ? await repository.create(draft)
          : await repository.update(id, draft);
    } catch (_) {
      return const PetWriteFailure(PetWriteFailureReason.storage);
    }
  }
}
