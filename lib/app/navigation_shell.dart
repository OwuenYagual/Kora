import 'dart:ui' show SemanticsRole;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/appearance/presentation/settings_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/pets/presentation/pet_detail_screen.dart';
import '../features/pets/presentation/pet_form_screen.dart';
import '../features/vaccinations/domain/vaccination.dart';
import '../features/vaccinations/presentation/vaccination_detail_screen.dart';
import '../features/vaccinations/presentation/vaccination_form_screen.dart';
import '../features/vaccinations/presentation/vaccination_history_screen.dart';
import '../l10n/app_localizations.dart';
import '../shared/theme/design_tokens.dart';
import '../shared/widgets/section_layout.dart';

enum AppSection { home, settings }

final navigationSectionProvider =
    NotifierProvider<NavigationController, AppSection>(
      NavigationController.new,
    );

class NavigationController extends Notifier<AppSection> {
  @override
  AppSection build() => AppSection.home;

  void select(AppSection section) {
    if (state != section) state = section;
  }
}

class NavigationShell extends ConsumerWidget {
  const NavigationShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final section = ref.watch(navigationSectionProvider);
    final navigation = ref.read(navigationSectionProvider.notifier);
    final messages = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final isHome = section == AppSection.home;
    final navigator = Navigator.of(context);
    void openSettings() => navigation.select(AppSection.settings);

    String historyPath(int petId) => '/pets/$petId/vaccinations';

    void openVaccinationForm(int petId, {Vaccination? original}) {
      final suffix = original == null ? 'new' : '${original.id}/edit';
      navigator.push<int>(
        MaterialPageRoute<int>(
          settings: RouteSettings(
            name: '${historyPath(petId)}/$suffix',
            arguments: original ?? petId,
          ),
          builder: (_) =>
              VaccinationFormScreen(petId: petId, original: original),
        ),
      );
    }

    void openVaccination(int petId, int vaccinationId) {
      navigator.push<int>(
        MaterialPageRoute<int>(
          settings: RouteSettings(
            name: '${historyPath(petId)}/$vaccinationId',
            arguments: (petId: petId, id: vaccinationId),
          ),
          builder: (_) => VaccinationDetailScreen(
            petId: petId,
            vaccinationId: vaccinationId,
            onEdit: (original) =>
                openVaccinationForm(petId, original: original),
          ),
        ),
      );
    }

    void openVaccinations(int petId) {
      navigator.push<void>(
        MaterialPageRoute<void>(
          settings: RouteSettings(name: historyPath(petId), arguments: petId),
          builder: (_) => VaccinationHistoryScreen(
            petId: petId,
            onRegister: () => openVaccinationForm(petId),
            onOpenVaccination: (id) => openVaccination(petId, id),
          ),
        ),
      );
    }

    void openPet(int id) {
      navigator.push<void>(
        MaterialPageRoute<void>(
          settings: RouteSettings(name: '/pets/$id', arguments: id),
          builder: (_) => PetDetailScreen(
            petId: id,
            onOpenVaccinations: openVaccinations,
            onOpenVaccination: (vaccinationId) =>
                openVaccination(id, vaccinationId),
            onEdit: (profile) => navigator.push<void>(
              MaterialPageRoute<void>(
                settings: RouteSettings(
                  name: '/pets/$id/edit',
                  arguments: profile,
                ),
                builder: (_) => PetFormScreen(initial: profile),
              ),
            ),
          ),
        ),
      );
    }

    return PopScope<void>(
      canPop: isHome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !isHome) navigation.select(AppSection.home);
      },
      child: Scaffold(
        body: SectionLayout(
          key: ValueKey(section),
          title: isHome ? messages.home : messages.settings,
          child: isHome
              ? HomeScreen(
                  onRegister: () => navigator.push<void>(
                    MaterialPageRoute<void>(
                      settings: const RouteSettings(name: '/pets/new'),
                      builder: (_) => const PetFormScreen(),
                    ),
                  ),
                  onOpenPet: openPet,
                  onOpenVaccinations: openVaccinations,
                )
              : const SettingsScreen(),
        ),
        bottomNavigationBar: Material(
          color: colors.surfaceContainer,
          child: SafeArea(
            top: false,
            child: Semantics(
              role: SemanticsRole.tabBar,
              container: true,
              explicitChildNodes: true,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _Destination(
                        label: messages.home,
                        icon: isHome ? Icons.home : Icons.home_outlined,
                        selected: isHome,
                        onTap: () => navigation.select(AppSection.home),
                      ),
                    ),
                    Expanded(
                      child: _Destination(
                        label: messages.settings,
                        icon: isHome ? Icons.settings_outlined : Icons.settings,
                        selected: !isHome,
                        onTap: openSettings,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  const _Destination({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return MergeSemantics(
      child: Semantics(
        role: SemanticsRole.tab,
        label: label,
        selected: selected,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: DesignTokens.minimumTapTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.all(DesignTokens.space8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  DecoratedBox(
                    decoration: ShapeDecoration(
                      color: selected ? colors.primaryContainer : null,
                      shape: const StadiumBorder(),
                    ),
                    child: SizedBox(
                      width:
                          DesignTokens.minimumTapTarget + DesignTokens.space16,
                      height: DesignTokens.space32,
                      child: Icon(
                        icon,
                        color: selected
                            ? colors.onPrimaryContainer
                            : colors.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: DesignTokens.space4),
                  ExcludeSemantics(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
