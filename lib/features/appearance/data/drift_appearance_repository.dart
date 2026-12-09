import '../../../core/storage/app_database.dart';
import '../domain/appearance_choice.dart';
import '../domain/appearance_repository.dart';

class DriftAppearanceRepository implements AppearanceRepository {
  const DriftAppearanceRepository(this._openDatabase);

  final Future<AppDatabase> Function() _openDatabase;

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
}
