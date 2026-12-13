import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/theme/design_tokens.dart';
import '../../../shared/widgets/section_layout.dart';
import '../../../shared/widgets/status_panel.dart';
import '../domain/pet_draft.dart';
import '../domain/pet_photo_source.dart';
import '../domain/pet_profile.dart';
import '../domain/pet_repository.dart';
import 'pet_form_controller.dart';

enum _PhotoAction { capture, pick }

class PetFormScreen extends ConsumerStatefulWidget {
  const PetFormScreen({super.key, this.initial});

  final PetProfile? initial;

  @override
  ConsumerState<PetFormScreen> createState() => _PetFormScreenState();
}

class _PetFormScreenState extends ConsumerState<PetFormScreen> {
  late final _provider = petFormControllerProvider(
    PetFormRoute(initial: widget.initial),
  );
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _otherSpecies = TextEditingController(
    text: widget.initial?.otherSpecies,
  );
  late final _breed = TextEditingController(text: widget.initial?.breed);
  late final _birthDate = TextEditingController(
    text: widget.initial?.birthDate,
  );
  bool _confirmingDiscard = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(_provider, (previous, state) {
      _syncText(_name, state.draft.name);
      _syncText(_otherSpecies, state.draft.otherSpecies);
      _syncText(_breed, state.draft.breed);
      _syncText(_birthDate, state.draft.birthDate);
      if (state.writeResult case PetWriteSuccess(:final id)
          when previous?.writeResult is! PetWriteSuccess) {
        Navigator.of(context).pop(id);
      }
    });
  }

  static void _syncText(TextEditingController controller, String next) {
    if (controller.text == next) return;
    controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _otherSpecies.dispose();
    _breed.dispose();
    _birthDate.dispose();
    super.dispose();
  }

  Future<void> _confirmDiscard() async {
    final state = ref.read(_provider);
    if (!state.canLeave || !state.hasChanges || _confirmingDiscard) return;

    _confirmingDiscard = true;
    final messages = AppLocalizations.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(messages.petDiscardTitle),
        content: Text(messages.petDiscardMessage),
        scrollable: true,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(messages.petKeepEditing),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(messages.petDiscard),
          ),
        ],
      ),
    );
    _confirmingDiscard = false;
    if (mounted && discard == true && ref.read(_provider).canLeave) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _choosePhoto() async {
    final messages = AppLocalizations.of(context);
    final selection = await showModalBottomSheet<_PhotoAction>(
      context: context,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton(
                onPressed: () =>
                    Navigator.of(context).pop(_PhotoAction.capture),
                child: Text(messages.petCapturePhoto),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(_PhotoAction.pick),
                child: Text(messages.petPickPhoto),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || selection == null) return;
    final controller = ref.read(_provider.notifier);
    switch (selection) {
      case _PhotoAction.capture:
        await controller.capturePhoto();
      case _PhotoAction.pick:
        await controller.pickPhoto();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    final controller = ref.read(_provider.notifier);
    final messages = AppLocalizations.of(context);
    final draft = state.draft;
    final canEdit = state.canEdit;

    String? fieldError(PetDraftField field) =>
        switch (state.fieldErrors[field]) {
          PetDraftError.missing => messages.petRequiredError,
          PetDraftError.tooLong => messages.petLengthError,
          PetDraftError.invalidDate => messages.petInvalidDate,
          PetDraftError.futureDate => messages.petFutureDate,
          null => null,
        };

    void submit() {
      FocusScope.of(context).unfocus();
      controller.submit();
    }

    final form = Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: messages.petBack,
          icon: const Icon(Icons.arrow_back),
          onPressed: state.canLeave
              ? () => Navigator.of(context).maybePop()
              : null,
        ),
      ),
      body: SectionLayout(
        title: widget.initial == null ? messages.petRegister : messages.petEdit,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PetField(
              label: messages.petRequiredField(messages.petName),
              child: TextField(
                key: const ValueKey('pet-name'),
                controller: _name,
                enabled: canEdit,
                textCapitalization: TextCapitalization.words,
                decoration: _decoration(fieldError(PetDraftField.name)),
                onChanged: (text) =>
                    controller.edit((draft) => draft.copyWith(name: text)),
              ),
            ),
            _PetField(
              label: messages.petRequiredField(messages.petSpecies),
              child: _PetSelect<PetSpecies>(
                controlKey: const ValueKey('pet-species'),
                value: draft.species,
                hint: messages.petChooseSpecies,
                error: fieldError(PetDraftField.species),
                options: {
                  PetSpecies.dog: messages.petSpeciesDog,
                  PetSpecies.cat: messages.petSpeciesCat,
                  PetSpecies.other: messages.petSpeciesOther,
                },
                onChanged: canEdit
                    ? (value) => controller.edit(
                        (draft) => draft.copyWith(species: () => value),
                      )
                    : null,
              ),
            ),
            if (draft.species == PetSpecies.other)
              _PetField(
                label: messages.petRequiredField(messages.petOtherSpecies),
                child: TextField(
                  key: const ValueKey('pet-other-species'),
                  controller: _otherSpecies,
                  enabled: canEdit,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _decoration(
                    fieldError(PetDraftField.otherSpecies),
                  ),
                  onChanged: (text) => controller.edit(
                    (draft) => draft.copyWith(otherSpecies: text),
                  ),
                ),
              ),
            _PetField(
              label: messages.petBreed,
              child: TextField(
                key: const ValueKey('pet-breed'),
                controller: _breed,
                enabled: canEdit,
                decoration: _decoration(fieldError(PetDraftField.breed)),
                onChanged: (text) =>
                    controller.edit((draft) => draft.copyWith(breed: text)),
              ),
            ),
            _PetField(
              label: messages.petSex,
              child: _PetSelect<PetSex>(
                value: draft.sex,
                hint: messages.petUnknown,
                options: {
                  null: messages.petUnknown,
                  PetSex.male: messages.petSexMale,
                  PetSex.female: messages.petSexFemale,
                },
                onChanged: canEdit
                    ? (value) => controller.edit(
                        (draft) => draft.copyWith(sex: () => value),
                      )
                    : null,
              ),
            ),
            _PetField(
              label: messages.petBirthDateInput,
              child: TextField(
                key: const ValueKey('pet-birth-date'),
                controller: _birthDate,
                enabled: canEdit,
                keyboardType: TextInputType.datetime,
                decoration: _decoration(fieldError(PetDraftField.birthDate)),
                onChanged: (text) =>
                    controller.edit((draft) => draft.copyWith(birthDate: text)),
              ),
            ),
            _PhotoField(
              photo: state.photo,
              error: state.photoError,
              onChoose: canEdit ? _choosePhoto : null,
              onRemove: canEdit ? controller.removePhoto : null,
            ),
          ],
        ),
        actions: switch (state.operation) {
          PetFormOperation.saving => StatusPanel(
            kind: StatusKind.waiting,
            message: messages.petSaving,
          ),
          _ when state.writeResult is PetWriteFailure => StatusPanel(
            kind: StatusKind.error,
            message: messages.petSaveFailed,
            action: StatusAction(label: messages.retry, onPressed: submit),
          ),
          _ => FilledButton(
            onPressed: canEdit ? submit : null,
            child: Text(messages.petSave),
          ),
        },
      ),
    );
    return PopScope<int>(
      canPop: state.canLeave && !state.hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          form,
          // Cupertino disables its route gesture when PopScope blocks popping.
          if (state.canLeave &&
              state.hasChanges &&
              Theme.of(context).platform == TargetPlatform.iOS)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 20,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                excludeFromSemantics: true,
                onHorizontalDragEnd: (details) {
                  if (details.globalPosition.dx >=
                      DesignTokens.minimumTapTarget) {
                    _confirmDiscard();
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}

InputDecoration _decoration(String? error) => InputDecoration(
  border: const OutlineInputBorder(),
  error: error == null ? null : Text(error),
);

class _PetField extends StatelessWidget {
  const _PetField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Text(label, style: Theme.of(context).textTheme.titleMedium),
          ),
          const SizedBox(height: 4),
          Semantics(label: label, child: child),
        ],
      ),
    );
  }
}

class _PetSelect<T> extends StatelessWidget {
  const _PetSelect({
    this.controlKey,
    this.error,
    required this.value,
    required this.hint,
    required this.options,
    required this.onChanged,
  });

  final Key? controlKey;
  final String? error;
  final T? value;
  final String hint;
  final Map<T?, String> options;
  final ValueChanged<T?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: _decoration(error).copyWith(enabled: onChanged != null),
      child: DropdownButtonHideUnderline(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: DesignTokens.minimumTapTarget,
          ),
          child: DropdownButton<T>(
            key: controlKey,
            value: value,
            hint: Text(hint),
            isExpanded: true,
            itemHeight: null,
            onChanged: onChanged,
            items: [
              for (final MapEntry(key: value, value: label) in options.entries)
                DropdownMenuItem<T>(
                  value: value,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: DesignTokens.minimumTapTarget,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(label),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoField extends StatelessWidget {
  const _PhotoField({
    required this.photo,
    required this.error,
    required this.onChoose,
    required this.onRemove,
  });

  final PetPhoto? photo;
  final PetPhotoFailureReason? error;
  final VoidCallback? onChoose;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final messages = AppLocalizations.of(context);
    final current = photo;
    final failure = switch (error) {
      PetPhotoFailureReason.permissionDenied => messages.petPhotoDenied,
      PetPhotoFailureReason.unavailable => messages.petPhotoUnavailable,
      PetPhotoFailureReason.unreadable => messages.petPhotoUnreadable,
      null => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (current != null) ...[
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: Image.memory(
              current.photoJpeg,
              width: double.infinity,
              fit: BoxFit.contain,
              semanticLabel: messages.petPhoto,
              errorBuilder: (_, _, _) => Text(messages.petPhotoUnreadable),
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (failure != null)
          StatusPanel(kind: StatusKind.error, message: failure),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: onChoose,
              child: Text(
                current == null
                    ? messages.petAddPhoto
                    : messages.petReplacePhoto,
              ),
            ),
            if (current != null)
              TextButton(
                onPressed: onRemove,
                child: Text(messages.petRemovePhoto),
              ),
          ],
        ),
      ],
    );
  }
}
