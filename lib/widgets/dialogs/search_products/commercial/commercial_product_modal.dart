import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/core/access_manager.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/widgets/dialogs/models/commercial_product_result.dart';
import '../widgets/commercial_product_unit_selector.dart';
import '../widgets/price_level_dropdown_selector.dart';
import '../widgets/product_discount_controls.dart';
import '../widgets/product_header_info.dart';
import '../widgets/product_sale_tracking_fields.dart';
import 'package:kardex_app_front/widgets/title_label.dart';
import 'package:kardex_app_front/widgets/widgets.dart';

Future<CommercialProductResult?> showCommercialProductModalFromId(
  BuildContext context, {
  required String productId,
  SaleItem? previousSaleItem,
  int defaultPriceLevel = 1,
  String preferredUnitType = 'min',
  bool restrictStock = true,
  bool hasClientPricePreference = false,
}) async {
  final authState = getIt<AuthCubit>().state;
  if (authState is! Authenticated) return null;
  final branchId = authState.branch.id;

  LoadingDialogManager.showLoadingDialog(context);
  try {
    final product = await context
        .read<ProductsRepository>()
        .getProductInBranchById(productId, branchId)
        .timeout(const Duration(seconds: 10));
    if (!context.mounted) return null;
    LoadingDialogManager.closeLoadingDialog(context);

    CommercialProductResult? initialResult;
    if (previousSaleItem != null) {
      Discount? appliedDiscount;
      if (previousSaleItem.discountPercentage > 0) {
        final match = product.saleProfile.discounts.where(
          (d) => d.percentValue == previousSaleItem.discountPercentage,
        );
        if (match.isNotEmpty) {
          appliedDiscount = match.first;
        } else {
          appliedDiscount = Discount(
            name: "Descuento",
            percentValue: previousSaleItem.discountPercentage,
            isActive: true,
          );
        }
      }

      int resolvedUnitIndex = 0;
      String resolvedUnitName = product.unitName;
      int resolvedConversionFactor = 1;
      double resolvedQuantity = previousSaleItem.displayQuantity;

      if (previousSaleItem.conversionFactor > 1 && product.extraUnits.isNotEmpty) {
        final extraIndex = product.extraUnits.indexWhere(
          (u) => u.conversionFactor == previousSaleItem.conversionFactor,
        );
        if (extraIndex != -1) {
          resolvedUnitIndex = extraIndex + 1;
          resolvedUnitName = product.extraUnits[extraIndex].name;
          resolvedConversionFactor = product.extraUnits[extraIndex].conversionFactor;
          resolvedQuantity = previousSaleItem.displayQuantity;
        }
      }

      initialResult =
          CommercialProductResult(
              product: product,
              defaultPriceLevel: previousSaleItem.selectedPrice,
              preferredUnitType: preferredUnitType,
            )
            ..selectedUnitIndex = resolvedUnitIndex
            ..selectedUnitName = resolvedUnitName
            ..conversionFactor = resolvedConversionFactor
            ..quantity = resolvedQuantity
            ..selectedPriceLevel = previousSaleItem.selectedPrice
            ..newPrice = previousSaleItem.price
            ..selectedDiscount = appliedDiscount
            ..expirationDate = previousSaleItem.expirationDate
            ..batchCode = previousSaleItem.batchCode
            ..uniqueId = previousSaleItem.uniqueId;
    }

    return await showCommercialProductModal(
      context,
      product: product,
      commercialProductResult: initialResult,
      defaultPriceLevel: defaultPriceLevel,
      preferredUnitType: preferredUnitType,
      restrictStock: restrictStock,
      hasClientPricePreference: hasClientPricePreference,
    );
  } catch (e) {
    if (context.mounted) {
      LoadingDialogManager.closeLoadingDialog(context);
      DialogManager.showErrorDialog(context, "Error al obtener el producto: $e");
    }
    return null;
  }
}

Future<CommercialProductResult?> showCommercialProductModal(
  BuildContext context, {
  required ProductInDbInBranch product,
  CommercialProductResult? commercialProductResult,
  int defaultPriceLevel = 1,
  String preferredUnitType = 'min',
  bool restrictStock = true,
  bool hasClientPricePreference = false,
}) async {
  return await Navigator.push<CommercialProductResult?>(
    context,
    MaterialPageRoute(
      builder: (context) => CommercialProductModal(
        product: product,
        commercialProductResult: commercialProductResult,
        defaultPriceLevel: defaultPriceLevel,
        preferredUnitType: preferredUnitType,
        restrictStock: restrictStock,
        hasClientPricePreference: hasClientPricePreference,
      ),
    ),
  );
}

class CommercialProductModal extends StatefulWidget {
  const CommercialProductModal({
    super.key,
    required this.product,
    this.commercialProductResult,
    this.defaultPriceLevel = 1,
    this.preferredUnitType = 'min',
    this.restrictStock = true,
    this.hasClientPricePreference = false,
  });
  final ProductInDbInBranch product;
  final CommercialProductResult? commercialProductResult;
  final int defaultPriceLevel;
  final String preferredUnitType;
  final bool restrictStock;
  final bool hasClientPricePreference;

  @override
  State<CommercialProductModal> createState() => _CommercialProductModalState();
}

class _CommercialProductModalState extends State<CommercialProductModal> {
  late CommercialProductResult commercialProductResult;
  late Iterable<DropdownMenuItem<Discount>> discountsAvailable;
  FocusNode focusNode = FocusNode();
  GlobalKey<FormState> formKey = GlobalKey<FormState>();
  bool _manualPriceOverride = false;
  PriceCondition? _appliedCondition;
  PriceCondition? _skippedZeroCondition;
  @override
  void initState() {
    super.initState();

    if (widget.commercialProductResult != null) {
      commercialProductResult = widget.commercialProductResult!.copyWith();
      if (commercialProductResult.isManualPriceOverride ||
          commercialProductResult.selectedPriceLevel == 0) {
        _manualPriceOverride = true;
      }
    } else {
      commercialProductResult = CommercialProductResult(
        product: widget.product,
        defaultPriceLevel: widget.defaultPriceLevel,
        preferredUnitType: widget.preferredUnitType,
      );
    }

    if (!_manualPriceOverride && commercialProductResult.quantity > 0) {
      _applyPriceConditions();
    }

    final settingsCubit = getIt.isRegistered<AppSettingsCubit>()
        ? getIt<AppSettingsCubit>()
        : null;
    if (settingsCubit != null) {
      final policy = settingsCubit.policy;
      if (!policy.shouldCaptureUniqueId(commercialProductResult.product)) {
        commercialProductResult.uniqueId = '';
      }
      if (!policy.shouldCaptureExpirationAndBatch(
        commercialProductResult.product,
      )) {
        commercialProductResult.expirationDate = '';
        commercialProductResult.batchCode = '';
      }
    }

    discountsAvailable = widget.product.saleProfile.discounts.map(
      (e) {
        return DropdownMenuItem(
          value: e,
          child: Text(
            "${e.name} (${e.percentValue}%)",
          ),
        );
      },
    );
    Future(
      () {
        focusNode.requestFocus();
      },
    );
  }

  void _applyPriceConditions() {
    if (!getIt.isRegistered<AppSettingsCubit>()) return;
    final settingsCubit = getIt<AppSettingsCubit>();
    final resolution = settingsCubit.policy.salePriceResolver.resolve(
      product: commercialProductResult.product,
      baseQuantity: commercialProductResult.baseQuantity,
      hasClientPricePreferenceOverride: widget.hasClientPricePreference,
      fallbackPriceLevel: widget.defaultPriceLevel,
      isManualOverride: _manualPriceOverride,
      currentPriceLevel: commercialProductResult.selectedPriceLevel,
      currentPriceInCents: commercialProductResult.newPrice,
    );
    if (resolution.shouldApply) {
      commercialProductResult.applySalePriceResolution(resolution);
    }
    _appliedCondition = resolution.appliedCondition;
    _skippedZeroCondition = resolution.skippedZeroPriceCondition;
  }

  @override
  Widget build(BuildContext context) {
    final authState = getIt<AuthCubit>().state;
    if (authState is! Authenticated) return const SizedBox.shrink();
    final isUserAdmin = authState.session.user.role == "Admin";
    final canChangePriceLevel = AccessManager().hasCurrentCapability(
      RoleCapability.allowPriceLevelChange,
    );
    final product = commercialProductResult.product;
    final policy = getIt.isRegistered<AppSettingsCubit>()
        ? getIt<AppSettingsCubit>().policy
        : const AppSettingsPolicy();
    double price = NumberFormatter.convertFromCentsToDouble(
      UnitConversionTool.toDisplayPriceOrCost(
        commercialProductResult.newPrice,
        commercialProductResult.conversionFactor,
        priceUnitFactor: commercialProductResult.product.priceUnitFactor,
      ),
    );
    final subtotal = NumberFormatter.convertToMoneyLike(commercialProductResult.subTotal);
    final totalDiscount = NumberFormatter.convertToMoneyLike(commercialProductResult.totalDiscount);
    final total = NumberFormatter.convertToMoneyLike(commercialProductResult.total);

    final availableStock = widget.product.account.availableStock;
    final factor = commercialProductResult.conversionFactor;
    final unitName = commercialProductResult.selectedUnitName;
    final baseUnitName = widget.product.unitName;
    final isSuperiorUnit = commercialProductResult.selectedUnitIndex > product.defaultUnitIndex;
    final stockDisplay = UnitDisplayFormatter.formatUnitQuantity(
      baseQuantity: availableStock,
      conversionFactor: factor,
      selectedUnitName: unitName,
      standardUnitName: product.defaultUnitName,
      standardUnitFactor: product.defaultUnitFactor,
    );
    final displayStock = "${stockDisplay.quantityText} ${stockDisplay.unitName}";

    return Form(
      key: formKey,
      child: Scaffold(
        appBar: AppBar(title: const Text("Busqueda de Producto Comercial")),
        body: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProductHeaderInfo(
                product: widget.product,
              ),
              Expanded(
                child: ListView(
                  children: [
                    const SizedBox(height: 12),

                    SizedBox(
                      width: 600,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          CommercialProductUnitSelector(
                            result: commercialProductResult,
                            onChanged: () {
                              _applyPriceConditions();
                              setState(() {});
                            },
                          ),
                          const SizedBox(height: 12),
                          PriceLevelDropdownSelector(
                            result: commercialProductResult,
                            isUserAdmin: isUserAdmin,
                            enabled: canChangePriceLevel,
                            onChanged: () {
                              _manualPriceOverride = true;
                              commercialProductResult.isManualPriceOverride = true;
                              _appliedCondition = null;
                              _skippedZeroCondition = null;
                              setState(() {});
                            },
                          ),
                          if (_appliedCondition != null) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.green.shade200),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.price_change_outlined, size: 16, color: Colors.green.shade800),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      "Condición aplicada: ≥ ${UnitConversionTool.formatQuantity(_appliedCondition!.minQuantity)} ${product.defaultUnitName} → ${policy.priceLabelFor(_appliedCondition!.priceLevel)}",
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.green.shade900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ] else if (_skippedZeroCondition != null) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.amber.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.amber.shade300),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.warning_amber_rounded, size: 16, color: Colors.amber.shade900),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      "Condición omitida (≥ ${UnitConversionTool.formatQuantity(_skippedZeroCondition!.minQuantity)} ${product.defaultUnitName} → ${policy.priceLabelFor(_skippedZeroCondition!.priceLevel)}): el ${policy.priceLabelFor(_skippedZeroCondition!.priceLevel)} es 0 en esta sucursal.",
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.amber.shade900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          if (!widget.product.tracksInventory)
                            Center(
                              child: ProductTypeBadge(productType: widget.product.productType),
                            )
                          else
                            Builder(
                              builder: (context) {
                                Color? stockColor;

                                if (commercialProductResult.selectedUnitIndex != 0) {
                                  stockColor = Colors.blue;
                                }

                                if (availableStock <= 0) {
                                  stockColor = Colors.red;
                                }

                                return TitleLabel(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  title: "Existencia",
                                  bigTitle: displayStock,
                                  bigTitleColor: stockColor,
                                );
                              },
                            ),
                          if (isUserAdmin && widget.product.tracksInventory) ...[
                            const SizedBox(height: 8),
                            UnitCostComparison(
                              items: [
                                UnitCostItem(
                                  label: "Costo",
                                  baseCostInCents: widget.product.account.averageCost,
                                ),
                                UnitCostItem(
                                  label: "Última Compra",
                                  baseCostInCents: widget.product.account.lastCost,
                                ),
                              ],
                              baseUnitName: commercialProductResult.product.priceUnitName,
                              selectedUnitName: unitName,
                              selectedUnitFactor: factor,
                              priceUnitFactor: commercialProductResult.product.priceUnitFactor,
                            ),
                          ],
                          const Divider(),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                fit: FlexFit.tight,
                                child: QuantityField(
                                  key: ValueKey("${commercialProductResult.selectedUnitIndex}"),
                                  showTitle: true,
                                  showButtons: false,
                                  focusNode: focusNode,
                                  initialValue: commercialProductResult.quantity,
                                  conversionFactor: commercialProductResult.conversionFactor,
                                  allowDecimals: commercialProductResult.selectedUnitIndex > 0 && !isSuperiorUnit,
                                  step: isSuperiorUnit ? 1 : null,
                                  equivalenceUnitName: product.defaultUnitName,
                                  equivalenceFactor: product.defaultUnitFactor,
                                  titleTextAlign: TextAlign.center,
                                  centerTitle: true,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return "";
                                    }

                                    final numberValue = double.tryParse(value.replaceAll(',', '.')) ?? 0.0;

                                    if (numberValue <= 0) {
                                      return "Cantidad invalida";
                                    }

                                    final requestedUnits = (numberValue * commercialProductResult.conversionFactor)
                                        .round();
                                    if (requestedUnits <= 0) {
                                      return "Cantidad invalida";
                                    }
                                    if (widget.restrictStock &&
                                        widget.product.tracksInventory &&
                                        requestedUnits > availableStock) {
                                      return "Supera la existencia ($availableStock $baseUnitName)";
                                    }

                                    return null;
                                  },
                                  onChanged: (value) {
                                    commercialProductResult.quantity = value;
                                    _applyPriceConditions();
                                    setState(() {});
                                  },
                                  title: "Cantidad",
                                ),
                              ),

                              Flexible(
                                fit: FlexFit.tight,

                                child: SizedBox(
                                  height: 90,
                                  child: TitleTextField(
                                    centerTitle: true,
                                    key: ValueKey(
                                      "${commercialProductResult.selectedPriceLevel}_${commercialProductResult.selectedUnitIndex}",
                                    ),
                                    readOnly: !canChangePriceLevel ||
                                        commercialProductResult.selectedPriceLevel != 0,
                                    titleTextAlign: TextAlign.center,
                                    initialValue: price.toString(),
                                    style: const TextStyle(fontWeight: FontWeight.w600),

                                    inputFormatters: [const DecimalTextInputFormatter()],
                                    keyboardType: TextInputType.number,
                                    onChanged: (value) {
                                      final rowDecimal = double.tryParse(value) ?? 0.0;
                                      final rowInteger = NumberFormatter.convertFromDoubleToCents(rowDecimal);

                                      // Guardar el precio convertido a la unidad de referencia de precio
                                      commercialProductResult.newPrice = UnitConversionTool.toStoredPriceOrCost(
                                        rowInteger,
                                        commercialProductResult.conversionFactor,
                                        priceUnitFactor: commercialProductResult.product.priceUnitFactor,
                                      );
                                      commercialProductResult.selectedPriceLevel = 0;
                                      _manualPriceOverride = true;
                                      commercialProductResult.isManualPriceOverride = true;
                                      _appliedCondition = null;
                                      _skippedZeroCondition = null;
                                      setState(() {});
                                    },
                                    title: "Precio",
                                  ),
                                ),
                              ),
                              Flexible(
                                fit: FlexFit.tight,
                                child: TitleLabel(
                                  spacing: 12,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  title: "SubTotal",
                                  bigTitle: subtotal,
                                ),
                              ),
                            ],
                          ),

                          Gate(
                            filters: const [DiscountsGateFilter()],
                            child: ProductDiscountControls(
                              result: commercialProductResult,
                              onChanged: () => setState(() {}),
                            ),
                          ),
                          ProductSaleTrackingFields(
                            result: commercialProductResult,
                            onChanged: () => setState(() {}),
                          ),
                          SecondaryMenuButton(
                            onPressed: () {
                              final priceString = NumberFormatter.convertToMoneyLike(commercialProductResult.newPrice);
                              final text =
                                  "${product.name} \n${product.brandName} - ${product.unitName} \nPrecio: $priceString";
                              Clipboard.setData(ClipboardData(text: text));
                              ScaffoldMessenger.of(context).clearSnackBars();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text("Copiado: ${product.name} - $priceString"),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy, size: 18),
                            label: const Text("Copiar Info"),
                          ),

                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: BottomAppBar(
          height: 160,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          const SizedBox(
                            width: 120,
                            child: Text(
                              "Total Descuento: ",
                              textAlign: TextAlign.end,
                            ),
                          ),
                          SizedBox(
                            width: 140,
                            child: Text(
                              totalDiscount,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: Colors.grey.shade200),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          const SizedBox(
                            width: 120,
                            child: Text(
                              "Total: ",
                              textAlign: TextAlign.end,
                            ),
                          ),
                          const Divider(),
                          SizedBox(
                            width: 140,
                            child: Text(
                              total,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.max,
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 36,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        "Cancelar",
                      ),
                    ),
                    PrimaryMenuButton(
                      onPressed: () {
                        if (commercialProductResult.newPrice == 0) {
                          DialogManager.showErrorDialog(context, "El producto no tiene precio de venta");
                          return;
                        }

                        final settingsCubit = getIt.isRegistered<AppSettingsCubit>()
                            ? getIt<AppSettingsCubit>()
                            : null;
                        final captureUniqueId =
                            settingsCubit?.policy.shouldCaptureUniqueId(
                                  commercialProductResult.product,
                                ) ??
                                false;

                        if (captureUniqueId &&
                            commercialProductResult.uniqueId.trim().isNotEmpty &&
                            (commercialProductResult.baseQuantity != 1 ||
                                commercialProductResult.selectedUnitIndex != 0 ||
                                commercialProductResult.conversionFactor != 1)) {
                          DialogManager.showErrorDialog(
                            context,
                            "Con UID, la cantidad debe ser 1 unidad base y sin bonificación. "
                            "Usa 'Usar 1 unidad base' o quita el UID.",
                          );
                          return;
                        }

                        final isValid = formKey.currentState!.validate();

                        if (!isValid) {
                          return;
                        }

                        if (commercialProductResult.baseQuantity <= 0) {
                          DialogManager.showErrorDialog(context, "La cantidad debe ser mayor a 0");
                          return;
                        }
                        Navigator.pop(context, commercialProductResult);
                      },
                      label: const Text(
                        "Aceptar",
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
