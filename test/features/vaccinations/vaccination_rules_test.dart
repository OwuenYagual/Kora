import 'package:flutter_test/flutter_test.dart';
import 'package:kora/features/vaccinations/domain/vaccination.dart';
import 'package:kora/features/vaccinations/domain/vaccination_rules.dart';

Vaccination _dose(
  int id,
  String applied, {
  int pet = 1,
  String name = 'Triple',
  String? due,
  String? notes,
}) => Vaccination(
  id: id,
  petId: pet,
  name: name,
  appliedOn: applied,
  nextDueOn: due,
  notes: notes,
);

Iterable<int> _ids(Iterable<Vaccination> entries) =>
    entries.map((entry) => entry.id);

void main() {
  test('orders history and groups only same-pet, same-day name matches', () {
    const day = '2024-01-01';
    final snapshot = deriveVaccinationSnapshot(
      petId: 1,
      entries: [
        _dose(1, day, name: '  Tétanos  felino  '),
        _dose(2, day, pet: 2, name: 'Tétanos  felino'),
        _dose(3, day, name: 'TÉTANOS  FELINO'),
        _dose(4, day, name: 'Tétanos felino'),
        _dose(5, day, name: 'Tetanos  felino'),
        _dose(6, '2024-01-02', name: 'Tétanos  felino'),
      ],
      unreadableCount: 1,
    );
    expect(_ids(snapshot.history), [6, 5, 4, 3, 1]);
    expect(snapshot.ordinalById, {
      3: (position: 1, total: 2),
      1: (position: 2, total: 2),
    });
    expect(snapshot.unreadableCount, 1);
    expect(
      _ids(
        vaccinationDuplicates(
          snapshot,
          name: ' tétanos  Felino ',
          appliedOn: day,
        ),
      ),
      [3, 1],
    );
    expect(
      _ids(
        vaccinationDuplicates(
          snapshot,
          name: 'TÉTANOS  FELINO',
          appliedOn: day,
          excludingId: 3,
        ),
      ),
      [1],
    );
  });

  test('orders pending forecasts by due date and then history, including past dates', () {
    final entries = [
      _dose(3, '2024-01-02', due: '2024-02-01'),
      _dose(5, '2024-01-02', due: '2024-02-01'),
      _dose(4, '2024-01-01', due: '2024-01-15'),
      _dose(6, '2024-01-01', due: '2024-02-01'),
      _dose(2, '2024-01-03'),
    ];
    final omitted = deriveVaccinationSnapshot(petId: 1, entries: entries);
    expect(_ids(omitted.upcoming), [4, 5, 3, 6]);
    expect(omitted.completions, isEmpty);
    const chosen = VaccinationCompletion(petId: 1, sourceId: 5, actualId: 2);
    final linked = deriveVaccinationSnapshot(
      petId: 1,
      entries: entries,
      completions: [chosen],
    );
    expect(_ids(linked.upcoming), [4, 3, 6]);
    expect(_ids(linked.history), _ids(omitted.history));
  });

  test(
    'offers available same-name forecasts regardless of when they were due',
    () {
      const applied = '2024-02-01';
      final entries = [
        _dose(1, '2024-01-01', due: '2024-01-10'), // Late.
        _dose(2, '2024-01-02', due: applied), // On time.
        _dose(3, '2024-01-03', due: '2024-04-10'), // Early.
        _dose(4, '2024-01-04', due: '2024-01-10'),
        _dose(5, '2024-01-05'),
        _dose(6, applied, due: '2024-03-01'),
        _dose(7, '2024-02-02', due: '2024-03-01'),
        _dose(8, '2024-01-03', name: 'Tríple', due: '2024-02-10'),
        _dose(9, '2024-01-03', pet: 2, due: '2024-02-10'),
      ];
      final snapshot = deriveVaccinationSnapshot(
        petId: 1,
        entries: entries,
        completions: [
          const VaccinationCompletion(petId: 1, sourceId: 4, actualId: 5),
        ],
      );
      final candidates = vaccinationCompletionCandidates(
        snapshot,
        name: ' TRIPLE ',
        appliedOn: applied,
      );
      expect(_ids(candidates), [3, 2, 1]);
      final actual = _dose(10, applied);
      expect(
        candidates.every((source) => canCompleteVaccination(source, actual)),
        isTrue,
      );
      expect(canCompleteVaccination(entries[8], actual), isFalse);
      expect(canCompleteVaccination(entries[5], actual), isFalse);
      expect(canCompleteVaccination(entries[7], actual), isFalse);
      expect(canCompleteVaccination(entries[4], actual), isFalse);
    },
  );

  group('a chain A → B → C', () {
    final a = _dose(1, '2024-01-01', due: '2024-02-01');
    final b = _dose(2, '2024-02-01', due: '2024-03-15');
    final c = _dose(3, '2024-03-01', due: '2024-04-01');
    const incoming = VaccinationCompletion(petId: 1, sourceId: 1, actualId: 2);
    const outgoing = VaccinationCompletion(petId: 1, sourceId: 2, actualId: 3);
    final snapshot = deriveVaccinationSnapshot(
      petId: 1,
      entries: [a, b, c],
      completions: [incoming, outgoing],
    );

    test(
      'preserves each compatible link and evaluates both date directions',
      () {
        List<VaccinationCompletion> removals(Vaccination revised) =>
            vaccinationLinksToRemove(snapshot, b.id, replacement: revised);
        expect(_ids(snapshot.upcoming), [3]);
        expect(
          removals(
            _dose(
              2,
              '2024-02-01',
              name: ' triple ',
              due: b.nextDueOn,
              notes: 'Nota',
            ),
          ),
          isEmpty,
        );
        expect(removals(_dose(2, '2024-02-10', due: b.nextDueOn)), isEmpty);
        expect(removals(_dose(2, '2024-01-01', due: b.nextDueOn)), [incoming]);
        expect(removals(_dose(2, '2024-03-01', due: b.nextDueOn)), [outgoing]);
        expect(removals(_dose(2, '2024-02-01', due: '2024-03-16')), [outgoing]);
        expect(removals(_dose(2, '2024-02-01')), [outgoing]);
        expect(
          removals(_dose(2, '2024-02-01', name: 'Rabia', due: b.nextDueOn)),
          [incoming, outgoing],
        );
        final changed = deriveVaccinationSnapshot(
          petId: 1,
          entries: [
            a,
            _dose(2, '2024-02-10', due: b.nextDueOn),
            c,
          ],
          completions: [incoming, outgoing],
        );
        expect(_ids(changed.history), _ids(snapshot.history));
        expect(
          changed.history
              .singleWhere((entry) => entry.id == incoming.actualId)
              .appliedOn,
          '2024-02-10',
        );
      },
    );

    test(
      'deleting the middle entry reopens A and preserves C without a new link',
      () {
        final removed = vaccinationLinksToRemove(snapshot, b.id);
        expect(removed, [incoming, outgoing]);
        final afterDelete = deriveVaccinationSnapshot(
          petId: 1,
          entries: snapshot.history.where((entry) => entry.id != b.id),
          completions: snapshot.completions.where(
            (link) => !removed.contains(link),
          ),
        );
        expect(_ids(afterDelete.history), [3, 1]);
        expect(_ids(afterDelete.upcoming), [1, 3]);
        expect(afterDelete.completions, isEmpty);
      },
    );
  });
}
