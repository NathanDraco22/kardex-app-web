import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/widgets/buttons/elevated_ctrl_button.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/widgets/display_product_code.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/commercial/commercial_product_dialog.dart';
import 'package:kardex_app_front/widgets/dialogs/models/commercial_product_result.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/commercial/search_product_commercial_dialog.dart';

import '../web/mediator.dart';
import 'more_action_row_button.dart';

import '../view_controller.dart';
import 'package:kardex_app_front/src/tools/row_color_tool.dart';

class ClientInvoiceTable extends StatefulWidget {
  const ClientInvoiceTable({
    super.key,
    required this.controller,
    required this.restrictStock,
  });

  final ClientInvoiceViewController controller;
  final bool restrictStock;

  @override
  State<ClientInvoiceTable> createState() => _ClientInvoiceTableState();
}

class _ClientInvoiceTableState extends State<ClientInvoiceTable> {
  ScrollController scrollController = ScrollController();
  bool? _isAscending;
  bool _isSortingInternal = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChange);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChange);
    scrollController.dispose();
    super.dispose();
  }

  void _onControllerChange() {
    if (!_isSortingInternal) {
      setState(() {
        _isAscending = null;
      });
    }
  }

  void _toggleSort() {
    final nextAscending = !(_isAscending ?? false);

    _isSortingInternal = true;
    widget.controller.items.sort((a, b) {
      final nameA = a.product.name.toLowerCase();
      final nameB = b.product.name.toLowerCase();
      return nextAscending ? nameA.compareTo(nameB) : nameB.compareTo(nameA);
    });

    setState(() {
      _isAscending = nextAscending;
    });

    widget.controller.refresh();
    _isSortingInternal = false;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 8),
        Row(
          children: [
            Flexible(
              flex: 3,
              fit: FlexFit.tight,
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("Producto", style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(width: 4),
                    SizedBox(
                      width: 40,
                      child: IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        tooltip: _isAscending == null
                            ? "Ordenar productos (A-Z)"
                            : _isAscending!
                            ? "Ordenar Z-A"
                            : "Ordenar A-Z",
                        icon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.sort_by_alpha, size: 16),
                            if (_isAscending != null)
                              Icon(
                                _isAscending! ? Icons.arrow_downward : Icons.arrow_upward,
                                size: 11,
                              ),
                          ],
                        ),
                        onPressed: _toggleSort,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const Flexible(
              fit: FlexFit.tight,
              child: Center(
                child: Text(
                  "Cantidad",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const Flexible(
              fit: FlexFit.tight,
              child: Center(
                child: Text(
                  "Precio Unitario",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),

            const Flexible(
              fit: FlexFit.tight,
              child: Center(
                child: Text(
                  "SubTotal",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const Flexible(
              fit: FlexFit.tight,
              child: Center(
                child: Text(
                  "Descuento",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),

            const Flexible(
              fit: FlexFit.tight,
              child: Center(
                child: Text(
                  "IVA",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),

            const Flexible(
              fit: FlexFit.tight,
              child: Center(
                child: Text(
                  "Total",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
        const Divider(
          thickness: 2,
        ),

        Expanded(
          child: ListenableBuilder(
            listenable: widget.controller,
            builder: (context, _) {
              return ListView(
                controller: scrollController,
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  ..._buildRow(context, widget.controller),
                  const Divider(
                    height: 0.0,
                  ),
                  const SizedBox(height: 8),

                  Row(
                    children: [
                      const SizedBox(width: 32),
                      ElevatedCtrlButton(
                        icon: Icons.add,
                        label: "Agregar Producto",
                        hotKey: "1",
                        onPressed: () async {
                          final results =
                              await showSearchProductsCommercialDialog(
                                context,
                                defaultPriceLevel:
                                    widget.controller.selectedPriceLevel,
                                preferredUnitType: widget.controller.isWholesale
                                    ? 'max'
                                    : 'min',
                                restrictStock: widget.restrictStock,
                                hasClientPricePreference:
                                    widget.controller.hasClientPricePreference,
                              );

                          if (results == null || results.isEmpty) return;
                          final allowNegativeStock = getIt<AppSettingsCubit>()
                              .policy
                              .allowNegativeStock;
                          var addedAny = false;
                          for (final res in results) {
                            if (res.quantity <= 0) continue;
                            if (widget.restrictStock &&
                                !allowNegativeStock &&
                                res.product.tracksInventory &&
                                (res.baseQuantity >
                                        res.product.account.availableStock ||
                                    res.product.account.availableStock == 0)) {
                              if (!context.mounted) return;
                              await DialogManager.showErrorDialog(
                                context,
                                "No se puede agregar mas de ${res.product.account.availableStock} unidades (${res.product.name})",
                              );
                              if (!context.mounted) return;
                              continue;
                            }

                            final trackingError = widget.controller
                                .validateTracking(res);
                            if (trackingError != null) {
                              if (!context.mounted) return;
                              await DialogManager.showErrorDialog(
                                context,
                                trackingError,
                              );
                              if (!context.mounted) return;
                              continue;
                            }

                            widget.controller.addItem(res);
                            addedAny = true;
                          }
                          if (!addedAny || !context.mounted) return;
                          ClientInvoiceWebMediator.of(context)
                              .viewController
                              .refresh();
                        },
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Iterable<Widget> _buildRow(BuildContext context, ClientInvoiceViewController controller) sync* {
    for (var i = 0; i < controller.items.length; i++) {
      final currentItem = controller.items[i];
      final isZeroPrice = currentItem.newPrice <= 0;
      final color = isZeroPrice ? Colors.red.shade200 : RowColorTool.getRowColor(i);
      yield InvoiceTableRow(
        key: ValueKey(currentItem),
        color: color,
        item: currentItem,
        onRemove: (item) => controller.removeItem(item),
        onChange: (item) async {
          final res = await showSearchProductCommercialDialog(
            context,
            product: item.product,
            defaultPriceLevel: widget.controller.selectedPriceLevel,
            preferredUnitType: widget.controller.isWholesale ? 'max' : 'min',
            restrictStock: widget.restrictStock,
            hasClientPricePreference: widget.controller.hasClientPricePreference,
          );
          if (res == null) return;
          if (widget.restrictStock &&
              res.product.tracksInventory &&
              (res.baseQuantity > res.product.account.availableStock || res.product.account.availableStock == 0)) {
            if (!context.mounted) return;
            await DialogManager.showErrorDialog(
              context,
              "No se puede agregar mas de ${res.product.account.availableStock} unidades",
            );
            return;
          }
          if (res.quantity <= 0) return;
          final trackingError = controller.validateTracking(res, ignore: item);
          if (trackingError != null) {
            if (!context.mounted) return;
            await DialogManager.showErrorDialog(context, trackingError);
            return;
          }
          controller.updateItem(item, res);
        },
        onEdit: (item) async {
          final res = await showCommercialProductDialog(
            context,
            product: item.product,
            commercialProductResult: item,
            defaultPriceLevel: widget.controller.selectedPriceLevel,
            restrictStock: widget.restrictStock,
            hasClientPricePreference: widget.controller.hasClientPricePreference,
          );
          if (res == null) return;
          if (widget.restrictStock &&
              res.product.tracksInventory &&
              (res.baseQuantity > res.product.account.availableStock || res.product.account.availableStock == 0)) {
            if (!context.mounted) return;
            await DialogManager.showErrorDialog(
              context,
              "No se puede agregar mas de ${res.product.account.availableStock} unidades",
            );
            return;
          }
          if (res.quantity <= 0) return;
          final trackingError = controller.validateTracking(res, ignore: item);
          if (trackingError != null) {
            if (!context.mounted) return;
            await DialogManager.showErrorDialog(context, trackingError);
            return;
          }
          controller.updateItem(item, res);
        },
      );
    }
  }
}

class InvoiceTableRow extends StatelessWidget {
  const InvoiceTableRow({
    super.key,
    required this.color,
    required this.item,
    required this.onRemove,
    required this.onEdit,
    required this.onChange,
  });

  final Color color;

  final CommercialProductResult item;

  final void Function(CommercialProductResult item) onRemove;
  final void Function(CommercialProductResult item) onEdit;
  final void Function(CommercialProductResult item) onChange;

  @override
  Widget build(BuildContext context) {
    final product = item.product;
    final price = NumberFormatter.convertToMoneyLike(
      UnitConversionTool.toDisplayPriceOrCost(
        product.saleProfile.salePrice,
        item.conversionFactor,
        priceUnitFactor: product.priceUnitFactor,
      ),
    );
    final edittedPrice = NumberFormatter.convertToMoneyLike(
      UnitConversionTool.toDisplayPriceOrCost(
        item.newPrice,
        item.conversionFactor,
        priceUnitFactor: product.priceUnitFactor,
      ),
    );
    final subTotal = NumberFormatter.convertToMoneyLike(item.subTotal);
    final totalDiscount = NumberFormatter.convertToMoneyLike(item.totalDiscount);
    final percenValue = item.discountPercent;
    final total = NumberFormatter.convertToMoneyLike(item.total);
    return Material(
      color: Colors.transparent,
      child: Ink(
        color: color,
        padding: const EdgeInsets.all(8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              flex: 3,
              child: Row(
                children: [
                  MoreActionInvoiceRowButton(
                    popUpItems: [
                      PopupMenuItem(
                        child: const Text("Cambiar"),
                        onTap: () => onChange(item),
                      ),
                      PopupMenuItem(
                        child: const Text("Editar"),
                        onTap: () => onEdit(item),
                      ),
                      PopupMenuItem(
                        child: const Text("Eliminar"),
                        onTap: () => onRemove(item),
                      ),
                    ],
                  ),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DisplayProductCode(product: product),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                product.brandName,
                                textAlign: TextAlign.left,
                              ),
                            ),
                            Expanded(
                              child: UnitDisplayer(
                                unitName: item.selectedUnitName,
                                conversionFactor: item.conversionFactor,
                                fallbackUnitName: product.unitName,
                                textAlign: TextAlign.left,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Flexible(
              fit: FlexFit.tight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(item.formattedQuantity),
                ],
              ),
            ),
            Flexible(
              fit: FlexFit.tight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    price,
                    style: TextStyle(
                      decoration: price != edittedPrice ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  Text(
                    edittedPrice,
                    style: TextStyle(
                      fontWeight: price != edittedPrice ? FontWeight.bold : null,
                    ),
                  ),
                ],
              ),
            ),

            Flexible(
              fit: FlexFit.tight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(subTotal),
                ],
              ),
            ),
            Flexible(
              fit: FlexFit.tight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(totalDiscount),
                  Text("($percenValue%)"),
                ],
              ),
            ),

            const Flexible(
              fit: FlexFit.tight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text("0"),
                  Text("(0%)"),
                ],
              ),
            ),
            Flexible(
              fit: FlexFit.tight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(total),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
