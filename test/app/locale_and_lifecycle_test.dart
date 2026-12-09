import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/kora_app.dart';
import 'package:kora/features/startup/domain/startup_state.dart';
import 'package:kora/features/startup/presentation/startup_controller.dart';
import 'package:kora/l10n/app_localizations.dart';

void main() {
  testWidgets('An English device gets Spanish messages and control labels', (
    tester,
  ) async {
    final platform = tester.platformDispatcher;
    platform.localesTestValue = const [Locale('en', 'US')];
    addTearDown(platform.clearLocalesTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          startupControllerProvider.overrideWith(_WaitingStartup.new),
        ],
        child: const KoraApp(),
      ),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(Directionality).last);
    expect(Localizations.localeOf(context), const Locale('es'));
    expect(WidgetsLocalizations.of(context).copyButtonLabel, 'Copiar');

    final messages = AppLocalizations.of(context);
    expect(messages.startupLoading, 'Abriendo los datos del dispositivo');
    expect(
      messages.startupReadFailed,
      'No se pudo acceder a los datos de este dispositivo',
    );
    expect(
      messages.startupWriteFailed,
      'No se pueden guardar cambios en este dispositivo',
    );
    expect(
      messages.startupTimedOut,
      'No se pudo confirmar el acceso a los datos a tiempo',
    );
    expect(messages.home, 'Inicio');
    expect(messages.settings, 'Ajustes');
    expect(messages.openSettings, 'Abrir Ajustes');
    expect(messages.homeLoading, 'Consultando las mascotas');
    expect(messages.homeEmpty, 'Aún no tienes mascotas registradas');
    expect(
      messages.homeQueryFailed,
      'No se pudo consultar si hay mascotas registradas',
    );
    expect(messages.appearance, 'Apariencia');
    expect(messages.themeSystem, 'Sistema');
    expect(messages.themeLight, 'Claro');
    expect(messages.themeDark, 'Oscuro');
    expect(messages.themeSaving, 'Guardando la apariencia');
    expect(
      messages.themeReadFailed,
      'No se pudo recuperar tu elección. Kora está usando la apariencia del dispositivo',
    );
    expect(messages.themeSaveFailed, 'No se guardó el cambio de apariencia');
    expect(messages.retry, 'Reintentar');
    expect(messages.retrySaveAppearance, 'Reintentar guardar la apariencia');
  });
}

class _WaitingStartup extends StartupController {
  @override
  StartupState build() => StartupBlocked.checking;
}
