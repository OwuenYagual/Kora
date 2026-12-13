import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('es')];

  /// No description provided for @startupLoading.
  ///
  /// In es, this message translates to:
  /// **'Abriendo los datos del dispositivo'**
  String get startupLoading;

  /// No description provided for @startupReadFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo acceder a los datos de este dispositivo'**
  String get startupReadFailed;

  /// No description provided for @startupWriteFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pueden guardar cambios en este dispositivo'**
  String get startupWriteFailed;

  /// No description provided for @startupTimedOut.
  ///
  /// In es, this message translates to:
  /// **'No se pudo confirmar el acceso a los datos a tiempo'**
  String get startupTimedOut;

  /// No description provided for @retry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get retry;

  /// Accessibility label for the retry button after an appearance change fails to save.
  ///
  /// In es, this message translates to:
  /// **'Reintentar guardar la apariencia'**
  String get retrySaveAppearance;

  /// No description provided for @home.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get home;

  /// No description provided for @settings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get settings;

  /// No description provided for @openSettings.
  ///
  /// In es, this message translates to:
  /// **'Abrir Ajustes'**
  String get openSettings;

  /// No description provided for @homeLoading.
  ///
  /// In es, this message translates to:
  /// **'Consultando las mascotas'**
  String get homeLoading;

  /// No description provided for @homeEmpty.
  ///
  /// In es, this message translates to:
  /// **'Aún no tienes mascotas registradas'**
  String get homeEmpty;

  /// No description provided for @homeQueryFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo consultar la lista de mascotas'**
  String get homeQueryFailed;

  /// No description provided for @homeUnreadable.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{No se pudo abrir 1 ficha} other{No se pudieron abrir {count} fichas}}'**
  String homeUnreadable(int count);

  /// No description provided for @petSpeciesDog.
  ///
  /// In es, this message translates to:
  /// **'Perro'**
  String get petSpeciesDog;

  /// No description provided for @petSpeciesCat.
  ///
  /// In es, this message translates to:
  /// **'Gato'**
  String get petSpeciesCat;

  /// No description provided for @petSpeciesOrdinal.
  ///
  /// In es, this message translates to:
  /// **'{species}, {position} de {total}'**
  String petSpeciesOrdinal(String species, int position, int total);

  /// No description provided for @petRowLabel.
  ///
  /// In es, this message translates to:
  /// **'{name}, {description}'**
  String petRowLabel(String name, String description);

  /// No description provided for @petBack.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get petBack;

  /// No description provided for @petDetail.
  ///
  /// In es, this message translates to:
  /// **'Ficha de mascota'**
  String get petDetail;

  /// No description provided for @petDetailLoading.
  ///
  /// In es, this message translates to:
  /// **'Consultando la ficha'**
  String get petDetailLoading;

  /// No description provided for @petDetailFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir la ficha'**
  String get petDetailFailed;

  /// No description provided for @petDetailMissing.
  ///
  /// In es, this message translates to:
  /// **'No se encontró la ficha'**
  String get petDetailMissing;

  /// No description provided for @petRegister.
  ///
  /// In es, this message translates to:
  /// **'Registrar mascota'**
  String get petRegister;

  /// No description provided for @petEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar mascota'**
  String get petEdit;

  /// No description provided for @petName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get petName;

  /// No description provided for @petSpecies.
  ///
  /// In es, this message translates to:
  /// **'Especie'**
  String get petSpecies;

  /// No description provided for @petChooseSpecies.
  ///
  /// In es, this message translates to:
  /// **'Elige la especie'**
  String get petChooseSpecies;

  /// No description provided for @petSpeciesOther.
  ///
  /// In es, this message translates to:
  /// **'Otra'**
  String get petSpeciesOther;

  /// No description provided for @petOtherSpecies.
  ///
  /// In es, this message translates to:
  /// **'Escribe la especie'**
  String get petOtherSpecies;

  /// No description provided for @petBreed.
  ///
  /// In es, this message translates to:
  /// **'Raza'**
  String get petBreed;

  /// No description provided for @petSex.
  ///
  /// In es, this message translates to:
  /// **'Sexo'**
  String get petSex;

  /// No description provided for @petSexMale.
  ///
  /// In es, this message translates to:
  /// **'Macho'**
  String get petSexMale;

  /// No description provided for @petSexFemale.
  ///
  /// In es, this message translates to:
  /// **'Hembra'**
  String get petSexFemale;

  /// No description provided for @petUnknown.
  ///
  /// In es, this message translates to:
  /// **'Sin especificar'**
  String get petUnknown;

  /// No description provided for @petBirthDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha de nacimiento'**
  String get petBirthDate;

  /// No description provided for @petBirthDateInput.
  ///
  /// In es, this message translates to:
  /// **'Fecha de nacimiento (AAAA-MM-DD)'**
  String get petBirthDateInput;

  /// No description provided for @petRequiredField.
  ///
  /// In es, this message translates to:
  /// **'{label} (campo obligatorio)'**
  String petRequiredField(String label);

  /// No description provided for @petRequiredError.
  ///
  /// In es, this message translates to:
  /// **'Completa este campo'**
  String get petRequiredError;

  /// No description provided for @petLengthError.
  ///
  /// In es, this message translates to:
  /// **'Usa hasta 80 caracteres'**
  String get petLengthError;

  /// No description provided for @petInvalidDate.
  ///
  /// In es, this message translates to:
  /// **'Introduce una fecha válida'**
  String get petInvalidDate;

  /// No description provided for @petFutureDate.
  ///
  /// In es, this message translates to:
  /// **'La fecha no puede ser posterior a hoy'**
  String get petFutureDate;

  /// No description provided for @petPhoto.
  ///
  /// In es, this message translates to:
  /// **'Foto de la mascota'**
  String get petPhoto;

  /// No description provided for @petAddPhoto.
  ///
  /// In es, this message translates to:
  /// **'Añadir foto'**
  String get petAddPhoto;

  /// No description provided for @petCapturePhoto.
  ///
  /// In es, this message translates to:
  /// **'Tomar foto'**
  String get petCapturePhoto;

  /// No description provided for @petPickPhoto.
  ///
  /// In es, this message translates to:
  /// **'Elegir del dispositivo'**
  String get petPickPhoto;

  /// No description provided for @petReplacePhoto.
  ///
  /// In es, this message translates to:
  /// **'Cambiar foto'**
  String get petReplacePhoto;

  /// No description provided for @petRemovePhoto.
  ///
  /// In es, this message translates to:
  /// **'Quitar foto'**
  String get petRemovePhoto;

  /// No description provided for @petPhotoDenied.
  ///
  /// In es, this message translates to:
  /// **'No se concedió permiso para abrir la cámara o la foto'**
  String get petPhotoDenied;

  /// No description provided for @petPhotoUnavailable.
  ///
  /// In es, this message translates to:
  /// **'La cámara o el selector de fotos no está disponible'**
  String get petPhotoUnavailable;

  /// No description provided for @petPhotoUnreadable.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir la foto'**
  String get petPhotoUnreadable;

  /// No description provided for @petSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get petSave;

  /// No description provided for @petSaving.
  ///
  /// In es, this message translates to:
  /// **'Guardando…'**
  String get petSaving;

  /// No description provided for @petSaveFailed.
  ///
  /// In es, this message translates to:
  /// **'No se guardó la ficha'**
  String get petSaveFailed;

  /// No description provided for @petDiscardTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Descartar cambios?'**
  String get petDiscardTitle;

  /// No description provided for @petDiscardMessage.
  ///
  /// In es, this message translates to:
  /// **'Se perderán los cambios de esta ficha, incluida la foto.'**
  String get petDiscardMessage;

  /// No description provided for @petKeepEditing.
  ///
  /// In es, this message translates to:
  /// **'Seguir editando'**
  String get petKeepEditing;

  /// No description provided for @petDiscard.
  ///
  /// In es, this message translates to:
  /// **'Descartar cambios'**
  String get petDiscard;

  /// No description provided for @appearance.
  ///
  /// In es, this message translates to:
  /// **'Apariencia'**
  String get appearance;

  /// No description provided for @themeSystem.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get themeDark;

  /// No description provided for @themeSaving.
  ///
  /// In es, this message translates to:
  /// **'Guardando la apariencia'**
  String get themeSaving;

  /// No description provided for @themeReadFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo recuperar tu elección. Kora está usando la apariencia del dispositivo'**
  String get themeReadFailed;

  /// No description provided for @themeSaveFailed.
  ///
  /// In es, this message translates to:
  /// **'No se guardó el cambio de apariencia'**
  String get themeSaveFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
