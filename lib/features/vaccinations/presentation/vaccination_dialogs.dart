import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/theme/design_tokens.dart';
import '../../pets/domain/pet_profile.dart';
import '../../pets/domain/pet_repository.dart';
import '../domain/vaccination.dart';
import '../domain/vaccination_repository.dart';

Future<bool?> showVaccinationDiscard(BuildContext context) {
  final messages = AppLocalizations.of(context);
  return showDialog<bool>(
    context: context,
    builder: (context) => _DecisionDialog(
      title: messages.vaccinationDiscard,
      children: [
        _secondary(context, messages.petKeepEditing, false),
        _primary(messages.petDiscard, () => Navigator.pop(context, true)),
      ],
    ),
  );
}

Future<bool?> showVaccinationDuplicate(
  BuildContext context,
  VaccinationDuplicateQuestion question,
) {
  final messages = AppLocalizations.of(context);
  return showDialog<bool>(
    context: context,
    builder: (context) => _DecisionDialog(
      title: messages.vaccinationDuplicate,
      children: [
        for (final entry in question.entries)
          Text(_entryLabel(context, entry, question.ordinalById[entry.id])),
        if (question.unreadableCount > 0) Text(messages.vaccinationLimited),
        _secondary(context, messages.vaccinationReview, false),
        _primary(
          messages.vaccinationSaveAnyway,
          () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
}

/// A dismissed dialog returns null. A confirmed skip has a null source id.
Future<({int? sourceId})?> showVaccinationForecast(
  BuildContext context,
  VaccinationForecastQuestion question,
) {
  final messages = AppLocalizations.of(context);
  int? selectedId;
  return showDialog<({int? sourceId})>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => _DecisionDialog(
        title: messages.vaccinationMatch,
        children: [
          RadioGroup<int>(
            groupValue: selectedId,
            onChanged: (value) => setState(() => selectedId = value),
            child: Column(
              children: [
                for (final entry in question.entries)
                  RadioListTile<int>(
                    value: entry.id,
                    contentPadding: EdgeInsets.zero,
                    minTileHeight: DesignTokens.minimumTapTarget,
                    visualDensity: VisualDensity.standard,
                    title: Text(
                      _entryLabel(
                        context,
                        entry,
                        question.ordinalById[entry.id],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (question.unreadableCount > 0) Text(messages.vaccinationLimited),
          _secondary<({int? sourceId})>(
            context,
            messages.vaccinationCancel,
            null,
          ),
          _secondary<({int? sourceId})>(context, messages.vaccinationSkip, (
            sourceId: null,
          )),
          _primary(
            messages.vaccinationLink,
            selectedId == null
                ? null
                : () => Navigator.pop(context, (sourceId: selectedId)),
          ),
        ],
      ),
    ),
  );
}

Future<bool?> showVaccinationUnlink(
  BuildContext context,
  VaccinationUnlinkQuestion question,
) {
  final messages = AppLocalizations.of(context);
  return showDialog<bool>(
    context: context,
    builder: (context) => _DecisionDialog(
      title: messages.vaccinationUnlink,
      children: [
        ..._linkEffects(context, question.effects),
        _secondary(context, messages.vaccinationCancel, false),
        _primary(
          messages.vaccinationConfirmChange,
          () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
}

Future<bool?> showVaccinationDelete(
  BuildContext context,
  PetListEntry identity,
  VaccinationDeleteQuestion question,
) {
  final messages = AppLocalizations.of(context);
  final pet = identity.summary;
  final species = switch (pet.species) {
    PetSpecies.dog => messages.petSpeciesDog,
    PetSpecies.cat => messages.petSpeciesCat,
    PetSpecies.other => pet.otherSpecies!,
  };
  final petOrdinal = identity.ordinal;
  final petLabel = messages.petRowLabel(
    pet.name,
    petOrdinal == null
        ? species
        : messages.petSpeciesOrdinal(species, petOrdinal, identity.groupSize),
  );
  final entry = question.original;

  return showDialog<bool>(
    context: context,
    builder: (context) => _DecisionDialog(
      title: messages.vaccinationDeleteTitle(
        _vaccinationName(messages, entry, question.ordinal),
        formatVaccinationDate(context, entry.appliedOn),
        petLabel,
      ),
      children: [
        ..._linkEffects(context, question.effects),
        if (question.unreadableCount > 0)
          Text(messages.vaccinationPartial(question.unreadableCount)),
        _secondary(context, messages.vaccinationCancel, false),
        _primary(
          messages.vaccinationDelete,
          () => Navigator.pop(context, true),
          destructiveColors: Theme.of(context).colorScheme,
        ),
      ],
    ),
  );
}

Iterable<Widget> _linkEffects(
  BuildContext context,
  Iterable<VaccinationLinkEffect> effects,
) sync* {
  final messages = AppLocalizations.of(context);
  for (final effect in effects) {
    yield Text(_entryLabel(context, effect.source, null));
    if (effect.restoredDueOn case final date?) {
      yield Text(
        messages.vaccinationRestoreDue(formatVaccinationDate(context, date)),
      );
    }
    if (effect.remainingActualOn case final date?) {
      yield Text(
        messages.vaccinationKeepActual(formatVaccinationDate(context, date)),
      );
    }
  }
}

String _entryLabel(
  BuildContext context,
  Vaccination entry,
  VaccinationOrdinal? ordinal,
) {
  final messages = AppLocalizations.of(context);
  final name = _vaccinationName(messages, entry, ordinal);
  final applied = formatVaccinationDate(context, entry.appliedOn);
  final due = entry.nextDueOn;
  return due == null
      ? '$name. ${messages.vaccinationApplied(applied)}'
      : messages.vaccinationCandidate(
          name,
          applied,
          formatVaccinationDate(context, due),
        );
}

String _vaccinationName(
  AppLocalizations messages,
  Vaccination entry,
  VaccinationOrdinal? ordinal,
) => ordinal == null
    ? entry.name
    : messages.vaccinationOrdinal(entry.name, ordinal.position, ordinal.total);

String formatVaccinationDate(BuildContext context, String date) =>
    MaterialLocalizations.of(context)
        .formatCompactDate(DateTime.parse('${date}T00:00:00Z'));

Widget _secondary<T>(BuildContext context, String label, T? result) =>
    TextButton(
      onPressed: () => Navigator.pop<T>(context, result),
      style: TextButton.styleFrom(
        minimumSize: const Size.square(DesignTokens.minimumTapTarget),
      ),
      child: Text(label, textAlign: TextAlign.center),
    );

Widget _primary(
  String label,
  VoidCallback? onPressed, {
  ColorScheme? destructiveColors,
}) => FilledButton(
  onPressed: onPressed,
  style: FilledButton.styleFrom(
    minimumSize: const Size.square(DesignTokens.minimumTapTarget),
    backgroundColor: destructiveColors?.error,
    foregroundColor: destructiveColors?.onError,
  ),
  child: Text(label, textAlign: TextAlign.center),
);

class _DecisionDialog extends StatelessWidget {
  const _DecisionDialog({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AlertDialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    scrollable: true,
    title: Text(title),
    content: SizedBox(
      width: 360,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final child in children)
            Padding(
              padding: const EdgeInsets.only(top: DesignTokens.space8),
              child: child,
            ),
        ],
      ),
    ),
  );
}
