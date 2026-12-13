import 'package:characters/characters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/features/vaccinations/domain/vaccination.dart';
import 'package:kora/features/vaccinations/domain/vaccination_draft.dart';

void main() {
  var today = DateTime(2024, 12, 31, 23, 59);

  VaccinationDraftValidation validate(
    VaccinationDraft draft, {
    String? birthDate,
  }) => draft.validate(
    countGraphemes: (text) => text.characters.length,
    localToday: () => today,
    birthDate: birthDate,
  );

  VaccinationDraft dated(String applied, {String due = ''}) =>
      VaccinationDraft(name: 'Triple', appliedOn: applied, nextDueOn: due);

  setUp(() => today = DateTime(2024, 12, 31, 23, 59));

  test('trims outer whitespace and makes blank optionals null', () {
    final result = validate(
      const VaccinationDraft(
        name: '  Triple  felina  ',
        appliedOn: ' 2024-02-29 ',
        nextDueOn: '  ',
        notes: '\n\t',
      ),
    ) as ValidatedVaccinationDraft;
    expect(result.name, 'Triple  felina');
    expect(result.appliedOn, '2024-02-29');
    expect(result.nextDueOn, isNull);
    expect(result.notes, isNull);
  });

  test('checks 0, 1, 80 and 81 graphemes and preserves the original text', () {
    const emoji = '👩🏽‍⚕️';
    for (final length in [0, 1, 80, 81]) {
      final draft = VaccinationDraft(
        name: '  ${emoji * length}  ',
        appliedOn: ' 2024-02-29 ',
        notes: '  observación  ',
      );
      final result = validate(draft);
      switch (length) {
        case 0:
          expect(
            (result as VaccinationDraftErrors).name,
            VaccinationFieldError.required,
          );
        case 81:
          expect(
            (result as VaccinationDraftErrors).name,
            VaccinationFieldError.tooLong,
          );
        default:
          expect((result as ValidatedVaccinationDraft).name, emoji * length);
      }
      expect(draft.name, '  ${emoji * length}  ');
      expect(draft.appliedOn, ' 2024-02-29 ');
      expect(draft.notes, '  observación  ');
    }
  });

  test('validates both required fields and the 500-grapheme notes limit', () {
    const grapheme = 'e\u0301';
    final accepted = validate(
      VaccinationDraft(
        name: 'Triple',
        appliedOn: '2024-02-29',
        notes: ' ${grapheme * 500} ',
      ),
    ) as ValidatedVaccinationDraft;
    expect(accepted.notes, grapheme * 500);

    final draft = VaccinationDraft(
      name: '',
      appliedOn: ' ',
      notes: ' ${grapheme * 501} ',
    );
    final errors = validate(draft) as VaccinationDraftErrors;
    expect(errors.name, VaccinationFieldError.required);
    expect(errors.appliedOn, VaccinationFieldError.required);
    expect(errors.notes, VaccinationFieldError.tooLong);
    expect(draft.notes, ' ${grapheme * 501} ');
  });

  test('includes birth and today, and allows an unknown birth date', () {
    const birth = '2020-02-29';
    expect(
      validate(dated(birth), birthDate: birth),
      isA<ValidatedVaccinationDraft>(),
    );
    expect(
      validate(dated('2024-12-31'), birthDate: birth),
      isA<ValidatedVaccinationDraft>(),
    );
    final before = validate(
      dated('2020-02-28'),
      birthDate: birth,
    ) as VaccinationDraftErrors;
    expect(before.appliedOn, VaccinationFieldError.beforeBirth);
    expect(validate(dated('2020-02-28')), isA<ValidatedVaccinationDraft>());
    final future = validate(dated('2025-01-01')) as VaccinationDraftErrors;
    expect(future.appliedOn, VaccinationFieldError.future);
  });

  test('requires exact calendar components on both date fields', () {
    for (final date in [
      '2023-02-29',
      '2024-04-31',
      '2024-13-01',
      '2024-12-00',
      '0000-01-01',
      '2024-2-09',
      '2024-02-09T00:00:00Z',
      '2024-02-09+05:00',
    ]) {
      final applied = validate(dated(date)) as VaccinationDraftErrors;
      expect(
        applied.appliedOn,
        VaccinationFieldError.invalidDate,
        reason: date,
      );
      final due =
          validate(dated('2020-01-01', due: date)) as VaccinationDraftErrors;
      expect(due.nextDueOn, VaccinationFieldError.invalidDate, reason: date);
    }
    expect(validate(dated('2024-02-29')), isA<ValidatedVaccinationDraft>());
  });

  test('revalidates the due date when the applied date changes', () {
    const due = '2024-03-01';
    final valid = validate(
      dated('2024-02-29', due: ' $due '),
    ) as ValidatedVaccinationDraft;
    expect(valid.nextDueOn, due);
    for (final applied in [due, '2024-03-02']) {
      final errors =
          validate(dated(applied, due: due)) as VaccinationDraftErrors;
      expect(errors.appliedOn, isNull);
      expect(errors.nextDueOn, VaccinationFieldError.dueNotAfterApplication);
    }
    expect(
      validate(dated('2024-12-31', due: '2025-01-01')),
      isA<ValidatedVaccinationDraft>(),
    );
  });

  test('reads the current civil day for each save and keeps stored days stable', () {
    final draft = dated('2025-01-01', due: '2025-02-01');
    expect(
      (validate(draft) as VaccinationDraftErrors).appliedOn,
      VaccinationFieldError.future,
    );
    // The injected day is already the calendar day selected by the local clock.
    today = DateTime.utc(2025, 1, 1, 0, 1);
    final validated = validate(draft) as ValidatedVaccinationDraft;
    final stored = Vaccination(
      id: 7,
      petId: 9,
      name: validated.name,
      appliedOn: validated.appliedOn,
      nextDueOn: validated.nextDueOn,
    );
    today = DateTime(2024, 12, 31, 19, 1);
    expect(
      (validate(draft) as VaccinationDraftErrors).appliedOn,
      VaccinationFieldError.future,
    );
    expect(
      (validate(
        draft,
        birthDate: '2025-01-02',
      ) as VaccinationDraftErrors).appliedOn,
      VaccinationFieldError.beforeBirth,
    );
    expect(isCanonicalCivilDate(stored.appliedOn), isTrue);
    expect(stored.appliedOn, '2025-01-01');
    expect(stored.nextDueOn, '2025-02-01');
  });
}
