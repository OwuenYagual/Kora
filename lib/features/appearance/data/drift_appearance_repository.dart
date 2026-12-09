import 'package:drift/drift.dart' show Value;

import '../../../core/storage/app_database.dart';
import '../domain/appearance_choice.dart';
import '../domain/appearance_repository.dart';

class DriftAppearanceRepository implements AppearanceRepository {
  const DriftAppearanceRepository(
    this._openDatabase, {
    DateTime Function() now = DateTime.now,
  }) : _now = now;

  final Future<AppDatabase> Function() _openDatabase;
  final DateTime Function() _now;

  @override
  Future<AppearancePreferenceRead> read() async {
    final database = await _openDatabase();
    final row = await database
        .customSelect(
          'SELECT mode FROM appearance_preference WHERE id = 1',
          readsFrom: {database.appearancePreference},
        )
        .getSingleOrNull();
    if (row == null) return const MissingAppearancePreference();

    return switch (row.data['mode']) {
      'system' => const SavedAppearancePreference(AppearanceChoice.system),
      'light' => const SavedAppearancePreference(AppearanceChoice.light),
      'dark' => const SavedAppearancePreference(AppearanceChoice.dark),
      _ => const UnreadableAppearancePreference(),
    };
  }

  @override
  Future<void> save(AppearanceChoice choice) async {
    final database = await _openDatabase();
    await database
        .into(database.appearancePreference)
        .insertOnConflictUpdate(
          AppearancePreferenceCompanion.insert(
            id: const Value(1),
            mode: choice.name,
            updatedAtUtcMs: _now().millisecondsSinceEpoch,
          ),
        );
  }
}
