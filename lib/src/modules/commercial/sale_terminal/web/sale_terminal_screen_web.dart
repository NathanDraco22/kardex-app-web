import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/cubit/read_terminal_product_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/cubit/write_terminal_invoice_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/sale_completion.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/shared_actions.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/view_controller.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/widgets/terminal_cart_item_tile.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/widgets/terminal_desktop_client_card.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/widgets/terminal_empty_cart.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/widgets/terminal_pay_button.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/widgets/terminal_price_level_dropdown.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/widgets/terminal_product_tile.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/widgets/terminal_totals_summary.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/widgets/terminal_unit_type_selector.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/widgets/shift_cash_movements_icon_button.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/widgets/shift_status_button.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/widgets/dialogs/models/commercial_product_result.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/commercial/commercial_product_dialog.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';

import 'mediator.dart';

part 'sections/header_section.dart';
part 'sections/products_section.dart';
part 'sections/cart_section.dart';

class SaleTerminalScreenWeb extends StatelessWidget {
  const SaleTerminalScreenWeb({
    super.key,
    required this.viewController,
  });

  final SaleTerminalViewController viewController;

  @override
  Widget build(BuildContext context) {
    viewController.autoFocusSearch = true;
    viewController.requestSearchFocus();

    return BlocListener<WriteTerminalInvoiceCubit, WriteTerminalInvoiceState>(
      listener: (context, state) async {
        if (state is WriteTerminalInvoiceInProgress) {
          LoadingDialogManager.showLoadingDialog(context);
          return;
        }

        if (state is WriteTerminalInvoiceError) {
          LoadingDialogManager.closeLoadingDialog(context);
          await DialogManager.showErrorDialog(context, state.message);
          if (!context.mounted) return;
          viewController.requestSearchFocus();
          return;
        }

        if (state is WriteTerminalInvoiceSuccess) {
          LoadingDialogManager.closeLoadingDialog(context);
          await handleTerminalSaleCompletion(context, state.invoice);
          if (!context.mounted) return;
          viewController.requestSearchFocus();
          return;
        }
      },
      child: SaleTerminalWebMediator(
        viewController: viewController,
        child: const _RootScaffold(),
      ),
    );
  }
}

class _RootScaffold extends StatelessWidget {
  const _RootScaffold();

  @override
  Widget build(BuildContext context) {
    final viewController = SaleTerminalWebMediator.of(context).viewController;
    final showCashDrawerButton = context.watch<AppSettingsCubit>().policy.useCashDrawerButton;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await handleTerminalExit(context, viewController: viewController);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(
            onPressed: () => handleTerminalExit(context, viewController: viewController),
          ),
          title: const Text("Terminal de Venta"),
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: ExchangeRateStatusButton(
                onUpdated: viewController.requestSearchFocus,
              ),
            ),
            const SizedBox(width: 4),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: ShiftStatusButton(),
            ),
            const SizedBox(width: 4),
            if (showCashDrawerButton)
              IconButton(
                icon: const Icon(Icons.point_of_sale_outlined),
                tooltip: "Abrir caja",
                onPressed: () => openCashDrawerFromTerminal(
                  context,
                  viewController: viewController,
                ),
              ),
            ShiftCashMovementsIconButton(
              onPressed: () => openShiftCashMovementsModal(
                context,
                viewController: viewController,
              ),
            ),
            Gate(
              filters: const [CashMovementsGateFilter()],
              child: IconButton(
                icon: const Icon(Icons.badge_outlined),
                tooltip: "Arqueo y Resultados por Usuario",
                onPressed: () => openUserOperationsResults(
                  context,
                  viewController: viewController,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.account_balance_wallet_outlined),
              tooltip: "Cuentas por cobrar",
              onPressed: () => openPendingClientsModal(context, viewController: viewController),
            ),
            IconButton(
              icon: const Icon(Icons.receipt_long_outlined),
              tooltip: "Últimas facturas",
              onPressed: () => openRecentInvoicesModal(context, viewController: viewController),
            ),
            IconButton(
              icon: Icon(Icons.pause_circle_outline, color: Colors.amber.shade800),
              tooltip: "Ventas en espera",
              onPressed: () => openHoldSalesModal(context, viewController: viewController),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: const _Body(),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    return const TextFieldTapRegion(
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(4.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 64,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _HeaderSection(),
                    SizedBox(height: 8),
                    Expanded(
                      child: _ProductsSection(),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                flex: 35,
                child: _CartSection(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
