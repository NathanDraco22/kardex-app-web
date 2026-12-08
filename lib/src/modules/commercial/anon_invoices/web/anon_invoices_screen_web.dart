import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/widgets/buttons/elevated_ctrl_button.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/src/modules/commercial/anon_invoices/cubits/write_invoice_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/anon_invoices/web/widgets/anon_invoice_table.dart';
import 'package:kardex_app_front/src/modules/commercial/client_invoices/widgets/dialogs/payment_confirmation_dialog.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/cubits/shift/shift_cubit.dart';
import 'package:kardex_app_front/src/core/shift_guard.dart';
import 'package:kardex_app_front/src/tools/printers/print_manager.dart';
import 'package:kardex_app_front/widgets/dialogs/fiscal/honduras_sar_buyer_dialog.dart';
import 'package:kardex_app_front/widgets/dialogs/global_stock_search_modal.dart';
import 'package:kardex_app_front/widgets/widgets.dart';

import '../view_controller.dart';
import 'mediator.dart';

part 'sections/content_section.dart';
part 'sections/header_section.dart';

class AnonInvoicesScreenWeb extends StatefulWidget {
  const AnonInvoicesScreenWeb({super.key});

  @override
  State<AnonInvoicesScreenWeb> createState() => _AnonInvoicesScreenWebState();
}

class _AnonInvoicesScreenWebState extends State<AnonInvoicesScreenWeb> {
  bool rebuild = false;
  late AnonInvoiceViewController viewController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    viewController = context.read<WriteAnonInvoiceCubit>().viewController;
  }

  @override
  Widget build(BuildContext context) {
    if (rebuild) {
      rebuild = false;
      context.read<WriteAnonInvoiceCubit>().viewController.clear();
      Future(() => setState(() {}));
      return const EmptyScaffold();
    }

    return BlocListener<WriteAnonInvoiceCubit, WriteAnonInvoiceState>(
      listener: (context, state) async {
        if (state is WriteAnonInvoiceInProgress) {
          LoadingDialogManager.showLoadingDialog(context);
        }

        if (state is WriteAnonInvoiceError) {
          LoadingDialogManager.closeLoadingDialog(context);
          DialogManager.showErrorDialog(context, state.error);
        }

        if (state is WriteAnonInvoiceSuccess) {
          LoadingDialogManager.closeLoadingDialog(context);
          String message = "Factura guardada con éxito";
          await DialogManager.showInfoDialog(context, message);
          final authState = getIt<AuthCubit>().state;
          if (authState is Authenticated) {
            await PrintManager.autoPrintIfEnabled(state.invoice, authState.branch);
          }
          if (!context.mounted) return;
          viewController.clear();
          rebuild = true;
          setState(() {});
        }
      },
      child: AnonInvoiceWebMediator(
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
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(
          LogicalKeyboardKey.keyG,
          control: true,
        ): () =>
            saveAnonInvoiceAction(context),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            leading: BackButton(
              onPressed: () async {
                if (AnonInvoiceWebMediator.of(context).viewController.items.isNotEmpty) {
                  final res = await DialogManager.confirmActionDialog(context, "Deseas salir sin guardar?");
                  if (res != true) {
                    return;
                  }
                }

                if (!context.mounted) return;
                Navigator.pop(context);
              },
            ),
            title: const Text("Facturacion de Productos"),
          ),
          body: const _Body(),
          bottomNavigationBar: const _AnonBottomAppBar(),
        ),
      ),
    );
  }
}

class _AnonBottomAppBar extends StatelessWidget {
  const _AnonBottomAppBar();

  @override
  Widget build(BuildContext context) {
    final viewController = AnonInvoiceWebMediator.of(context).viewController;

    return BottomAppBar(
      height: 50,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: ListenableBuilder(
          listenable: viewController,
          builder: (context, _) {
            final total = viewController.totalAmount;
            final formattedTotal = NumberFormatter.convertToMoneyLike(total);
            return Row(
              children: [
                const Spacer(
                  flex: 2,
                ),
                InvoiceDiscountActionChip(
                  itemsNetTotal: viewController.itemsNetTotal,
                  discountType: viewController.invoiceDiscountType,
                  discountValue: viewController.invoiceDiscountValue,
                  invoiceDiscountAmount: viewController.invoiceDiscountAmount,
                  onDiscountChanged: viewController.setInvoiceDiscount,
                  onClearDiscount: viewController.clearInvoiceDiscount,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Row(
                    spacing: 16,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        "Total:",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formattedTotal,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(4.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 160,
              child: _HeaderSection(),
            ),
            SizedBox(height: 8),
            Flexible(
              fit: FlexFit.tight,
              child: _ContentSection(),
            ),
          ],
        ),
      ),
    );
  }
}
