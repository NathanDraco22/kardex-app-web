import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/modules/commercial/anon_invoices/cubits/write_invoice_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/anon_invoices/mobile/invoice_anon_menu_screen.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/commercial/commercial_product_modal.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/commercial/search_product_commercial_delegate.dart';
import 'package:kardex_app_front/widgets/widgets.dart';

import '../../client_invoices/widgets/product_invoice_card.dart';
import '../view_controller.dart';
import 'mediator.dart';
import 'package:kardex_app_front/src/tools/row_color_tool.dart';

class AnonInvoicesScreenMobile extends StatefulWidget {
  const AnonInvoicesScreenMobile({super.key});

  @override
  State<AnonInvoicesScreenMobile> createState() => _AnonInvoicesScreenMobileState();
}

class _AnonInvoicesScreenMobileState extends State<AnonInvoicesScreenMobile> {
  late AnonInvoiceViewController viewController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    viewController = context.read<WriteAnonInvoiceCubit>().viewController;
  }

  @override
  Widget build(BuildContext context) {
    return AnonInvoiceMobileMediator(
      viewController: viewController,
      child: const _RootScaffold(),
    );
  }
}

class _RootScaffold extends StatelessWidget {
  const _RootScaffold();

  @override
  Widget build(BuildContext context) {
    final mediator = AnonInvoiceMobileMediator.of(context);
    final viewController = mediator.viewController;
    return Scaffold(
      floatingActionButton: Visibility(
        visible: MediaQuery.viewInsetsOf(context).bottom == 0.0,
        child: FloatingActionButton.extended(
          onPressed: () async {
            final results = await showCommercialProductsSearchDelegate(context);
            if (results == null || results.isEmpty) return;

            for (final res in results) {
              final trackingError = viewController.validateTracking(res);
              if (trackingError != null) {
                if (!context.mounted) return;
                await DialogManager.showErrorDialog(context, trackingError);
                return;
              }

              viewController.addItemIfNotExists(res);
            }
          },
          label: const Text("Agregar Producto"),
          icon: const Icon(Icons.add),
        ),
      ),
      appBar: AppBar(
        title: const Text("Facturacion de Productos"),
        leading: IconButton(
          onPressed: () async {
            if (mediator.viewController.items.isNotEmpty) {
              final res = await DialogManager.confirmActionDialog(context, "Deseas salir sin guardar?");
              if (res != true) return;
            }
            if (!context.mounted) return;
            Navigator.pop(context);
          },
          icon: const Icon(Icons.arrow_back),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: ListenableBuilder(
            listenable: viewController,
            builder: (context, _) {
              final isEmptyItems = viewController.items.isEmpty;

              return Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TertiaryMenuButton(
                    foregroundColor: Colors.white,
                    onPressed: isEmptyItems
                        ? null
                        : () async {
                            final saleItems = viewController.createSaleItemFromCommercial();
                            await showInvoiceAnonMenuScreen(
                              context,
                              saleItems,
                              discountType: viewController.invoiceDiscountType,
                              discountValue: viewController.invoiceDiscountValue,
                            );
                          },
                    label: const Text("Facturar"),
                    icon: const Icon(
                      Icons.save,
                      color: Colors.white,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
      body: const _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final mediator = AnonInvoiceMobileMediator.of(context);
    final viewController = mediator.viewController;

    return Center(
      child: Column(
        spacing: 8,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: ListenableBuilder(
                listenable: viewController,
                builder: (context, _) {
                  final formattedTotal = NumberFormatter.convertToMoneyLike(viewController.totalAmount);
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text.rich(
                            TextSpan(
                              children: [
                                const TextSpan(
                                  text: 'Productos: ',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey,
                                    fontSize: 16,
                                  ),
                                ),
                                TextSpan(
                                  text: viewController.totalItems.toString(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text.rich(
                            TextSpan(
                              children: [
                                const TextSpan(
                                  text: 'Total: ',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey,
                                    fontSize: 16,
                                  ),
                                ),
                                TextSpan(
                                  text: formattedTotal,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: Colors.green.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: InvoiceDiscountActionChip(
                          itemsNetTotal: viewController.itemsNetTotal,
                          discountType: viewController.invoiceDiscountType,
                          discountValue: viewController.invoiceDiscountValue,
                          invoiceDiscountAmount: viewController.invoiceDiscountAmount,
                          onDiscountChanged: viewController.setInvoiceDiscount,
                          onClearDiscount: viewController.clearInvoiceDiscount,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          Expanded(
            child: Card(
              child: ListenableBuilder(
                listenable: viewController,
                builder: (context, _) {
                  return ListView.separated(
                    itemCount: viewController.items.length,
                    padding: const EdgeInsets.only(
                      bottom: 96.0,
                      top: 16,
                      left: 8,
                      right: 8,
                    ),
                    separatorBuilder: (context, index) => const SizedBox(
                      height: 4,
                    ),
                    itemBuilder: (context, index) {
                      final tileColor = RowColorTool.getRowColor(index);

                      final currentCommercial = viewController.items[index];

                      return ProductInvoiceCard(
                        tileColor: tileColor,
                        item: currentCommercial,
                        percentDiscount: currentCommercial.selectedDiscount?.percentValue ?? 0,
                        onRemove: () => viewController.removeItem(currentCommercial),
                        onEdit: () async {
                          final res = await showCommercialProductModal(
                            context,
                            product: currentCommercial.product,
                            commercialProductResult: currentCommercial,
                          );
                          if (!context.mounted) return;
                          if (res == null) return;
                          if (res.product.tracksInventory &&
                              (res.product.account.availableStock == 0 ||
                                  res.product.account.availableStock < (res.quantity * res.conversionFactor))) {
                            DialogManager.showInfoDialog(
                              context,
                              "No hay stock disponible",
                            );
                            return;
                          }
                          final trackingError = viewController.validateTracking(
                            res,
                            ignore: currentCommercial,
                          );
                          if (trackingError != null) {
                            if (!context.mounted) return;
                            await DialogManager.showErrorDialog(
                              context,
                              trackingError,
                            );
                            return;
                          }
                          viewController.updateItem(
                            currentCommercial,
                            res,
                          );
                        },
                        onChange: () async {
                          final res = await showCommercialProductSearchDelegate(context);
                          if (res == null) return;
                          final trackingError = viewController.validateTracking(
                            res,
                            ignore: currentCommercial,
                          );
                          if (trackingError != null) {
                            if (!context.mounted) return;
                            await DialogManager.showErrorDialog(
                              context,
                              trackingError,
                            );
                            return;
                          }
                          viewController.updateItem(
                            currentCommercial,
                            res,
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
