import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/cubits/shortcuts/shortcuts_cubit.dart';
import 'package:kardex_app_front/cubits/toast/toast_cubit.dart';
import 'package:kardex_app_front/cubits/near_expiration/near_expiration_cubit.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/src/core/access_manager.dart';
import 'package:kardex_app_front/src/modules/settings/view/local_printer_settings_dialog.dart';
import 'package:kardex_app_front/src/tools/extensiones.dart';
import 'package:kardex_app_front/src/tools/tutorials/tutorials.dart';
import 'package:kardex_business/kardex_business.dart';

import 'package:kardex_app_front/widgets/design_system/design_system.dart';
import 'package:kardex_app_front/widgets/exchange_rate_status_button.dart';
import 'package:kardex_app_front/widgets/gates/gates.dart';
import 'package:toastification/toastification.dart';
import 'package:kardex_app_front/constants/route_names.dart';
import 'widgets/home_desktop_card.dart';
import 'widgets/home_end_drawer.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/widgets/shift_status_button.dart';
import 'widgets/home_quick_search_dialog.dart';
import 'widgets/near_expiration_banner.dart';
import '../data/home_modules_registry.dart';
import 'desktop/widgets/desktop_initial_panel.dart';
import 'desktop/widgets/desktop_module_sidebar.dart';
import 'desktop/widgets/desktop_submenu_panel.dart';

part 'mobile/home_mobile.dart';
part 'tablet/home_tablet.dart';
part 'desktop/home_desktop.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _RootScaffold();
  }
}

class _RootScaffold extends StatefulWidget {
  const _RootScaffold();

  @override
  State<_RootScaffold> createState() => _RootScaffoldState();
}

class _RootScaffoldState extends State<_RootScaffold> {
  late final HomeTutorialKeys _tutorialKeys = HomeTutorialKeys();
  late final HomeTutorial _tutorial = HomeTutorial(_tutorialKeys);

  void _showTutorial() {
    TutorialLauncher.show(
      context,
      _tutorial,
      beforeFocus: _tutorial.beforeFocus,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      bloc: getIt<AuthCubit>(),
      builder: (context, authState) {
        if (authState is AuthLoading) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (authState is AuthError) {
          return Scaffold(
            resizeToAvoidBottomInset: false,
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.logout),
                onPressed: () {
                  getIt<AuthCubit>().logout();
                },
              ),
              title: const Text("Error"),
            ),
            body: Center(
              child: Text(authState.message),
            ),
          );
        }

        if (authState is! Authenticated) {
          Future(() {
            if (!context.mounted) return;
            context.goNamed("login");
          });
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final user = authState.session.user;
        final policy = context.watch<AppSettingsCubit>().policy;
        final businessName = authState.servin.name.trim().isNotEmpty ? authState.servin.name.trim() : "Neptuno App";

        final hasShortcuts = context.watch<ShortcutsCubit>().state.shortcuts.isNotEmpty;
        final showShortcutsFab = hasShortcuts && !context.isDesktop();

        return BlocListener<ToastCubit, ToastState>(
          listener: (context, state) {
            if (state is! ToastMessage) {
              return;
            }
            toastification.show(
              context: context,
              type: ToastificationType.warning,
              title: Text(state.message),
              backgroundColor: Colors.amber.shade100,
            );
          },
          child: Scaffold(
            floatingActionButton: showShortcutsFab
                ? FloatingActionButton(
                    key: _tutorialKeys.shortcutsKey,
                    heroTag: null,
                    onPressed: () => context.pushNamed(RouteNames.shortcuts),
                    child: const Icon(FluentIcons.bookmark_multiple_24_filled),
                  )
                : null,
            floatingActionButtonLocation: showShortcutsFab
                ? (MediaQuery.sizeOf(context).width < maxPhoneScreenWidth
                      ? FloatingActionButtonLocation.endFloat
                      : FloatingActionButtonLocation.centerTop)
                : null,
            endDrawer: HomeEndDrawer(
              user: user,
              onOpenLocalPrinterSettings: () => showLocalPrinterSettingsDialog(context),
              onShowTutorial: _showTutorial,
            ),
            appBar: AppBar(
              title: CompanyLogo(
                imageUrl: policy.companyLogoUrl,
                height: 30,
                width: 120,
                fit: BoxFit.contain,
                alignment: Alignment.centerLeft,
                fallback: Text(
                  businessName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                placeholder: Text(
                  businessName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              actions: [
                if (context.isDesktop()) ...[
                  TutorialHelpButton(
                    tutorial: _tutorial,
                    beforeFocus: _tutorial.beforeFocus,
                  ),
                  const SizedBox(width: 4),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: ExchangeRateStatusButton(compact: !context.isDesktop()),
                ),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: ShiftStatusButton(compact: !context.isDesktop()),
                ),
                const SizedBox(width: 4),
                if (context.isMobileOrTablet() && canShowHomeQuickSearch(context))
                  IconButton(
                    key: _tutorialKeys.quickSearchKey,
                    tooltip: "Búsqueda rápida",
                    onPressed: () => showHomeQuickSearchDialog(context),
                    icon: const Icon(Icons.search),
                  ),

                AvatarButton(key: _tutorialKeys.avatarKey),
                const SizedBox(width: 12),
              ],
            ),
            backgroundColor: Colors.white,
            body: _Body(tutorialKeys: _tutorialKeys),
          ),
        );
      },
    );
  }
}

class AvatarButton extends StatefulWidget {
  const AvatarButton({
    super.key,
  });

  @override
  State<AvatarButton> createState() => _AvatarButtonState();
}

class _AvatarButtonState extends State<AvatarButton> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final authState = getIt<AuthCubit>().state;
    final isAllowedByServin = authState is Authenticated && authState.servin.isUsingExpirationDate;
    final isAllowedBySettings = getIt<AppSettingsCubit>().policy.useExpirationDates;

    if (!isAllowedByServin || !isAllowedBySettings) {
      return;
    }

    final branchId = getIt<AuthCubit>().currentBranchId;
    context.read<ToastCubit>().hasNearExpiration(branchId);
    context.read<NearExpirationCubit>().checkNearExpirations(branchId);
  }

  @override
  Widget build(BuildContext context) {
    final authState = getIt<AuthCubit>().state;
    if (authState is! Authenticated) {
      return const SizedBox.shrink();
    }

    final currentUser = authState.session.user;

    final firstLetter = currentUser.username[0];

    return GestureDetector(
      onTap: () async {
        Scaffold.of(context).openEndDrawer();
      },
      child: CircleAvatar(
        backgroundColor: Colors.amber.shade100,
        child: Center(
          child: Text(
            firstLetter,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black54,
            ),
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.tutorialKeys});

  final HomeTutorialKeys tutorialKeys;

  @override
  Widget build(BuildContext context) {
    final authState = getIt<AuthCubit>().state;
    if (authState is AuthLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }
    if (authState is! Authenticated) {
      Future(() {
        if (!context.mounted) return;
        context.goNamed("login");
      });
      return const Center(
        child: CircularProgressIndicator(),
      );
    }
    final user = authState.session.user;
    final userName = user.username;
    final firstName = userName.split(" ")[0];
    final currentBranch = getIt<AuthCubit>().currentBranch;

    if (context.isMobile()) {
      return _HomeMobileBody(
        firstName: firstName,
        currentBranch: currentBranch,
        tutorialKeys: tutorialKeys,
      );
    }

    if (context.isTablet()) {
      return _HomeTabletBody(
        firstName: firstName,
        currentBranch: currentBranch,
        tutorialKeys: tutorialKeys,
      );
    }

    return _HomeDesktopBody(
      firstName: firstName,
      currentBranch: currentBranch,
      tutorialKeys: tutorialKeys,
    );
  }
}

class HomeOption {
  final List<Modules> permissions;
  final HomeModuleId moduleId;
  final String title;
  final String? subtitle;
  final Color? accentColor;
  final IconData icon;
  final void Function() onTap;

  const HomeOption({
    required this.permissions,
    required this.moduleId,
    required this.title,
    this.subtitle,
    this.accentColor,
    required this.icon,
    required this.onTap,
  });
}

List<HomeOption> getHomeOptions(BuildContext context, [BranchInDb? branch]) {
  final currentBranch = branch ?? getIt<AuthCubit>().currentBranch;
  final isCommerce = currentBranch?.isCommerce ?? true;

  return [
    HomeOption(
      permissions: const [Modules.clients],
      moduleId: HomeModuleId.clients,
      title: "Lista de Clientes",
      subtitle: "Directorio, saldos y grupos de clientes",
      accentColor: const Color(0xFF2563EB),
      icon: FluentIcons.contact_card_16_filled,
      onTap: () => context.pushNamed("client-catalog"),
    ),
    HomeOption(
      permissions: const [Modules.suppliers],
      moduleId: HomeModuleId.suppliers,
      title: "Lista de Proveedores",
      subtitle: "Directorio de proveedores y compras",
      accentColor: const Color(0xFF0D9488),
      icon: FluentIcons.building_multiple_20_filled,
      onTap: () => context.pushNamed("suppliers-catalog"),
    ),
    HomeOption(
      permissions: const [Modules.products],
      moduleId: HomeModuleId.products,
      title: "Catálogo de Productos",
      subtitle: "Inventario, precios, categorías, unidades y escalas",
      accentColor: const Color(0xFF7C3AED),
      icon: FluentIcons.receipt_bag_20_filled,
      onTap: () => context.pushNamed("product-catalog"),
    ),
    if (isCommerce)
      HomeOption(
        permissions: const [Modules.commercial],
        moduleId: HomeModuleId.commercial,
        title: "Comercio",
        subtitle: "Terminal de venta, facturación y pedidos",
        accentColor: const Color(0xFF059669),
        icon: FluentIcons.money_calculator_20_filled,
        onTap: () => context.pushNamed("commercial"),
      ),
    if (isCommerce)
      HomeOption(
        permissions: const [Modules.pendingInvoices],
        moduleId: HomeModuleId.pendingAccounts,
        title: "Cuentas por Cobrar",
        subtitle: "Abonos, facturas pendientes y saldos",
        accentColor: const Color(0xFFD97706),
        icon: FluentIcons.receipt_money_24_filled,
        onTap: () => context.pushNamed("pending-accounts"),
      ),
    HomeOption(
      permissions: const [Modules.inventory],
      moduleId: HomeModuleId.inventory,
      title: "Inventario",
      subtitle: "Entradas, salidas, ajustes y traslados",
      accentColor: const Color(0xFFEA580C),
      icon: FluentIcons.box_toolbox_20_filled,
      onTap: () => context.pushNamed("inventory"),
    ),
    HomeOption(
      permissions: const [Modules.expenses],
      moduleId: HomeModuleId.expenses,
      title: "Gastos",
      subtitle: "Gastos operativos, proveedores y reportes",
      accentColor: const Color(0xFFE11D48),
      icon: FluentIcons.money_24_regular,
      onTap: () => context.pushNamed("expenses"),
    ),
    HomeOption(
      permissions: const [Modules.finance],
      moduleId: HomeModuleId.finance,
      title: "Finanzas",
      subtitle: "Flujo de caja, resúmenes y reportes",
      accentColor: const Color(0xFF4F46E5),
      icon: FluentIcons.arrow_trending_lines_24_regular,
      onTap: () => context.pushNamed("finances"),
    ),
    HomeOption(
      permissions: const [Modules.advancedTools],
      moduleId: HomeModuleId.advancedTools,
      title: "Herramientas Avanzadas",
      subtitle: "Estadísticas y proyecciones de venta",
      accentColor: const Color(0xFF9333EA),
      icon: Icons.schema_rounded,
      onTap: () => context.pushNamed("advanced-tools"),
    ),
    HomeOption(
      permissions: const [Modules.settings],
      moduleId: HomeModuleId.settings,
      title: "Configuraciones",
      subtitle: "Usuarios, sucursales e integraciones",
      accentColor: const Color(0xFF475569),
      icon: FluentIcons.settings_20_filled,
      onTap: () => context.pushNamed("settings"),
    ),
  ];
}
