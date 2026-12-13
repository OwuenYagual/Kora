import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/l10n/app_localizations.dart';
import 'package:kora/shared/theme/design_tokens.dart';
import 'package:kora/shared/theme/kora_theme.dart';
import 'package:kora/shared/widgets/section_layout.dart';
import 'package:kora/shared/widgets/status_panel.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'the status panel distinguishes waiting, information and errors',
    (tester) async {
      await tester.pumpWidget(
        _host(
          (messages) => StatusPanel(
            kind: StatusKind.waiting,
            message: messages.startupLoading,
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Abriendo los datos del dispositivo'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsNothing);
      expect(find.byType(FilledButton), findsNothing);

      await tester.pumpWidget(
        _host(
          (messages) => StatusPanel(
            kind: StatusKind.information,
            message: messages.homeEmpty,
            action: StatusAction(label: messages.petRegister, onPressed: () {}),
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byIcon(Icons.error_outline), findsNothing);
      expect(find.text('Aún no tienes mascotas registradas'), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, 'Registrar mascota'),
        findsOneWidget,
      );

      await tester.pumpWidget(
        _host(
          (messages) => StatusPanel(
            kind: StatusKind.error,
            message: messages.startupReadFailed,
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      final text = tester.widget<Text>(
        find.text('No se pudo acceder a los datos de este dispositivo'),
      );
      expect(text.style?.color, KoraTheme.light.colorScheme.error);
    },
  );

  testWidgets('status updates use one stable live region for their message', (
    tester,
  ) async {
    final liveRegion = find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.liveRegion == true,
    );
    await tester.pumpWidget(
      _host(
        (messages) => StatusPanel(
          kind: StatusKind.waiting,
          message: messages.startupLoading,
        ),
      ),
    );
    expect(liveRegion, findsOneWidget);
    final initial = tester.getSemantics(liveRegion);
    expect(
      initial,
      isSemantics(
        label: 'Abriendo los datos del dispositivo',
        isLiveRegion: true,
      ),
    );

    await tester.pumpWidget(
      _host(
        (messages) => StatusPanel(
          kind: StatusKind.information,
          message: messages.homeEmpty,
        ),
      ),
    );
    expect(liveRegion, findsOneWidget);
    expect(tester.getSemantics(liveRegion).id, initial.id);
    expect(
      tester.getSemantics(liveRegion),
      isSemantics(
        label: 'Aún no tienes mascotas registradas',
        isLiveRegion: true,
      ),
    );

    Widget errorPanel(AppLocalizations messages) => StatusPanel(
      kind: StatusKind.error,
      message: messages.themeSaveFailed,
      action: StatusAction(
        label: messages.retry,
        semanticsLabel: messages.retrySaveAppearance,
        onPressed: () {},
      ),
    );
    await tester.pumpWidget(_host(errorPanel));
    expect(liveRegion, findsOneWidget);
    final updated = tester.getSemantics(liveRegion);
    expect(updated.id, initial.id);
    expect(
      updated,
      isSemantics(
        label: 'No se guardó el cambio de apariencia',
        isLiveRegion: true,
      ),
    );
    expect(
      find.bySemanticsLabel('No se guardó el cambio de apariencia'),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(
        find.bySemanticsLabel('Reintentar guardar la apariencia'),
      ),
      isSemantics(
        label: 'Reintentar guardar la apariencia',
        isButton: true,
        hasTapAction: true,
      ),
    );

    await tester.pumpWidget(_host(errorPanel, theme: KoraTheme.dark));
    expect(tester.getSemantics(liveRegion).id, updated.id);
    expect(
      find.bySemanticsLabel('No se guardó el cambio de apariencia'),
      findsOneWidget,
    );
    expect(tester.takeAnnouncements(), isEmpty);
  });

  testWidgets(
    'a narrow safe area can scroll to the panel and section actions',
    (tester) async {
      await tester.runAsync(() async {
        final roboto = FontLoader(DesignTokens.fontFamily)
          ..addFont(rootBundle.load('assets/fonts/roboto/Roboto-Variable.ttf'));
        await roboto.load();
      });
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(240, 280);
      tester.view.padding = const FakeViewPadding(top: 20, bottom: 24, left: 8);
      addTearDown(tester.view.reset);
      var retries = 0;
      var registrations = 0;

      await tester.pumpWidget(
        _host(
          (messages) => SectionLayout(
            title: messages.home,
            child: StatusPanel(
              kind: StatusKind.error,
              message: messages.homeUnreadable(2),
              action: StatusAction(
                label: messages.retry,
                onPressed: () => retries++,
              ),
            ),
            actions: FilledButton(
              onPressed: () => registrations++,
              child: Text(messages.petRegister),
            ),
          ),
          theme: KoraTheme.dark,
          textScaler: const TextScaler.linear(3),
        ),
      );
      final sectionTitle = find.text('Inicio');
      expect(tester.getTopLeft(sectionTitle).dy, greaterThanOrEqualTo(20));
      expect(
        tester.getTopLeft(sectionTitle).dx,
        greaterThanOrEqualTo(8 + DesignTokens.horizontalMargin),
      );
      final error = tester.widget<Text>(
        find.text('No se pudieron abrir 2 fichas'),
      );
      expect(error.maxLines, isNull);
      expect(error.overflow, isNull);

      final retry = find.widgetWithText(FilledButton, 'Reintentar');
      final petRegister = find.widgetWithText(
        FilledButton,
        'Registrar mascota',
      );
      for (final button in [retry, petRegister]) {
        await Scrollable.ensureVisible(tester.element(button), alignment: 1);
        await tester.pumpAndSettle();
        final bounds = tester.getRect(button);
        expect(
          bounds.size.shortestSide,
          greaterThanOrEqualTo(DesignTokens.minimumTapTarget),
        );
        expect(bounds.bottom, lessThanOrEqualTo(280 - 24));
        await tester.tap(button);
        await tester.pumpAndSettle();
      }
      expect(retries, 1);
      expect(registrations, 1);
      expect(tester.takeException(), isNull);
    },
  );

  test('bundles the Material icon font used by the error panel', () async {
    final manifest = jsonDecode(
      await rootBundle.loadString('FontManifest.json'),
    );
    expect(manifest, contains(containsPair('family', 'MaterialIcons')));
  });
}

Widget _host(
  Widget Function(AppLocalizations messages) content, {
  ThemeData? theme,
  TextScaler textScaler = TextScaler.noScaling,
}) => MaterialApp(
  theme: theme ?? KoraTheme.light,
  locale: const Locale('es'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: textScaler),
    child: child!,
  ),
  home: Scaffold(
    body: Builder(builder: (context) => content(AppLocalizations.of(context))),
  ),
);
