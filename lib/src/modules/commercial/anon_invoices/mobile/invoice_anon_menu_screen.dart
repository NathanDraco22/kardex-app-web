import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/cubits/shift/shift_cubit.dart';
import 'package:kardex_app_front/src/core/shift_guard.dart';
import 'package:kardex_app_front/src/tools/printers/print_manager.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/src/modules/commercial/anon_invoices/cubits/write_invoice_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/client_invoices/widgets/dialogs/payment_confirmation_dialog.dart';
import 'package:kardex_app_front/widgets/buttons/primary_menu_button.dart';
import 'package:kardex_app_front/widgets/dialogs/dialog_manager.dart';
import 'package:kardex_app_front/widgets/dialogs/fiscal/honduras_sar_buyer_dialog.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/invoice_viewer.dart';
import 'package:kardex_app_front/widgets/text_field_date_selector.dart';
import 'package:kardex_app_front/widgets/title_texfield.dart';

Future<void> showInvoiceAnonMenuScreen(
  BuildContext context,
  List<SaleItem> saleItems, {
  DiscountType? discountType,
  int discountValue = 0,
}) async {
  final writeCubit = context.read<WriteAnonInvoiceCubit>();

  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => BlocProvider.value(
        value: writeCubit,
        child: InvoiceClientMenuScreen(
          saleItems: saleItems,
          discountType: discountType,
          discountValue: discountValue,
        ),
      ),
    ),
  );
}

class ViewController extends ChangeNotifier {
  ViewController({
    required this.saleItems,
    this.discountType,
    this.discountValue = 0,
  }) {
    recalculateInvoiceTotals();
  }

  String description = '';
  final List<SaleItem> saleItems;
  final DiscountType? discountType;
  final int discountValue;

  InvoiceTotalsResult? _totals;

  List<SaleItem> get saleItemsWithTotals {
    final totals = _totals;
    if (totals == null) return saleItems;
    return [
      for (var index = 0; index < saleItems.length; index++)
        saleItems[index].copyWith(
          subTotal: totals.lines[index].subTotal,
          totalDiscount: totals.lines[index].totalDiscount,
          total: totals.lines[index].total,
        ),
    ];
  }

  int get totalCost => saleItemsWithTotals.fold<int>(0, (sum, item) => sum + item.lineCost);

  int get itemDiscounts => _totals?.itemDiscounts ?? 0;

  int get invoiceDiscountAmount => _totals?.invoiceDiscount ?? 0;

  int get totalAmount => _totals?.total ?? 0;

  void recalculateInvoiceTotals() {
    _totals = InvoiceTotalsPolicy.calculate(
      InvoiceTotalsInput.fromSaleItems(
        saleItems: saleItems,
        discountType: discountType,
        discountValue: discountValue,
        roundUp: InvoiceRounding.isEnabled,
      ),
    );
  }
}

class InvoiceClientMenuScreen extends StatelessWidget {
  const InvoiceClientMenuScreen({
    super.key,
    required this.saleItems,
    this.discountType,
    this.discountValue = 0,
  });

  final List<SaleItem> saleItems;
  final DiscountType? discountType;
  final int discountValue;

  @override
  Widget build(BuildContext context) {
    return _RootScaffold(
      saleItems,
      discountType: discountType,
      discountValue: discountValue,
    );
  }
}

class _RootScaffold extends StatelessWidget {
  const _RootScaffold(
    this.saleItems, {
    this.discountType,
    this.discountValue = 0,
  });

  final List<SaleItem> saleItems;
  final DiscountType? discountType;
  final int discountValue;

  @override
  Widget build(BuildContext context) {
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
          await showInvoiceViewerDialog(context, state.invoice);

          if (!context.mounted) return;
          Navigator.pop(context);
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text("Cliente")),
        body: _Body(
          saleItems,
          discountType: discountType,
          discountValue: discountValue,
        ),
      ),
    );
  }
}

class _Body extends StatefulWidget {
  const _Body(
    this.saleItems, {
    this.discountType,
    this.discountValue = 0,
  });

  final List<SaleItem> saleItems;
  final DiscountType? discountType;
  final int discountValue;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  late ViewController viewController;

  @override
  void initState() {
    viewController = ViewController(
      saleItems: widget.saleItems,
      discountType: widget.discountType,
      discountValue: widget.discountValue,
    );
    super.initState();
  }

  @override
  void dispose() {
    viewController.dispose();
    super.dispose();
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
                const Text(
                  "Factura De Productos sin Cliente",
                  textAlign: TextAlign.left,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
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
                            child: AbsorbPointer(
                              child: Opacity(
                                opacity: 0.3,
                                child: DropdownButtonFormField(
                                  onChanged: (value) {},
                                  key: const ValueKey('select_payment_type'),
                                  initialValue: PaymentType.cash,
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
                                  ],
                                ),
                              ),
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

                _SendButton(viewController: viewController, widget: widget),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.viewController,
    required this.widget,
  });

  final ViewController viewController;
  final _Body widget;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewController,
      builder: (context, _) {
        return PrimaryMenuButton(
          onPressed: () async {
            viewController.recalculateInvoiceTotals();
            final saleItems = viewController.saleItemsWithTotals;
            final trackingError = SaleTrackingPolicy.validateDocument(
              saleItems,
            );
            if (trackingError != null) {
              await DialogManager.showErrorDialog(context, trackingError);
              return;
            }

            if (!await ShiftGuard.ensureShiftReady(context)) return;
            if (!context.mounted) return;
            final totalCost = saleItems.fold<int>(
              0,
              (sum, item) => sum + item.lineCost,
            );
            final itemsDisc = viewController.itemDiscounts;
            final invDisc = viewController.invoiceDiscountAmount;
            final total = viewController.totalAmount;

            final authState = getIt<AuthCubit>().state;
            if (authState is! Authenticated) throw Exception("User or branch not found");
            final currentUser = authState.session.user;
            final currentBranch = authState.branch;

            CreateInvoice newInvoice = CreateInvoice(
              branchId: currentBranch.id,
              clientId: kSaleClientId,
              clientInfo: ClientInfo(name: "Sin Cliente", group: ""),
              description: viewController.description,
              docNumber: "",
              saleItems: saleItems,
              status: InvoiceStatus.paid,
              paymentType: PaymentType.cash,
              bankReference: "",
              discountType: widget.discountType,
              discountValue: widget.discountValue,
              itemDiscounts: itemsDisc,
              invoiceDiscount: invDisc,
              totalCost: totalCost,
              amountPaid: total,
              total: total,
              createdBy: UserInfo(
                id: currentUser.id,
                name: currentUser.username,
              ),
              shiftId: getIt.isRegistered<ShiftCubit>() ? getIt<ShiftCubit>().activeShiftId : null,
            );

            final totalToPay = projectFiscalTotalIfNeeded(
              items: newInvoice.saleItems,
              fallbackTotal: total,
              invoiceDiscount: newInvoice.invoiceDiscount,
            );
            final paymentResult = await showPaymentConfirmationDialog(
              context,
              totalToPay,
            );

            if (paymentResult == null) return;
            newInvoice = newInvoice.copyWithPaymentMethod(
              paymentResult.method,
              paymentResult.reference,
              bankAccountId: paymentResult.bankAccountId,
              paymentDetail: paymentResult.paymentDetail,
            );
            if (!context.mounted) return;
            final fiscalInvoice = await applyHondurasSarBuyerCaptureIfNeeded(
              context,
              newInvoice,
            );
            if (fiscalInvoice == null || !context.mounted) return;
            context.read<WriteAnonInvoiceCubit>().createNewAnonInvoice(
              fiscalInvoice,
            );
          },
          icon: const Icon(Icons.send),
          label: const Text("Facturar"),
        );
      },
    );
  }
}
