import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/tools/printers/print_manager.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/src/core/access_manager.dart';
import 'package:kardex_app_front/src/core/shift_guard.dart';
import 'package:kardex_app_front/src/modules/commercial/client_invoices/view_controller.dart';
import 'package:kardex_app_front/widgets/buttons/primary_menu_button.dart';
import 'package:kardex_app_front/widgets/client_selector_card.dart';
import 'package:kardex_app_front/widgets/dialogs/dialog_manager.dart';
import 'package:kardex_app_front/widgets/dialogs/fiscal/honduras_sar_buyer_dialog.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/invoice_viewer.dart';
import 'package:kardex_app_front/widgets/text_field_date_selector.dart';
import 'package:kardex_app_front/widgets/title_texfield.dart';

import '../cubit/write_invoice_cubit.dart';
import '../widgets/confirmation_send_modal.dart';
import '../widgets/dialogs/payment_confirmation_dialog.dart';

Future<void> showInvoiceClientMenuScreen(
  BuildContext context,
) async {
  final writeCubit = context.read<WriteInvoiceCubit>();
  final saleItems = writeCubit.viewController.createSaleItemFromCommercial();

  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => BlocProvider.value(
        value: writeCubit,
        child: InvoiceClientMenuScreen(
          saleItems: saleItems,
        ),
      ),
    ),
  );
}

class InvoiceClientMenuScreen extends StatelessWidget {
  const InvoiceClientMenuScreen({
    super.key,
    required this.saleItems,
  });

  final List<SaleItem> saleItems;

  @override
  Widget build(BuildContext context) {
    return _RootScaffold(saleItems);
  }
}

class _RootScaffold extends StatelessWidget {
  const _RootScaffold(this.saleItems);

  final List<SaleItem> saleItems;

  @override
  Widget build(BuildContext context) {
    return BlocListener<WriteInvoiceCubit, WriteInvoiceState>(
      listener: (context, state) async {
        if (state is WriteInvoiceInProgress) {
          LoadingDialogManager.showLoadingDialog(context);
        }
        if (state is WriteInvoiceError) {
          LoadingDialogManager.closeLoadingDialog(context);
          DialogManager.showErrorDialog(context, state.error);
        }

        if (state is WriteInvoiceSuccess) {
          LoadingDialogManager.closeLoadingDialog(context);
          final cubit = context.read<WriteInvoiceCubit>();
          String message = "Factura guardada con éxito";
          if (cubit.documentType == CommercialDocumentType.quote) {
            message = "Cotización guardada con éxito";
          } else if (cubit.isOrder) {
            message = "Orden de compra enviada con éxito";
          }
          await DialogManager.showInfoDialog(context, message);
          if (!context.mounted) return;
          if (state.createdInvoice != null) {
            final authState = getIt<AuthCubit>().state;
            if (authState is Authenticated) {
              await PrintManager.autoPrintIfEnabled(state.createdInvoice!, authState.branch);
            }
            if (!context.mounted) return;
            await showInvoiceViewerDialog(context, state.createdInvoice!);
          }

          if (!context.mounted) return;
          Navigator.pop(context);
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text("Cliente")),
        body: _Body(saleItems),
      ),
    );
  }
}

class _Body extends StatefulWidget {
  const _Body(this.saleItems);

  final List<SaleItem> saleItems;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  late ClientInvoiceViewController viewController;

  @override
  void initState() {
    viewController = context.read<WriteInvoiceCubit>().viewController;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          spacing: 8,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 170,
                  child: ClientSelectorCard(
                    initialClient: viewController.selectedClient,
                    onChange: (value) => viewController.selectedClient = value,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Flexible(
                      child: Column(
                        children: [
                          const Text("Tipo de Pago"),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 44,
                            child: ListenableBuilder(
                              listenable: viewController,
                              builder: (context, _) {
                                final selectedClient = viewController.selectedClient;
                                final canCredit = (selectedClient?.isCreditActive ?? false) &&
                                    AccessManager().hasCurrentCapability(
                                      RoleCapability.allowCreditInvoicing,
                                    );
                                final currentValue = (!canCredit &&
                                        viewController.selectedPaymentType == PaymentType.credit)
                                    ? PaymentType.cash
                                    : viewController.selectedPaymentType;

                                final dropdown = DropdownButtonFormField(
                                  key: ValueKey(selectedClient ?? 'select_payment_type'),
                                  initialValue: currentValue,
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                  items: [
                                    const DropdownMenuItem(
                                      value: PaymentType.cash,
                                      child: Text("Contado"),
                                    ),
                                    if (canCredit)
                                      const DropdownMenuItem(
                                        value: PaymentType.credit,
                                        child: Text("Credito"),
                                      ),
                                  ],
                                  onChanged: (value) {
                                    if (value != null) {
                                      viewController.selectedPaymentType = value;
                                    }
                                  },
                                );

                                if (viewController.selectedClient == null) {
                                  return AbsorbPointer(
                                    child: Opacity(
                                      opacity: 0.3,
                                      child: dropdown,
                                    ),
                                  );
                                }
                                return dropdown;
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(
                      width: 8,
                    ),

                    Flexible(
                      child: AbsorbPointer(
                        absorbing: true,
                        child: Column(
                          children: [
                            const Text("Fecha"),
                            const SizedBox(height: 6),
                            DateFieldSelector(
                              initDate: DateTime.now(),
                              onSelectedDate: (value) {},
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                TitleTextField(
                  title: "Observaciones",
                  maxLines: 2,
                  onChanged: (value) {
                    viewController.description = value;
                  },
                ),

                const SizedBox(height: 16),

                const _SendButton(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton();

  @override
  Widget build(BuildContext context) {
    final viewController = context.read<WriteInvoiceCubit>().viewController;
    return ListenableBuilder(
      listenable: viewController,
      builder: (context, _) {
        final cubit = context.read<WriteInvoiceCubit>();
        String label = "Enviar Orden de Compra";
        String dialogTitle = "Enviar Orden";
        String dialogSubtitle = "¿Desea enviar la orden de compra?";

        if (cubit.documentType == CommercialDocumentType.invoice) {
          label = "Crear Factura";
          dialogTitle = "Crear Factura";
          dialogSubtitle = "¿Desea crear la factura?";
        } else if (cubit.documentType == CommercialDocumentType.quote) {
          label = "Guardar Cotización";
          dialogTitle = "Guardar Cotización";
          dialogSubtitle = "¿Desea guardar la cotización?";
        }

        return PrimaryMenuButton(
          onPressed: viewController.selectedClient == null
              ? null
              : () async {
                  if (viewController.hasItemsWithZeroBaseQuantity) {
                    DialogManager.showErrorDialog(
                      context,
                      "No se puede facturar porque hay productos sin cantidad. Por favor, edita o elimina estos productos.",
                    );
                    return;
                  }
                  if (viewController.hasZeroPriceItems) {
                    DialogManager.showErrorDialog(
                      context,
                      "No se puede facturar porque hay productos con precio en 0. Por favor, edita o elimina estos productos.",
                    );
                    return;
                  }
                  if (!cubit.isOrder && !await ShiftGuard.ensureShiftReady(context)) {
                    return;
                  }
                  if (!context.mounted) return;
                  final createInvoice = viewController.generateCreateInvoice(context);

                  if (createInvoice == null) return;

                  if (!cubit.isOrder && viewController.selectedPaymentType == PaymentType.cash) {
                    final totalToPay = projectFiscalTotalIfNeeded(
                      items: createInvoice.saleItems,
                      fallbackTotal: createInvoice.total,
                      invoiceDiscount: createInvoice.invoiceDiscount,
                    );
                    final paymentResult = await showPaymentConfirmationDialog(
                      context,
                      totalToPay,
                    );
                    if (paymentResult == null) return;
                    final updatedInvoice = createInvoice.copyWithPaymentMethod(
                      paymentResult.method,
                      paymentResult.reference,
                      bankAccountId: paymentResult.bankAccountId,
                      paymentDetail: paymentResult.paymentDetail,
                    );

                    if (!context.mounted) return;
                    final fiscalInvoice =
                        await applyHondurasSarBuyerCaptureIfNeeded(
                      context,
                      updatedInvoice,
                    );
                    if (fiscalInvoice == null || !context.mounted) return;
                    context.read<WriteInvoiceCubit>().createNewInvoice(
                      fiscalInvoice,
                      viewController.selectedClient!,
                    );
                  } else {
                    final res = await showConfirmationSendBottomModal(
                      context,
                      title: dialogTitle,
                      subtitle: dialogSubtitle,
                      content: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            viewController.selectedClient!.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                            textAlign: TextAlign.center,
                          ),

                          Expanded(
                            child: ListView(
                              children: [
                                for (final item in createInvoice.saleItems)
                                  ListTile(
                                    title: Text(item.product.name),
                                    subtitle: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          item.formattedDisplayQuantity,
                                        ),
                                        Text(
                                          NumberFormatter.convertFromCentsToUnitsCurrency(
                                            item.displayUnitPrice,
                                          ).toString(),
                                        ),
                                        Text(
                                          NumberFormatter.convertToMoneyLike(
                                            item.totalDiscount,
                                          ).toString(),
                                        ),
                                        Text(
                                          NumberFormatter.convertToMoneyLike(item.total).toString(),
                                          style: TextStyle(color: Theme.of(context).colorScheme.primary),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const Divider(),
                          Text(
                            "Total: ${NumberFormatter.convertToMoneyLike(createInvoice.total)}",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    );

                    if (res != true) return;
                    if (!context.mounted) return;
                    final invoiceToSend = cubit.isOrder
                        ? createInvoice
                        : await applyHondurasSarBuyerCaptureIfNeeded(
                            context,
                            createInvoice,
                          );
                    if (invoiceToSend == null || !context.mounted) return;
                    context.read<WriteInvoiceCubit>().createNewInvoice(
                      invoiceToSend,
                      viewController.selectedClient!,
                    );
                  }
                },
          icon: const Icon(Icons.send),
          label: Text(label),
        );
      },
    );
  }
}
