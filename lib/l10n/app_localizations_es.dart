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
  String get petBack => 'Volver';

  @override
  String get petDetail => 'Ficha de mascota';

  @override
  String get petDetailLoading => 'Consultando la ficha';

  @override
  String get petDetailFailed => 'No se pudo abrir la ficha';

  @override
  String get petDetailMissing => 'No se encontró la ficha';

  @override
  String get petRegister => 'Registrar mascota';

  @override
  String get petEdit => 'Editar mascota';

  @override
  String get petName => 'Nombre';

  @override
  String get petSpecies => 'Especie';

  @override
  String get petChooseSpecies => 'Elige la especie';

  @override
  String get petSpeciesOther => 'Otra';

  @override
  String get petOtherSpecies => 'Escribe la especie';

  @override
  String get petBreed => 'Raza';

  @override
  String get petSex => 'Sexo';

  @override
  String get petSexMale => 'Macho';

  @override
  String get petSexFemale => 'Hembra';

  @override
  String get petUnknown => 'Sin especificar';

  @override
  String get petBirthDate => 'Fecha de nacimiento';

  @override
  String get petBirthDateInput => 'Fecha de nacimiento (AAAA-MM-DD)';

  @override
  String petRequiredField(String label) {
    return '$label (campo obligatorio)';
  }

  @override
  String get petRequiredError => 'Completa este campo';

  @override
  String get petLengthError => 'Usa hasta 80 caracteres';

  @override
  String get petInvalidDate => 'Introduce una fecha válida';

  @override
  String get petFutureDate => 'La fecha no puede ser posterior a hoy';

  @override
  String get petPhoto => 'Foto de la mascota';

  @override
  String get petAddPhoto => 'Añadir foto';

  @override
  String get petCapturePhoto => 'Tomar foto';

  @override
  String get petPickPhoto => 'Elegir del dispositivo';

  @override
  String get petReplacePhoto => 'Cambiar foto';

  @override
  String get petRemovePhoto => 'Quitar foto';

  @override
  String get petPhotoDenied =>
      'No se concedió permiso para abrir la cámara o la foto';

  @override
  String get petPhotoUnavailable =>
      'La cámara o el selector de fotos no está disponible';

  @override
  String get petPhotoUnreadable => 'No se pudo abrir la foto';

  @override
  String get petSave => 'Guardar';

  @override
  String get petSaving => 'Guardando…';

  @override
  String get petSaveFailed => 'No se guardó la ficha';

  @override
  String get petDiscardTitle => '¿Descartar cambios?';

  @override
  String get petDiscardMessage =>
      'Se perderán los cambios de esta ficha, incluida la foto.';

  @override
  String get petKeepEditing => 'Seguir editando';

  @override
  String get petDiscard => 'Descartar cambios';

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

  @override
  String get vaccinationHistory => 'Vacunas';

  @override
  String vaccinationOpen(String pet) {
    return 'Vacunas de $pet';
  }

  @override
  String get vaccinationRegister => 'Registrar vacuna';

  @override
  String get vaccinationDetail => 'Detalle de vacuna';

  @override
  String get vaccinationEdit => 'Editar';

  @override
  String get vaccinationLoading => 'Cargando…';

  @override
  String get vaccinationEmpty =>
      'Aún no hay vacunas registradas para esta mascota';

  @override
  String get vaccinationUpcoming => 'Próximas dosis';

  @override
  String get vaccinationNoUpcoming => 'No hay próximas dosis sin completar';

  @override
  String get vaccinationName => 'Nombre de la vacuna';

  @override
  String get vaccinationAppliedInput => 'Fecha de aplicación (AAAA-MM-DD)';

  @override
  String get vaccinationDueInput => 'Próxima dosis (AAAA-MM-DD)';

  @override
  String get vaccinationNotes => 'Observaciones';

  @override
  String vaccinationApplied(String date) {
    return 'Aplicada el $date';
  }

  @override
  String vaccinationDue(String date) {
    return 'Próxima dosis prevista para $date';
  }

  @override
  String get vaccinationCompleted => 'Completada';

  @override
  String vaccinationActual(String date) {
    return 'Fecha real de aplicación $date';
  }

  @override
  String vaccinationOrdinal(String name, int position, int total) {
    return '$name, $position de $total';
  }

  @override
  String get vaccinationBeforeBirth =>
      'La aplicación no puede ser anterior al nacimiento';

  @override
  String get vaccinationDueInvalid =>
      'La próxima dosis debe ser posterior a la aplicación';

  @override
  String get vaccinationNotesLength => 'Usa hasta 500 caracteres';

  @override
  String get vaccinationDuplicate => 'Ya hay una vacuna con ese nombre y fecha';

  @override
  String get vaccinationReview => 'Revisar';

  @override
  String get vaccinationSaveAnyway => 'Guardar de todas formas';

  @override
  String get vaccinationMatch => '¿Corresponde a una dosis prevista?';

  @override
  String vaccinationCandidate(String name, String applied, String due) {
    return '$name, aplicada el $applied, prevista para $due';
  }

  @override
  String get vaccinationLink => 'Marcar como completada';

  @override
  String get vaccinationSkip => 'Continuar sin vincular';

  @override
  String vaccinationDeleteTitle(String name, String date, String pet) {
    return '¿Eliminar $name del $date de $pet?';
  }

  @override
  String get vaccinationDelete => 'Eliminar';

  @override
  String get vaccinationCancel => 'Cancelar';

  @override
  String get vaccinationDeleting => 'Eliminando…';

  @override
  String get vaccinationUnlink => 'Se desvincularán estas aplicaciones';

  @override
  String vaccinationRestoreDue(String date) {
    return 'La previsión del $date volverá a Próximas dosis';
  }

  @override
  String vaccinationKeepActual(String date) {
    return 'Se conservará la aplicación del $date';
  }

  @override
  String get vaccinationConfirmChange => 'Confirmar cambios';

  @override
  String vaccinationPartial(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas ilegibles',
      one: '1 entrada ilegible',
    );
    return 'Historial incompleto: $_temp0';
  }

  @override
  String get vaccinationLimited =>
      'Solo se comprobarán las coincidencias de las entradas disponibles';

  @override
  String get vaccinationReadFailed => 'No se pudo consultar el historial';

  @override
  String get vaccinationMissing => 'No se encontró la aplicación';

  @override
  String get vaccinationSaveFailed => 'No se guardó la vacuna';

  @override
  String get vaccinationDeleteFailed => 'No se eliminó la vacuna';

  @override
  String get vaccinationChanged => 'El historial cambió. Revisa los datos';

  @override
  String get vaccinationDiscard => '¿Descartar los cambios de esta vacuna?';
}
