import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/features/appearance/data/drift_appearance_repository.dart';
import 'package:kora/features/appearance/domain/appearance_choice.dart';
import 'package:kora/features/appearance/domain/appearance_repository.dart';
import 'package:kora/features/startup/data/drift_storage_access.dart';
import 'package:kora/features/startup/domain/startup_state.dart';
import 'package:kora/features/startup/domain/storage_access.dart';
import 'package:kora/features/startup/presentation/startup_controller.dart';

void main() {
  for (final (description, setupSql, expected) in [
    (
      'a committed probe',
      null,
      const StartupReady(appearance: AppearanceChoice.system),
    ),
    (
      'a missing probe',
      'DELETE FROM storage_probe',
      StartupBlocked.readUnavailable,
    ),
    (
      'a read-only database',
      'PRAGMA query_only = ON',
      StartupBlocked.writeUnavailable,
    ),
  ]) {
    test('Checking resolves to the result for $description', () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      if (setupSql != null) await database.customStatement(setupSql);

      final opening = Completer<AppDatabase>();
      final container = ProviderContainer(
        overrides: [
          storageAccessProvider.overrideWithValue(
            DriftStorageAccess(
              () => opening.future,
              releaseDatabase: () async {},
            ),
          ),
          appearanceRepositoryProvider.overrideWithValue(
            DriftAppearanceRepository(() async => database),
          ),
        ],
      );
      addTearDown(container.dispose);
      final states = <StartupState>[];
      final result = Completer<StartupState>();
      container.listen(startupControllerProvider, (_, next) {
        states.add(next);
        if (next != StartupBlocked.checking) result.complete(next);
      }, fireImmediately: true);

      expect(states, [StartupBlocked.checking]);
      opening.complete(database);
      expect(await result.future, expected);
      expect(states, [StartupBlocked.checking, expected]);
      if (expected == const StartupReady(appearance: AppearanceChoice.system)) {
        final probe = await database.select(database.storageProbe).getSingle();
        expect(probe.probeBit, 1);
      }
    });
  }

  test('Checking is retained until the write is confirmed', () async {
    final access = _PendingWrite();
    final container = _containerFor(access);
    final result = Completer<StartupState>();
    container.listen(startupControllerProvider, (_, next) {
      if (next != StartupBlocked.checking) result.complete(next);
    });

    await access.waitingForCommit.future;
    expect(container.read(startupControllerProvider), StartupBlocked.checking);
    expect(result.isCompleted, isFalse);
    access.commit.complete(StorageAccessResult.confirmed);
    expect(
      await result.future,
      const StartupReady(appearance: AppearanceChoice.system),
    );
  });

  testWidgets('the access check expires at exactly ten seconds', (
    tester,
  ) async {
    final access = _PendingWrite();
    final container = ProviderContainer(
      overrides: [storageAccessProvider.overrideWithValue(access)],
    );
    addTearDown(container.dispose);

    expect(container.read(startupControllerProvider), StartupBlocked.checking);
    await tester.pump(const Duration(milliseconds: 9999));
    expect(container.read(startupControllerProvider), StartupBlocked.checking);
    await tester.pump(const Duration(milliseconds: 1));
    expect(container.read(startupControllerProvider), StartupBlocked.timedOut);

    access.commit.complete(StorageAccessResult.confirmed);
    await tester.pump();
    expect(container.read(startupControllerProvider), StartupBlocked.timedOut);
  });

  for (final (failure, expected) in [
    (StorageAccessResult.readUnavailable, StartupBlocked.readUnavailable),
    (StorageAccessResult.writeUnavailable, StartupBlocked.writeUnavailable),
  ]) {
    testWidgets('an early ${failure.name} keeps its specific cause', (
      tester,
    ) async {
      final access = _PendingWrite();
      final container = ProviderContainer(
        overrides: [storageAccessProvider.overrideWithValue(access)],
      );
      addTearDown(container.dispose);

      expect(
        container.read(startupControllerProvider),
        StartupBlocked.checking,
      );
      await tester.pump(const Duration(milliseconds: 9999));
      access.commit.complete(failure);
      await tester.pump();
      expect(container.read(startupControllerProvider), expected);

      await tester.pump(const Duration(milliseconds: 1));
      expect(container.read(startupControllerProvider), expected);
    });
  }

  testWidgets('disposing a pending controller cancels the deadline', (
    tester,
  ) async {
    final access = _PendingWrite();
    final container = ProviderContainer(
      overrides: [storageAccessProvider.overrideWithValue(access)],
    );
    expect(container.read(startupControllerProvider), StartupBlocked.checking);
    container.dispose();
  });

  testWidgets(
    'two retry presses share one opening and ignore the expired result',
    (tester) async {
      final access = _ControlledAccess();
      final container = _containerFor(
        access,
        appearance: _ControlledAppearance(
          () async => const SavedAppearancePreference(AppearanceChoice.dark),
        ),
      );
      final controller = container.read(startupControllerProvider.notifier);

      await tester.pump(const Duration(seconds: 10));
      expect(
        container.read(startupControllerProvider),
        StartupBlocked.timedOut,
      );
      controller.retry();
      controller.retry();
      expect(
        container.read(startupControllerProvider),
        StartupBlocked.checking,
      );
      expect(access.checks, hasLength(1));

      access.checks.first.complete(StorageAccessResult.confirmed);
      await tester.pump();
      expect(
        container.read(startupControllerProvider),
        StartupBlocked.checking,
      );
      expect(access.checks, hasLength(1));
      expect(access.releases, hasLength(1));
      access.releases.single.complete();
      await tester.pump();
      expect(access.checks, hasLength(2));
      expect(
        container.read(startupControllerProvider),
        StartupBlocked.checking,
      );

      access.checks.last.complete(StorageAccessResult.confirmed);
      await tester.pump();
      expect(
        container.read(startupControllerProvider),
        isA<StartupReady>().having(
          (state) => state.appearance,
          'appearance after retry',
          AppearanceChoice.dark,
        ),
      );
      expect(access.releases, hasLength(1));
    },
  );

  testWidgets('release time counts toward the new deadline', (tester) async {
    final access = _ControlledAccess();
    final container = ProviderContainer(
      overrides: [storageAccessProvider.overrideWithValue(access)],
    );
    addTearDown(container.dispose);
    final controller = container.read(startupControllerProvider.notifier);

    access.checks.single.complete(StorageAccessResult.writeUnavailable);
    await tester.pump();
    expect(
      container.read(startupControllerProvider),
      StartupBlocked.writeUnavailable,
    );
    controller.retry();
    await tester.pump(const Duration(milliseconds: 9999));
    expect(container.read(startupControllerProvider), StartupBlocked.checking);
    expect(access.checks, hasLength(1));
    expect(access.releases, hasLength(1));
    await tester.pump(const Duration(milliseconds: 1));
    expect(container.read(startupControllerProvider), StartupBlocked.timedOut);

    access.releases.single.complete();
    await tester.pump();
    expect(access.checks, hasLength(1));

    controller.retry();
    await tester.pump();
    // A completed release can be reused before a fresh check.
    expect(access.releases, hasLength(1));
    expect(access.checks, hasLength(2));
    access.checks.last.complete(StorageAccessResult.readUnavailable);
    await tester.pump();
    expect(
      container.read(startupControllerProvider),
      StartupBlocked.readUnavailable,
    );
    access.releases.last.complete();
    await tester.pump();
  });

  testWidgets('a failed release is retried before opening storage again', (
    tester,
  ) async {
    final access = _ControlledAccess();
    final container = _containerFor(access);
    final controller = container.read(startupControllerProvider.notifier);

    access.checks.single.complete(StorageAccessResult.writeUnavailable);
    await tester.pump();
    access.releases.single.completeError(StateError('close failed'));
    await tester.pump();
    expect(
      container.read(startupControllerProvider),
      StartupBlocked.writeUnavailable,
    );

    controller.retry();
    await tester.pump();
    expect(access.releases, hasLength(2));
    expect(access.checks, hasLength(1));
    access.releases.last.complete();
    await tester.pump();
    expect(access.checks, hasLength(2));
    access.checks.last.complete(StorageAccessResult.confirmed);
    await tester.pump();
    expect(
      container.read(startupControllerProvider),
      const StartupReady(appearance: AppearanceChoice.system),
    );
  });

  for (final (mode, choice, warning) in [
    ('dark', AppearanceChoice.dark, false),
    ('system', AppearanceChoice.system, false),
    ('light', AppearanceChoice.light, false),
    (null, AppearanceChoice.system, false),
    ('unrecognized', AppearanceChoice.system, true),
  ]) {
    test(
      'resolves the initial appearance from ${mode ?? 'a missing preference'}',
      () async {
        final database = AppDatabase(NativeDatabase.memory());
        addTearDown(database.close);
        final preferences = database.appearancePreference;
        if (mode != null) {
          await database
              .into(preferences)
              .insert(
                AppearancePreferenceCompanion.insert(
                  mode: mode,
                  updatedAtUtcMs: 123,
                ),
              );
        }
        final original = await database.select(preferences).get();
        final container = _containerFor(
          DriftStorageAccess(
            () async => database,
            releaseDatabase: () async {},
          ),
          appearance: DriftAppearanceRepository(() async => database),
        );

        final outcome = await _startupOutcome(container);
        expect(
          outcome,
          isA<StartupReady>()
              .having((state) => state.appearance, 'appearance', choice)
              .having((state) => state.appearanceWarning, 'warning', warning),
        );
        expect(await database.select(preferences).get(), original);
      },
    );
  }

  testWidgets('a pending preference falls back at the original deadline', (
    tester,
  ) async {
    final access = _ControlledAccess();
    final reading = Completer<AppearancePreferenceRead>();
    final appearance = _ControlledAppearance(() => reading.future);
    final container = _containerFor(access, appearance: appearance);

    expect(
      container.read(startupControllerProvider).appearance,
      AppearanceChoice.system,
    );
    await tester.pump(const Duration(seconds: 7));
    expect(appearance.reads, 0);
    access.checks.single.complete(StorageAccessResult.confirmed);
    await tester.pump();
    expect(appearance.reads, 1);
    expect(container.read(startupControllerProvider), StartupBlocked.checking);

    await tester.pump(const Duration(milliseconds: 2999));
    expect(container.read(startupControllerProvider), StartupBlocked.checking);
    await tester.pump(const Duration(milliseconds: 1));
    final fallback = container.read(startupControllerProvider);
    expect(
      fallback,
      const StartupReady(
        appearance: AppearanceChoice.system,
        appearanceWarning: true,
      ),
    );

    reading.complete(const SavedAppearancePreference(AppearanceChoice.dark));
    await tester.pump();
    expect(container.read(startupControllerProvider), same(fallback));
    expect(access.releases, isEmpty);
  });

  for (final (generalFailure, expected) in [
    (
      null,
      const StartupReady(
        appearance: AppearanceChoice.system,
        appearanceWarning: true,
      ),
    ),
    ('DELETE FROM storage_probe', StartupBlocked.readUnavailable),
    ('PRAGMA query_only = ON', StartupBlocked.writeUnavailable),
  ]) {
    test(
      'distinguishes an unreadable preference from ${generalFailure ?? 'working storage'}',
      () async {
        final database = AppDatabase(NativeDatabase.memory());
        addTearDown(database.close);
        final repository = DriftAppearanceRepository(() async => database);
        final container = _containerFor(
          DriftStorageAccess(
            () async => database,
            releaseDatabase: () async {},
          ),
          appearance: _ControlledAppearance(() async {
            await database.customStatement('DROP TABLE appearance_preference');
            if (generalFailure != null)
              await database.customStatement(generalFailure);
            return repository.read();
          }),
        );
        expect(await _startupOutcome(container), expected);
      },
    );
  }
}

ProviderContainer _containerFor(
  StorageAccess access, {
  AppearanceRepository? appearance,
}) {
  final container = ProviderContainer(
    overrides: [
      storageAccessProvider.overrideWithValue(access),
      appearanceRepositoryProvider.overrideWithValue(
        appearance ??
            _ControlledAppearance(
              () async => const MissingAppearancePreference(),
            ),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<StartupState> _startupOutcome(ProviderContainer container) {
  final result = Completer<StartupState>();
  container.listen(startupControllerProvider, (_, next) {
    if (next != StartupBlocked.checking) result.complete(next);
  });
  return result.future;
}

class _ControlledAppearance implements AppearanceRepository {
  _ControlledAppearance(this._read);

  final Future<AppearancePreferenceRead> Function() _read;
  int reads = 0;

  @override
  Future<AppearancePreferenceRead> read() {
    reads++;
    return _read();
  }

  @override
  Future<void> save(AppearanceChoice choice) async {
    fail('Startup must not write the appearance preference');
  }
}

class _PendingWrite implements StorageAccess {
  final waitingForCommit = Completer<void>();
  final commit = Completer<StorageAccessResult>();

  @override
  Future<StorageAccessResult> check() {
    waitingForCommit.complete();
    return commit.future;
  }

  @override
  Future<void> release() async {}
}

class _ControlledAccess implements StorageAccess {
  final checks = <Completer<StorageAccessResult>>[];
  final releases = <Completer<void>>[];

  @override
  Future<StorageAccessResult> check() {
    final check = Completer<StorageAccessResult>();
    checks.add(check);
    return check.future;
  }

  @override
  Future<void> release() {
    final release = Completer<void>();
    releases.add(release);
    return release.future;
  }
}
