import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/features/startup/data/drift_storage_access.dart';
import 'package:kora/features/startup/domain/startup_state.dart';
import 'package:kora/features/startup/domain/storage_access.dart';
import 'package:kora/features/startup/presentation/startup_controller.dart';

void main() {
  for (final (description, setupSql, expected) in [
    ('a committed probe', null, StartupState.accessConfirmed),
    (
      'a missing probe',
      'DELETE FROM storage_probe',
      StartupState.readUnavailable,
    ),
    (
      'a read-only database',
      'PRAGMA query_only = ON',
      StartupState.writeUnavailable,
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
        ],
      );
      addTearDown(container.dispose);
      final states = <StartupState>[];
      final result = Completer<StartupState>();
      container.listen(startupControllerProvider, (_, next) {
        states.add(next);
        if (next != StartupState.checking) result.complete(next);
      }, fireImmediately: true);

      expect(states, [StartupState.checking]);
      opening.complete(database);
      expect(await result.future, expected);
      expect(states, [StartupState.checking, expected]);
      if (expected == StartupState.accessConfirmed) {
        final probe = await database.select(database.storageProbe).getSingle();
        expect(probe.probeBit, 1);
      }
    });
  }

  test('Checking is retained until the write is confirmed', () async {
    final access = _PendingWrite();
    final container = ProviderContainer(
      overrides: [storageAccessProvider.overrideWithValue(access)],
    );
    addTearDown(container.dispose);
    final result = Completer<StartupState>();
    container.listen(startupControllerProvider, (_, next) {
      if (next != StartupState.checking) result.complete(next);
    });

    await access.waitingForCommit.future;
    expect(container.read(startupControllerProvider), StartupState.checking);
    expect(result.isCompleted, isFalse);
    access.commit.complete(StorageAccessResult.confirmed);
    expect(await result.future, StartupState.accessConfirmed);
  });

  testWidgets('the access check expires at exactly ten seconds', (
    tester,
  ) async {
    final access = _PendingWrite();
    final container = ProviderContainer(
      overrides: [storageAccessProvider.overrideWithValue(access)],
    );
    addTearDown(container.dispose);

    expect(container.read(startupControllerProvider), StartupState.checking);
    await tester.pump(const Duration(milliseconds: 9999));
    expect(container.read(startupControllerProvider), StartupState.checking);
    await tester.pump(const Duration(milliseconds: 1));
    expect(container.read(startupControllerProvider), StartupState.timedOut);

    access.commit.complete(StorageAccessResult.confirmed);
    await tester.pump();
    expect(container.read(startupControllerProvider), StartupState.timedOut);
  });

  for (final (failure, expected) in [
    (StorageAccessResult.readUnavailable, StartupState.readUnavailable),
    (StorageAccessResult.writeUnavailable, StartupState.writeUnavailable),
  ]) {
    testWidgets('an early ${failure.name} keeps its specific cause', (
      tester,
    ) async {
      final access = _PendingWrite();
      final container = ProviderContainer(
        overrides: [storageAccessProvider.overrideWithValue(access)],
      );
      addTearDown(container.dispose);

      expect(container.read(startupControllerProvider), StartupState.checking);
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
    expect(container.read(startupControllerProvider), StartupState.checking);
    container.dispose();
  });

  testWidgets(
    'two retry presses share one opening and ignore the expired result',
    (tester) async {
      final access = _ControlledAccess();
      final container = ProviderContainer(
        overrides: [storageAccessProvider.overrideWithValue(access)],
      );
      addTearDown(container.dispose);
      final controller = container.read(startupControllerProvider.notifier);

      await tester.pump(const Duration(seconds: 10));
      expect(container.read(startupControllerProvider), StartupState.timedOut);
      controller.retry();
      controller.retry();
      expect(container.read(startupControllerProvider), StartupState.checking);
      expect(access.checks, hasLength(1));

      access.checks.first.complete(StorageAccessResult.confirmed);
      await tester.pump();
      expect(container.read(startupControllerProvider), StartupState.checking);
      expect(access.checks, hasLength(1));
      expect(access.releases, hasLength(1));
      access.releases.single.complete();
      await tester.pump();
      expect(access.checks, hasLength(2));
      expect(container.read(startupControllerProvider), StartupState.checking);

      access.checks.last.complete(StorageAccessResult.confirmed);
      await tester.pump();
      expect(
        container.read(startupControllerProvider),
        StartupState.accessConfirmed,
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
      StartupState.writeUnavailable,
    );
    controller.retry();
    await tester.pump(const Duration(milliseconds: 9999));
    expect(container.read(startupControllerProvider), StartupState.checking);
    expect(access.checks, hasLength(1));
    expect(access.releases, hasLength(1));
    await tester.pump(const Duration(milliseconds: 1));
    expect(container.read(startupControllerProvider), StartupState.timedOut);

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
      StartupState.readUnavailable,
    );
    access.releases.last.complete();
    await tester.pump();
  });

  testWidgets('a failed release is retried before opening storage again', (
    tester,
  ) async {
    final access = _ControlledAccess();
    final container = ProviderContainer(
      overrides: [storageAccessProvider.overrideWithValue(access)],
    );
    addTearDown(container.dispose);
    final controller = container.read(startupControllerProvider.notifier);

    access.checks.single.complete(StorageAccessResult.writeUnavailable);
    await tester.pump();
    access.releases.single.completeError(StateError('close failed'));
    await tester.pump();
    expect(
      container.read(startupControllerProvider),
      StartupState.writeUnavailable,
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
      StartupState.accessConfirmed,
    );
  });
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
