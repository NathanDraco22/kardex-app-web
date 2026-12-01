import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/widgets/display_product_code.dart';
import 'package:kardex_app_front/widgets/dialogs/models/commercial_product_result.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';

/// Calcula la cantidad que debe guardarse en el carrito de la búsqueda rápida.
///
/// Devuelve `null` cuando el ítem no debe insertarse porque representaría una
/// cantidad base de cero (por ejemplo, `0.1` con factor 4) o porque no hay
/// stock disponible y `restrictStock` está activo.
double? resolveQuickItemQuantity({
  required double displayQuantity,
  required int conversionFactor,
  required bool restrictStock,
  required int availableStock,
  bool tracksInventory = true,
}) {
  if (displayQuantity <= 0) return null;

  final factor = conversionFactor > 0 ? conversionFactor : 1;
  var finalQuantity = displayQuantity;

  if (restrictStock && tracksInventory) {
    if (availableStock <= 0) return null;
    if ((displayQuantity * factor).round() > availableStock) {
      finalQuantity = availableStock / factor;
    }
  }

  if (finalQuantity <= 0) return null;
  if ((finalQuantity * factor).round() <= 0) return null;

  return finalQuantity;
}

Future<List<CommercialProductResult>?> showQuickCommercialProductSearchDelegate(
  BuildContext context, {
  bool restrictStock = true,
  int defaultPriceLevel = 1,
  String preferredUnitType = 'min',
  bool hasClientPricePreference = false,
}) async {
  return await Navigator.push<List<CommercialProductResult>?>(
    context,
    MaterialPageRoute(
      builder: (context) => QuickProductSearchDelegate(
        restrictStock: restrictStock,
        defaultPriceLevel: defaultPriceLevel,
        preferredUnitType: preferredUnitType,
        hasClientPricePreference: hasClientPricePreference,
      ),
    ),
  );
}

class QuickProductSearchDelegate extends StatefulWidget {
  const QuickProductSearchDelegate({
    super.key,
    this.restrictStock = true,
    this.defaultPriceLevel = 1,
    this.preferredUnitType = 'min',
    this.hasClientPricePreference = false,
    this.initialProducts = const [],
  });

  final bool restrictStock;
  final int defaultPriceLevel;
  final String preferredUnitType;
  final bool hasClientPricePreference;
  final List<ProductInDbInBranch> initialProducts;

  @override
  State<QuickProductSearchDelegate> createState() => _QuickProductSearchDelegateState();
}

class _QuickProductSearchDelegateState extends State<QuickProductSearchDelegate> {
  bool isSearching = false;

  late List<ProductInDbInBranch> products;

  final Map<String, CommercialProductResult> _cart = {};

  @override
  void initState() {
    super.initState();
    products = List.of(widget.initialProducts);
  }

  void _applyPriceCondition(CommercialProductResult item) {
    if (!getIt.isRegistered<AppSettingsCubit>()) return;
    final resolution = getIt<AppSettingsCubit>().policy.salePriceResolver.resolve(
      product: item.product,
      baseQuantity: item.baseQuantity,
      hasClientPricePreferenceOverride: widget.hasClientPricePreference,
      fallbackPriceLevel: widget.defaultPriceLevel,
      isManualOverride: item.isManualPriceOverride || item.selectedPriceLevel == 0,
      currentPriceLevel: item.selectedPriceLevel,
      currentPriceInCents: item.newPrice,
    );
    if (resolution.shouldApply) {
      item.applySalePriceResolution(resolution);
    }
  }

  void _incrementProduct(ProductInDbInBranch product) {
    setState(() {
      if (_cart.containsKey(product.id)) {
        _cart[product.id]!.quantity += 1;
        _applyPriceCondition(_cart[product.id]!);
      } else {
        final result = CommercialProductResult(
          product: product,
          defaultPriceLevel: widget.defaultPriceLevel,
          preferredUnitType: widget.preferredUnitType,
        );
        result.quantity = 1.0;
        _applyPriceCondition(result);
        _cart[product.id] = result;
      }
    });
  }

  void _decrementProduct(ProductInDbInBranch product) {
    setState(() {
      if (_cart.containsKey(product.id)) {
        if (_cart[product.id]!.quantity > 1) {
          _cart[product.id]!.quantity -= 1;
          _applyPriceCondition(_cart[product.id]!);
        } else {
          _cart.remove(product.id);
        }
      }
    });
  }

  double _getQuantity(ProductInDbInBranch product) {
    return _cart[product.id]?.quantity ?? 0.0;
  }

  double _setProductQuantity(ProductInDbInBranch product, double newQuantity) {
    final factor = _resolveDisplayFactor(product);
    final finalQuantity = resolveQuickItemQuantity(
      displayQuantity: newQuantity,
      conversionFactor: factor,
      restrictStock: widget.restrictStock,
      availableStock: product.account.availableStock,
      tracksInventory: product.tracksInventory,
    );

    setState(() {
      if (finalQuantity == null) {
        _cart.remove(product.id);
        return;
      }

      if (!_cart.containsKey(product.id)) {
        _cart[product.id] = CommercialProductResult(
          product: product,
          defaultPriceLevel: widget.defaultPriceLevel,
          preferredUnitType: widget.preferredUnitType,
        );
      }
      _cart[product.id]!.quantity = finalQuantity;
      _applyPriceCondition(_cart[product.id]!);
    });

    return finalQuantity ?? 0.0;
  }

  int _resolveDisplayFactor(ProductInDbInBranch product) {
    int index;
    if (widget.preferredUnitType == "max" && product.wholesaleUnitIndex > 0) {
      index = product.wholesaleUnitIndex;
    } else {
      index = product.defaultUnitIndex;
    }
    if (product.extraUnits.isEmpty || index > product.extraUnits.length || index == 0) return 1;
    return product.extraUnits[index - 1].conversionFactor;
  }

  @override
  Widget build(BuildContext context) {
    final cartItemsCount = _cart.length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: const Text("Búsqueda Rápida"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () async {
            if (_cart.isNotEmpty) {
              final result = await DialogManager.confirmActionDialog(
                context,
                "¿Estás seguro de que deseas salir sin guardar los cambios?",
              );
              if (!result) return;
            }
            if (!context.mounted) return;
            Navigator.pop(context);
          },
        ),
        actions: [
          if (_cart.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: PrimaryMenuButton(
                onPressed: () {
                  Navigator.pop(context, _cart.values.toList());
                },
                icon: const Icon(Icons.check),
                label: Text("Listo ($cartItemsCount)"),
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: Column(
            children: [
              Row(
                children: [
                  Flexible(
                    child: SearchFieldDebounced(
                      autoFocus: true,
                      onSearch: (value) async {
                        if (value.isEmpty) return;
                        isSearching = true;
                        setState(() {});
                        final branchId = getIt<AuthCubit>().currentBranchId;
                        products = await context.read<ProductsRepository>().searchProductInBranch(value, branchId);
                        isSearching = false;
                        setState(() {});
                      },
                    ),
                  ),
                ],
              ),
              if (isSearching) const LinearProgressIndicator(),
            ],
          ),
        ),
      ),
      body: ListView.separated(
        separatorBuilder: (context, index) => const Divider(
          height: 0.0,
          thickness: 1.0,
        ),
        itemCount: products.length,
        itemBuilder: (context, index) {
          final product = products[index];
          final quantity = _getQuantity(product);

          bool canIncrement = true;
          if (widget.restrictStock &&
              product.tracksInventory &&
              ((quantity + 1) * _resolveDisplayFactor(product)) > product.account.availableStock) {
            canIncrement = false;
          }

          return _ProductInBranchQuickResultRow(
            product: product,
            quantity: quantity,
            preferredUnitType: widget.preferredUnitType,
            defaultPriceLevel: widget.defaultPriceLevel,
            color: quantity > 0 ? Colors.amber.shade50 : Colors.white,
            onIncrement: canIncrement ? () => _incrementProduct(product) : null,
            onDecrement: quantity > 0 ? () => _decrementProduct(product) : null,
            onQuantityChanged: (newQuantity) => _setProductQuantity(product, newQuantity),
          );
        },
      ),
    );
  }
}

class _ProductInBranchQuickResultRow extends StatefulWidget {
  const _ProductInBranchQuickResultRow({
    required this.product,
    required this.quantity,
    this.onIncrement,
    this.onDecrement,
    this.onQuantityChanged,
    this.preferredUnitType = 'min',
    this.defaultPriceLevel = 1,
    this.color,
  });

  final ProductInDbInBranch product;
  final double quantity;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;
  final double Function(double)? onQuantityChanged;
  final String preferredUnitType;
  final int defaultPriceLevel;
  final Color? color;

  @override
  State<_ProductInBranchQuickResultRow> createState() => _ProductInBranchQuickResultRowState();
}

class _ProductInBranchQuickResultRowState extends State<_ProductInBranchQuickResultRow> {
  late final TextEditingController _controller;

  int get _resolvedUnitIndex {
    if (widget.preferredUnitType == "max" && widget.product.wholesaleUnitIndex > 0) {
      return widget.product.wholesaleUnitIndex;
    }
    return widget.product.defaultUnitIndex;
  }

  String get _displayUnitName {
    if (_resolvedUnitIndex == 0 || widget.product.extraUnits.isEmpty) return widget.product.unitName;
    final idx = _resolvedUnitIndex - 1;
    if (idx >= 0 && idx < widget.product.extraUnits.length) return widget.product.extraUnits[idx].name;
    return widget.product.unitName;
  }

  int get _displayConversionFactor {
    if (_resolvedUnitIndex == 0 || widget.product.extraUnits.isEmpty) return 1;
    final idx = _resolvedUnitIndex - 1;
    if (idx >= 0 && idx < widget.product.extraUnits.length) return widget.product.extraUnits[idx].conversionFactor;
    return 1;
  }

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.quantity == 0 ? "" : UnitConversionTool.formatQuantity(widget.quantity),
    );
  }

  @override
  void didUpdateWidget(covariant _ProductInBranchQuickResultRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quantity != widget.quantity) {
      final currentParsed = double.tryParse(_controller.text.replaceAll(',', '.')) ?? 0.0;
      if (currentParsed != widget.quantity) {
        _setControllerQuantity(widget.quantity);
      }
    }
  }

  void _setControllerQuantity(double quantity) {
    final text = quantity == 0 ? "" : UnitConversionTool.formatQuantity(quantity);
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int get _displayPrice {
    switch (widget.defaultPriceLevel) {
      case 2:
        return widget.product.saleProfile.salePrice2;
      case 3:
        return widget.product.saleProfile.salePrice3;
      case 4:
        return widget.product.saleProfile.salePrice4;
      default:
        return widget.product.saleProfile.salePrice;
    }
  }

  @override
  Widget build(BuildContext context) {
    int value = UnitConversionTool.toDisplayPriceOrCost(
      _displayPrice,
      _displayConversionFactor,
      priceUnitFactor: widget.product.priceUnitFactor,
    );
    String valueToDisplay = NumberFormatter.convertToMoneyLike(value);
    final canUseDecimals = _displayConversionFactor > 1;
    final stockDisplay = UnitDisplayFormatter.formatUnitQuantity(
      baseQuantity: widget.product.account.availableStock,
      conversionFactor: _displayConversionFactor,
      selectedUnitName: _displayUnitName,
      standardUnitName: widget.product.defaultUnitName,
      standardUnitFactor: widget.product.defaultUnitFactor,
    );

    return DecoratedBox(
      decoration: BoxDecoration(color: widget.color),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ImageViewerWidget(
                  imageUrls: widget.product.image.isNotEmpty ? [widget.product.image] : [],
                  width: 50,
                  height: 50,
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DisplayProductCode(product: widget.product),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              widget.product.brandName,
                              style: const TextStyle(fontSize: 14, color: Colors.grey),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Text(
                            " - ",
                            style: TextStyle(fontSize: 14, color: Colors.grey),
                          ),
                          UnitDisplayer(
                            unitName: _displayUnitName,
                            conversionFactor: _displayConversionFactor,
                            style: const TextStyle(fontSize: 14, color: Colors.grey),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        valueToDisplay,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (!widget.product.tracksInventory)
                        ProductTypeBadge(
                          productType: widget.product.productType,
                          compact: true,
                        )
                      else
                        Text(
                          "Stock: ${stockDisplay.quantityText} ${stockDisplay.unitName}",
                          style: TextStyle(
                            fontSize: 13,
                            color: widget.product.account.availableStock > 0 ? Colors.green.shade700 : Colors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Controles del Carrito + y - más grandes
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: widget.onDecrement,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade100,
                      disabledForegroundColor: Colors.grey.shade400,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    child: const Icon(Icons.remove, size: 18),
                  ),
                ),
                SizedBox(
                  width: 140,
                  height: 60,
                  child: Center(
                    child: TextField(
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.all(12),
                      ),
                      controller: _controller,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      inputFormatters: canUseDecimals
                          ? [DecimalQuantityTextInputFormatter(maxDecimalDigits: 3)]
                          : [FilteringTextInputFormatter.digitsOnly],
                      keyboardType: canUseDecimals
                          ? const TextInputType.numberWithOptions(decimal: true)
                          : TextInputType.number,
                      onChanged: (val) {
                        final parsed = double.tryParse(val.replaceAll(',', '.')) ?? 0.0;
                        final effectiveQuantity = widget.onQuantityChanged?.call(parsed);
                        if (effectiveQuantity != null && effectiveQuantity != parsed) {
                          _setControllerQuantity(effectiveQuantity);
                        }
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: FilledButton(
                    onPressed: widget.onIncrement,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    child: const Icon(Icons.add, size: 20),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
