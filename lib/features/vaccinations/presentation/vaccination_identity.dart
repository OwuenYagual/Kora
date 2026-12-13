import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../pets/domain/pet_profile.dart';
import '../../pets/domain/pet_repository.dart';

class VaccinationIdentity extends StatelessWidget {
  const VaccinationIdentity({super.key, required this.entry});

  final PetListEntry entry;

  @override
  Widget build(BuildContext context) {
    final messages = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final pet = entry.summary;
    final species = switch (pet.species) {
      PetSpecies.dog => messages.petSpeciesDog,
      PetSpecies.cat => messages.petSpeciesCat,
      PetSpecies.other => pet.otherSpecies!,
    };
    final ordinal = entry.ordinal;
    final description = ordinal == null
        ? species
        : messages.petSpeciesOrdinal(species, ordinal, entry.groupSize);

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: messages.petRowLabel(pet.name, description),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(pet.name, style: textTheme.titleLarge),
          Text(description, style: textTheme.bodyLarge),
        ],
      ),
    );
  }
}
