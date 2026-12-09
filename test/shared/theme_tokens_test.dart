import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/kora_app.dart';
import 'package:kora/features/startup/domain/startup_state.dart';
import 'package:kora/features/startup/presentation/startup_controller.dart';
import 'package:kora/shared/theme/design_tokens.dart';
import 'package:kora/shared/theme/kora_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final brightness in Brightness.values) {
    group('${brightness.name} Material theme', () {
      late ThemeData theme;

      setUp(() {
        theme = brightness == Brightness.light
            ? KoraTheme.light
            : KoraTheme.dark;
      });

      test('exposes the planned color pairs and contrast ratios', () {
        final colors = theme.colorScheme;
        expect(theme.useMaterial3, isTrue);
        expect(colors.brightness, brightness);
        expect(theme.scaffoldBackgroundColor, colors.surface);

        final pairs = brightness == Brightness.light
            ? [
                (
                  colors.surface,
                  colors.onSurface,
                  0xFFFAF9FD,
                  0xFF252332,
                  14.68,
                ),
                (
                  colors.primary,
                  colors.onPrimary,
                  0xFF5F4393,
                  0xFFFFFFFF,
                  7.75,
                ),
                (
                  colors.primaryContainer,
                  colors.onPrimaryContainer,
                  0xFFEBDDFC,
                  0xFF32204C,
                  11.25,
                ),
                (colors.surface, colors.error, 0xFFFAF9FD, 0xFF941F3C, 7.95),
              ]
            : [
                (
                  colors.surface,
                  colors.onSurface,
                  0xFF201E28,
                  0xFFF3EFF9,
                  14.50,
                ),
                (
                  colors.primary,
                  colors.onPrimary,
                  0xFFD5BCFF,
                  0xFF32204C,
                  8.62,
                ),
                (
                  colors.primaryContainer,
                  colors.onPrimaryContainer,
                  0xFF443154,
                  0xFFF4DDFF,
                  9.17,
                ),
                (colors.surface, colors.error, 0xFF201E28, 0xFFFFAAC0, 9.21),
              ];

        for (final (
              background,
              foreground,
              expectedBackground,
              expectedForeground,
              ratio,
            )
            in pairs) {
          expect(background, Color(expectedBackground));
          expect(foreground, Color(expectedForeground));
          expect(_contrast(background, foreground), closeTo(ratio, 0.005));
        }
      });

      test(
        'uses Roboto with the planned type sizes, weights and line heights',
        () {
          final text = theme.textTheme;
          final styles = [
            (text.headlineSmall!, 28.0, 36.0, FontWeight.w600),
            (text.titleLarge!, 20.0, 28.0, FontWeight.w600),
            (text.bodyLarge!, 16.0, 24.0, FontWeight.w400),
            (text.labelLarge!, 16.0, 24.0, FontWeight.w600),
          ];

          for (final (style, size, lineHeight, weight) in styles) {
            expect(style.fontFamily, 'Roboto');
            expect(style.fontSize, size);
            expect(style.fontWeight, weight);
            expect(
              style.height! * style.fontSize!,
              closeTo(lineHeight, 0.0001),
            );
            expect(style.fontVariations, [
              FontVariation.weight(weight.value.toDouble()),
            ]);
          }
        },
      );

      test('keeps the standard padded touch targets', () {
        expect(theme.materialTapTargetSize, MaterialTapTargetSize.padded);
        expect(theme.visualDensity, VisualDensity.standard);
      });
    });
  }

  test('publishes the planned spacing, margin and minimum touch target', () {
    expect(
      [
        DesignTokens.space4,
        DesignTokens.space8,
        DesignTokens.space12,
        DesignTokens.space16,
        DesignTokens.space24,
        DesignTokens.space32,
      ],
      [4, 8, 12, 16, 24, 32],
    );
    expect(DesignTokens.horizontalMargin, 20);
    expect(DesignTokens.minimumTapTarget, 48);
  });

  test('bundles Roboto and its license as local Flutter assets', () async {
    const fontAsset = 'assets/fonts/roboto/Roboto-Variable.ttf';
    final manifest = jsonDecode(
      await rootBundle.loadString('FontManifest.json'),
    ) as List<dynamic>;
    expect(
      manifest,
      contains(
        equals({
          'family': 'Roboto',
          'fonts': [
            {'asset': fontAsset},
          ],
        }),
      ),
    );
    expect((await rootBundle.load(fontAsset)).getUint32(0), 0x00010000);
    expect(
      await rootBundle.loadString('assets/fonts/roboto/OFL.txt'),
      contains('SIL OPEN FONT LICENSE'),
    );
  });

  testWidgets(
    'startup uses the Kora palette as the system brightness changes',
    (tester) async {
      final platform = tester.platformDispatcher;
      platform.platformBrightnessTestValue = Brightness.light;
      addTearDown(platform.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            startupControllerProvider.overrideWith(_WaitingStartup.new),
          ],
          child: const KoraApp(),
        ),
      );

      ColorScheme currentColors() =>
          Theme.of(tester.element(find.byType(SizedBox).last)).colorScheme;

      expect(currentColors().surface, const Color(0xFFFAF9FD));
      platform.platformBrightnessTestValue = Brightness.dark;
      await tester.pump();
      expect(currentColors().surface, const Color(0xFF201E28));
    },
  );
}

double _contrast(Color first, Color second) {
  final a = first.computeLuminance();
  final b = second.computeLuminance();
  return a >= b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
}

class _WaitingStartup extends StartupController {
  @override
  StartupState build() => StartupBlocked.checking;
}
