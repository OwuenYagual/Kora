import 'vaccination.dart';

class VaccinationDraft {
  const VaccinationDraft({
    this.name = '',
    this.appliedOn = '',
    this.nextDueOn = '',
    this.notes = '',
  });

  final String name;
  final String appliedOn;
  final String nextDueOn;
  final String notes;

  /// [birthDate], when known, is in canonical civil format. [localToday]
  /// supplies the current local calendar components at the time of validation.
  VaccinationDraftValidation validate({
    required int Function(String) countGraphemes,
    required DateTime Function() localToday,
    required String? birthDate,
  }) {
    final trimmedName = name.trim();
    final applied = appliedOn.trim();
    final due = nextDueOn.trim();
    final trimmedNotes = notes.trim();

    final nameError = trimmedName.isEmpty
        ? VaccinationFieldError.required
        : countGraphemes(trimmedName) > 80
        ? VaccinationFieldError.tooLong
        : null;
    final notesError = countGraphemes(trimmedNotes) > 500
        ? VaccinationFieldError.tooLong
        : null;

    final appliedIsCanonical = isCanonicalCivilDate(applied);
    VaccinationFieldError? appliedError;
    if (applied.isEmpty) {
      appliedError = VaccinationFieldError.required;
    } else if (!appliedIsCanonical) {
      appliedError = VaccinationFieldError.invalidDate;
    } else if (birthDate != null && applied.compareTo(birthDate) < 0) {
      appliedError = VaccinationFieldError.beforeBirth;
    } else if (applied.compareTo(_civilDay(localToday())) > 0) {
      appliedError = VaccinationFieldError.future;
    }

    VaccinationFieldError? dueError;
    if (due.isNotEmpty) {
      if (!isCanonicalCivilDate(due)) {
        dueError = VaccinationFieldError.invalidDate;
      } else if (appliedIsCanonical && due.compareTo(applied) <= 0) {
        dueError = VaccinationFieldError.dueNotAfterApplication;
      }
    }

    if (nameError != null ||
        appliedError != null ||
        dueError != null ||
        notesError != null) {
      return VaccinationDraftErrors(
        name: nameError,
        appliedOn: appliedError,
        nextDueOn: dueError,
        notes: notesError,
      );
    }
    return ValidatedVaccinationDraft._(
      name: trimmedName,
      appliedOn: applied,
      nextDueOn: due.isEmpty ? null : due,
      notes: trimmedNotes.isEmpty ? null : trimmedNotes,
    );
  }
}

String _civilDay(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

enum VaccinationFieldError {
  required,
  tooLong,
  invalidDate,
  beforeBirth,
  future,
  dueNotAfterApplication,
}

sealed class VaccinationDraftValidation {
  const VaccinationDraftValidation();
}

final class ValidatedVaccinationDraft extends VaccinationDraftValidation {
  const ValidatedVaccinationDraft._({
    required this.name,
    required this.appliedOn,
    required this.nextDueOn,
    required this.notes,
  });

  final String name;
  final String appliedOn;
  final String? nextDueOn;
  final String? notes;
}

final class VaccinationDraftErrors extends VaccinationDraftValidation {
  const VaccinationDraftErrors({
    this.name,
    this.appliedOn,
    this.nextDueOn,
    this.notes,
  });

  final VaccinationFieldError? name;
  final VaccinationFieldError? appliedOn;
  final VaccinationFieldError? nextDueOn;
  final VaccinationFieldError? notes;
}
