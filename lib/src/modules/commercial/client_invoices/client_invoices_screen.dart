import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/cubits/bank_account_cubit/read_bank_account_cubit.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/tools/tools.dart';

import 'package:kardex_app_front/src/tools/extensiones.dart';
import 'cubit/write_invoice_cubit.dart';
import 'mobile/client_invoices_screen_mobile.dart';
import 'web/client_invoices_screen_web.dart';

import 'view_controller.dart';

class ClientInvoiceScreen extends StatefulWidget {
  const ClientInvoiceScreen({
    super.key,
    this.isOrder = false,
    this.isWholesale = false,
    this.initialClient,
  });

  final bool isOrder;
  final bool isWholesale;
  final ClientInDb? initialClient;

  @override
  State<ClientInvoiceScreen> createState() => _ClientInvoiceScreenState();
}

class _ClientInvoiceScreenState extends State<ClientInvoiceScreen> {
  late final ClientInvoiceViewController viewController;

  @override
  void initState() {
    super.initState();
    viewController = ClientInvoiceViewController(
      isWholesale: widget.isWholesale,
      applyInvoiceRounding: !widget.isOrder,
    );
    final initialClient = widget.initialClient;
    if (initialClient != null) {
      viewController.selectedClient = initialClient;
    }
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
    final invoiceRepo = context.read<InvoicesRepository>();
    final orderRepo = context.read<OrdersRepository>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => WriteInvoiceCubit(
            invoicesRepository: invoiceRepo,
            ordersRepository: orderRepo,
            documentType: widget.isOrder ? .order : .invoice,
            viewController: viewController,
          ),
        ),
      ],
      child: _RootScaffold(isWholesale: widget.isWholesale),
    );
  }
}

class _RootScaffold extends StatelessWidget {
  const _RootScaffold({required this.isWholesale});
  final bool isWholesale;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final res = await DialogManager.confirmActionDialog(context, "Deseas salir?");
        if (res != true) return;
        if (!context.mounted) return;
        context.pop();
      },
      child: ShortcutContainer(
        child: Scaffold(
          body: _Body(isWholesale: isWholesale),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.isWholesale});
  final bool isWholesale;

  @override
  Widget build(BuildContext context) {
    final isMobile = context.isMobileOrTablet();

    if (isMobile) {
      return ClientInvoicesScreenMobile(
        pageTitle: isWholesale ? "Facturacion Cliente (Mayorista)" : null,
      );
    }

    return ClientInvoicesScreenWeb(
      pageTitle: isWholesale ? "Facturacion Cliente (Mayorista)" : null,
    );
  }
}
