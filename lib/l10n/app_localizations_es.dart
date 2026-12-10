// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get startupLoading => 'Abriendo los datos del dispositivo';

  @override
  String get startupReadFailed =>
      'No se pudo acceder a los datos de este dispositivo';

  @override
  String get startupWriteFailed =>
      'No se pueden guardar cambios en este dispositivo';

  @override
  String get startupTimedOut =>
      'No se pudo confirmar el acceso a los datos a tiempo';

  @override
  String get retry => 'Reintentar';

  @override
  String get retrySaveAppearance => 'Reintentar guardar la apariencia';

  @override
  String get home => 'Inicio';

  @override
  String get settings => 'Ajustes';

  @override
  String get openSettings => 'Abrir Ajustes';

  @override
  String get homeLoading => 'Consultando las mascotas';

  @override
  String get homeEmpty => 'Aún no tienes mascotas registradas';

  @override
  String get homeQueryFailed => 'No se pudo consultar la lista de mascotas';

  @override
  String homeUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No se pudieron abrir $count fichas',
      one: 'No se pudo abrir 1 ficha',
    );
    return '$_temp0';
  }

  @override
  String get petSpeciesDog => 'Perro';

  @override
  String get petSpeciesCat => 'Gato';

  @override
  String petSpeciesOrdinal(String species, int position, int total) {
    return '$species, $position de $total';
  }

  @override
  String petRowLabel(String name, String description) {
    return '$name, $description';
  }

  @override
  String get appearance => 'Apariencia';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get themeSaving => 'Guardando la apariencia';

  @override
  String get themeReadFailed =>
      'No se pudo recuperar tu elección. Kora está usando la apariencia del dispositivo';

  @override
  String get themeSaveFailed => 'No se guardó el cambio de apariencia';
}
