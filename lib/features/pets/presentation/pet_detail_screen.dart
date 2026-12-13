import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/theme/design_tokens.dart';
import '../../../shared/widgets/section_layout.dart';
import '../../../shared/widgets/status_panel.dart';
import '../../vaccinations/presentation/upcoming_doses_section.dart';
import '../../vaccinations/presentation/vaccination_providers.dart';
import '../domain/pet_profile.dart';
import '../domain/pet_repository.dart';

final petDetailProvider = StreamProvider.autoDispose
    .family<PetDetailResult, int>(
      (ref, id) => ref.watch(petRepositoryProvider).watchById(id),
      retry: (_, _) => null,
    );

class PetDetailScreen extends ConsumerWidget {
  const PetDetailScreen({
    super.key,
    required this.petId,
    required this.onEdit,
    required this.onOpenVaccinations,
    required this.onOpenVaccination,
  });

  final int petId;
  final ValueChanged<PetProfile> onEdit;
  final ValueChanged<int> onOpenVaccinations;
  final ValueChanged<int> onOpenVaccination;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messages = AppLocalizations.of(context);
    final provider = petDetailProvider(petId);

    Widget failure(String message) => SectionLayout(
      title: messages.petDetail,
      child: StatusPanel(
        kind: StatusKind.error,
        message: message,
        action: StatusAction(
          label: messages.retry,
          onPressed: () => ref.invalidate(provider),
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: messages.petBack,
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: ref
          .watch(provider)
          .when(
            skipLoadingOnRefresh: false,
            loading: () => SectionLayout(
              title: messages.petDetail,
              child: StatusPanel(
                kind: StatusKind.waiting,
                message: messages.petDetailLoading,
              ),
            ),
            error: (_, _) => failure(messages.petDetailFailed),
            data: (result) => switch (result) {
              PetDetailMissing() => failure(messages.petDetailMissing),
              PetDetailUnreadable() => failure(messages.petDetailFailed),
              PetDetailFound(:final profile) => _profile(context, ref, profile),
            },
          ),
    );
  }

  Widget _profile(BuildContext context, WidgetRef ref, PetProfile profile) {
    final messages = AppLocalizations.of(context);
    final species = switch (profile.species) {
      PetSpecies.dog => messages.petSpeciesDog,
      PetSpecies.cat => messages.petSpeciesCat,
      PetSpecies.other => profile.otherSpecies!,
    };
    final identity = ref.watch(vaccinationIdentityProvider(petId)).value;
    final ordinal = identity?.ordinal;
    final description = ordinal == null
        ? species
        : messages.petSpeciesOrdinal(species, ordinal, identity!.groupSize);
    final label = messages.petRowLabel(profile.name, description);
    const targetSize = Size.square(DesignTokens.minimumTapTarget);
    return SectionLayout(
      title: profile.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PetDetails(profile: profile, species: description),
          FilledButton(
            onPressed: () => onEdit(profile),
            style: FilledButton.styleFrom(minimumSize: targetSize),
            child: Text(messages.petEdit),
          ),
          const SizedBox(height: DesignTokens.space8),
          OutlinedButton(
            onPressed: () => onOpenVaccinations(petId),
            style: OutlinedButton.styleFrom(minimumSize: targetSize),
            child: Text(
              messages.vaccinationHistory,
              semanticsLabel: messages.vaccinationOpen(label),
            ),
          ),
          const SizedBox(height: DesignTokens.space24),
          UpcomingDosesSection(
            petId: petId,
            onOpenVaccination: onOpenVaccination,
          ),
        ],
      ),
    );
  }
}

class _PetDetails extends StatelessWidget {
  const _PetDetails({required this.profile, required this.species});

  final PetProfile profile;
  final String species;

  @override
  Widget build(BuildContext context) {
    final messages = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final birthDate = profile.birthDate;
    final photo = profile.photo;
    final fields = [
      (messages.petSpecies, species),
      (messages.petBreed, profile.breed ?? messages.petUnknown),
      (
        messages.petSex,
        switch (profile.sex) {
          PetSex.male => messages.petSexMale,
          PetSex.female => messages.petSexFemale,
          null => messages.petUnknown,
        },
      ),
      (
        messages.petBirthDate,
        birthDate == null
            ? messages.petUnknown
            : MaterialLocalizations.of(context)
                  .formatCompactDate(DateTime.parse(birthDate)),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (photo != null) ...[
          _PetPhotoPreview(photo: photo),
          const SizedBox(height: 20),
        ],
        for (final (label, value) in fields)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(value, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
      ],
    );
  }
}

class _PetPhotoPreview extends StatelessWidget {
  const _PetPhotoPreview({required this.photo});

  final PetPhoto photo;

  @override
  Widget build(BuildContext context) {
    final messages = AppLocalizations.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: DesignTokens.minimumTapTarget,
          maxHeight: 240,
        ),
        child: Image.memory(
          photo.photoJpeg,
          fit: BoxFit.contain,
          semanticLabel: messages.petPhoto,
          errorBuilder: (_, _, _) => Text(messages.petPhotoUnreadable),
        ),
      ),
    );
  }
}
