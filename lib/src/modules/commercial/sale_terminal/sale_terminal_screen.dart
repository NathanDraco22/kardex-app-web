import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/cubits/bank_account_cubit/read_bank_account_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/cubit/read_terminal_product_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/cubit/write_terminal_invoice_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/mobile/sale_terminal_screen_mobile.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/tablet/sale_terminal_screen_tablet.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/view_controller.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/web/sale_terminal_screen_web.dart';
import 'package:kardex_app_front/src/tools/extensiones.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';

class SaleTerminalScreen extends StatefulWidget {
  const SaleTerminalScreen({super.key});

  @override
  State<SaleTerminalScreen> createState() => _SaleTerminalScreenState();
}

class _SaleTerminalScreenState extends State<SaleTerminalScreen> {
  late final SaleTerminalViewController viewController;

  @override
  void initState() {
    super.initState();
    viewController = SaleTerminalViewController();
    _preloadBankAccountsIfEnabled();
  }

  void _preloadBankAccountsIfEnabled() {
    final useBankAccounts = getIt.isRegistered<AppSettingsCubit>() &&
        getIt<AppSettingsCubit>().policy.useBankAccounts;
    if (useBankAccounts && getIt.isRegistered<ReadBankAccountCubit>()) {
      final bankCubit = getIt<ReadBankAccountCubit>();
      if (bankCubit.state is ReadBankAccountSuccess) {
        unawaited(bankCubit.refresh());
      } else {
        unawaited(bankCubit.loadAll(onlyActive: false));
      }
    }
  }

  @override
  void dispose() {
    viewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = getIt<AuthCubit>().state;
    if (authState is! Authenticated) {
      return const Scaffold(
        body: Center(
          child: Text("Error de Autenticación"),
        ),
      );
    }

    final invoicesRepo = context.read<InvoicesRepository>();
    final productsRepo = context.read<ProductsRepository>();

    return Gate(
      filters: const [SaleTerminalGateFilter()],
      fallback: Scaffold(
        appBar: AppBar(title: const Text("Terminal de Venta")),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.info_outline, size: 48),
                const SizedBox(height: 12),
                const Text(
                  "La Terminal de Venta no está disponible mientras el identificador único esté activo.",
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: const Text("Volver"),
                ),
              ],
            ),
          ),
        ),
      ),
      child: ShortcutContainer(
        child: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (context) => ReadTerminalProductCubit(
                productsRepository: productsRepo,
                branchId: authState.branch.id,
              )..loadProducts(),
            ),
            BlocProvider(
              create: (context) => WriteTerminalInvoiceCubit(
                invoicesRepository: invoicesRepo,
                viewController: viewController,
              ),
            ),
          ],
          child: const _RootScaffold(),
        ),
      ),
    );
  }
}

class _RootScaffold extends StatelessWidget {
  const _RootScaffold();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      resizeToAvoidBottomInset: false,
      body: _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final viewController = context.read<WriteTerminalInvoiceCubit>().viewController;

    if (context.isDesktop()) {
      return SaleTerminalScreenWeb(viewController: viewController);
    }

    if (context.isMobile()) {
      return SaleTerminalScreenMobile(viewController: viewController);
    }

    return SaleTerminalScreenTablet(viewController: viewController);
  }
}
