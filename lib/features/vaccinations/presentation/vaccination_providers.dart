import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../home/presentation/home_controller.dart';
import '../../pets/domain/pet_repository.dart' show PetListEntry;
import '../domain/vaccination.dart';

final vaccinationHistoryProvider = StreamProvider.autoDispose
    .family<VaccinationSnapshot, int>(
      (ref, petId) =>
          ref.watch(vaccinationRepositoryProvider).watchHistory(petId),
      retry: (_, _) => null,
    );

final vaccinationDetailProvider = Provider.autoDispose
    .family<AsyncValue<VaccinationDetail?>, ({int petId, int id})>(
      (ref, key) => _project(ref.watch(vaccinationHistoryProvider(key.petId)), (
        snapshot,
      ) {
        final application = snapshot.history
            .where((entry) => entry.id == key.id)
            .firstOrNull;
        if (application == null) return null;

        final completion = snapshot.completions
            .where((link) => link.sourceId == key.id)
            .firstOrNull;
        return VaccinationDetail(
          application: application,
          ordinal: snapshot.ordinalById[key.id],
          completedBy: snapshot.history
              .where((entry) => entry.id == completion?.actualId)
              .firstOrNull,
          unreadableCount: snapshot.unreadableCount,
        );
      }),
    );

final upcomingDosesProvider = Provider.autoDispose
    .family<AsyncValue<UpcomingDoses>, int>(
      (ref, petId) => _project(
        ref.watch(vaccinationHistoryProvider(petId)),
        (snapshot) => UpcomingDoses(
          entries: snapshot.upcoming,
          ordinalById: snapshot.ordinalById,
          unreadableCount: snapshot.unreadableCount,
          hasReadableHistory: snapshot.history.isNotEmpty,
        ),
      ),
    );

final vaccinationIdentityProvider = Provider.autoDispose
    .family<AsyncValue<PetListEntry?>, int>(
      (ref, int petId) => _project(
        ref.watch(homeControllerProvider),
        (snapshot) => snapshot.entries
            .where((entry) => entry.summary.id == petId)
            .firstOrNull,
      ),
    );

AsyncValue<R> _project<T, R>(AsyncValue<T> state, R Function(T) project) =>
    state.when(
      skipLoadingOnRefresh: false,
      data: (value) => AsyncData(project(value)),
      error: (error, stack) => AsyncError(error, stack),
      loading: AsyncLoading.new,
    );

class VaccinationDetail {
  const VaccinationDetail({
    required this.application,
    required this.ordinal,
    required this.completedBy,
    required this.unreadableCount,
  });

  final Vaccination application;
  final VaccinationOrdinal? ordinal;
  final Vaccination? completedBy;
  final int unreadableCount;
}

class UpcomingDoses {
  const UpcomingDoses({
    required this.entries,
    required this.ordinalById,
    required this.unreadableCount,
    required this.hasReadableHistory,
  });

  final List<Vaccination> entries;
  final Map<int, VaccinationOrdinal> ordinalById;
  final int unreadableCount;
  final bool hasReadableHistory;
}
