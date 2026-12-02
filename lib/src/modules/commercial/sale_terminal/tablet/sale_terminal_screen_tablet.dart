import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/cubit/read_terminal_product_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/cubit/write_terminal_invoice_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/sale_completion.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/shared_actions.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/view_controller.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/widgets/terminal_cart_item_tile.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/widgets/terminal_client_bar.dart';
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

class SaleTerminalScreenTablet extends StatelessWidget {
  const SaleTerminalScreenTablet({
    super.key,
    required this.viewController,
  });

  final SaleTerminalViewController viewController;

  @override
  Widget build(BuildContext context) {
    viewController.autoFocusSearch = false;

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
      child: SaleTerminalTabletMediator(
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
    final viewController = SaleTerminalTabletMediator.of(context).viewController;
    final showCashDrawerButton = context.watch<AppSettingsCubit>().policy.useCashDrawerButton;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await handleTerminalExit(context, viewController: viewController);
      },
      child: Scaffold(
        onEndDrawerChanged: (isOpen) {
          if (isOpen) {
            FocusManager.instance.primaryFocus?.unfocus();
            SystemChannels.textInput.invokeMethod('TextInput.hide');
          }
        },
        appBar: AppBar(
          leading: BackButton(
            onPressed: () => handleTerminalExit(context, viewController: viewController),
          ),
          title: const Text("Terminal de Venta"),
          actions: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: ShiftStatusButton(compact: true),
            ),
            if (showCashDrawerButton)
              IconButton(
                icon: const Icon(Icons.point_of_sale_outlined),
                tooltip: "Abrir caja",
                onPressed: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  SystemChannels.textInput.invokeMethod('TextInput.hide');
                  openCashDrawerFromTerminal(
                    context,
                    viewController: viewController,
                  );
                },
              ),
            ShiftCashMovementsIconButton(
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();
                SystemChannels.textInput.invokeMethod('TextInput.hide');
                openShiftCashMovementsModal(context);
              },
            ),
            Gate(
              filters: const [CashMovementsGateFilter()],
              child: IconButton(
                icon: const Icon(Icons.badge_outlined),
                tooltip: "Arqueo y Resultados por Usuario",
                onPressed: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  SystemChannels.textInput.invokeMethod('TextInput.hide');
                  openUserOperationsResults(context);
                },
              ),
            ),
            IconButton(
              icon: const Icon(Icons.account_balance_wallet_outlined),
              tooltip: "Cuentas por cobrar",
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();
                SystemChannels.textInput.invokeMethod('TextInput.hide');
                openPendingClientsModal(context);
              },
            ),
            IconButton(
              icon: const Icon(Icons.receipt_long_outlined),
              tooltip: "Últimas facturas",
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();
                SystemChannels.textInput.invokeMethod('TextInput.hide');
                openRecentInvoicesModal(context);
              },
            ),
            IconButton(
              icon: Icon(Icons.pause_circle_outline, color: Colors.amber.shade800),
              tooltip: "Ventas en espera",
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();
                SystemChannels.textInput.invokeMethod('TextInput.hide');
                openHoldSalesModal(context, viewController: viewController);
              },
            ),
            Builder(
              builder: (scaffoldContext) {
                return ListenableBuilder(
                  listenable: viewController,
                  builder: (context, _) {
                    final count = viewController.totalQuantity;
                    return Badge(
                      isLabelVisible: count > 0,
                      label: Text('$count'),
                      offset: const Offset(-4, 12),
                      child: Center(
                        child: IconButton(
                          icon: const Icon(Icons.shopping_cart_outlined),
                          tooltip: "Ver Carrito",
                          onPressed: () {
                            FocusManager.instance.primaryFocus?.unfocus();
                            SystemChannels.textInput.invokeMethod('TextInput.hide');
                            Scaffold.of(scaffoldContext).openEndDrawer();
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            const SizedBox(width: 8),
          ],
        ),
        endDrawer: const Drawer(
          width: 440,
          child: _TabletCartSection(),
        ),
        floatingActionButton: Builder(
          builder: (scaffoldContext) {
            return ListenableBuilder(
              listenable: viewController,
              builder: (context, _) {
                if (viewController.items.isEmpty) return const SizedBox.shrink();
                final totalQty = viewController.totalQuantity;
                final totalAmount = NumberFormatter.convertToMoneyLike(viewController.totalAmount);
                return FloatingActionButton.extended(
                  backgroundColor: Colors.green.shade700,
                  foregroundColor: Colors.white,
                  elevation: 6,
                  onPressed: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    SystemChannels.textInput.invokeMethod('TextInput.hide');
                    Scaffold.of(scaffoldContext).openEndDrawer();
                  },
                  icon: const Icon(Icons.shopping_cart),
                  label: Text(
                    "$totalQty items • $totalAmount",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                );
              },
            );
          },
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
    return BlocListener<WriteTerminalInvoiceCubit, WriteTerminalInvoiceState>(
      listener: (context, state) {
        if (state is WriteTerminalInvoiceSuccess) {
          final rootScaffold = Scaffold.maybeOf(context);
          if (rootScaffold != null && rootScaffold.isEndDrawerOpen) {
            rootScaffold.closeEndDrawer();
          }
        }
      },
      child: const TextFieldTapRegion(
        child: Padding(
          padding: EdgeInsets.all(6.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 160,
                child: _TabletHeaderSection(),
              ),
              SizedBox(height: 6),
              Expanded(
                child: _TabletProductsSection(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
