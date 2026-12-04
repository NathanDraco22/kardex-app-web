import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/tools/input_formatter/input_formatter.dart';
import 'package:kardex_app_front/src/tools/input_formatters.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/widgets/product_header_info.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';

import '../models/purchase_product_result.dart';

/// Formulario compartido del diálogo (desktop/web) y modal (mobile) de
/// producto de compra.
///
/// Mantiene el estado editable en [PurchaseProductResult] y devuelve una copia
/// por [onAccept].
class PurchaseProductForm extends StatefulWidget {
  const PurchaseProductForm({
    super.key,
    required this.result,
    required this.onAccept,
    required this.onCancel,
    this.captureExpirationDate = false,
    this.appSettingsPolicy,
  });

  final PurchaseProductResult result;
  final ValueChanged<PurchaseProductResult> onAccept;
  final VoidCallback onCancel;
  final bool captureExpirationDate;
  final AppSettingsPolicy? appSettingsPolicy;

  @override
  State<PurchaseProductForm> createState() => _PurchaseProductFormState();
}

class _PurchaseProductFormState extends State<PurchaseProductForm> {
  late PurchaseProductResult result;

  late final TextEditingController _quantityController;
  late final TextEditingController _bonusController;
  late final TextEditingController _salePriceController;
  late final TextEditingController _expirationController;

  late final FocusNode _quantityFocusNode;
  late final FocusNode _bonusFocusNode;
  late final FocusNode _costFocusNode;

  @override
  void initState() {
    super.initState();
    result = widget.result;
    final policy = _resolveAppSettingsPolicy() ?? const AppSettingsPolicy();
    if (result.selectedPriceLevel < 1 ||
        result.selectedPriceLevel > policy.maxPriceLevel) {
      result.selectedPriceLevel = 1;
      result.displaySalePrice = UnitConversionTool.toDisplayPriceOrCost(
        result.storedSalePriceForLevel(1),
        result.conversionFactor,
        priceUnitFactor: result.product.priceUnitFactor,
      );
    }
    _quantityController = TextEditingController(
      text: _formatQuantity(result.quantity),
    );
    _bonusController = TextEditingController(
      text: _formatQuantity(result.bonusQuantity),
    );
    _salePriceController = TextEditingController(
      text: _formatSalePrice(result.displaySalePrice),
    );
    _expirationController = TextEditingController(
      text: _formatExpiration(result.expirationDate),
    );
    _quantityFocusNode = FocusNode();
    _bonusFocusNode = FocusNode();
    _costFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _bonusController.dispose();
    _salePriceController.dispose();
    _expirationController.dispose();
    _quantityFocusNode.dispose();
    _bonusFocusNode.dispose();
    _costFocusNode.dispose();
    super.dispose();
  }

  ProductInDbInBranch get product => result.product;

  bool get _showBaseUnit =>
      product.showBasicUnit || product.extraUnits.isEmpty;

  int get _effectiveUnitIndex {
    if (!_showBaseUnit && result.selectedUnitIndex == 0) return 1;
    return result.selectedUnitIndex;
  }

  void _changeUnit(int value) {
    final int factor;
    final String unitName;
    if (value == 0) {
      factor = 1;
      unitName = product.unitName;
    } else {
      final extra = product.extraUnits[value - 1];
      factor = UnitConversionTool.ensureSafeFactor(extra.conversionFactor);
      unitName = extra.name;
    }

    result.setSelectedUnit(
      unitIndex: value,
      newConversionFactor: factor,
      unitName: unitName,
    );
    _quantityController.text = _formatQuantity(result.quantity);
    _bonusController.text = _formatQuantity(result.bonusQuantity);
    _salePriceController.text = _formatSalePrice(result.displaySalePrice);
    setState(() {});
  }

  void _changePriceLevel(int level) {
    result.selectPriceLevel(level);
    _salePriceController.text = _formatSalePrice(result.displaySalePrice);
    setState(() {});
  }

  String? _validate() {
    final factor = result.conversionFactor;
    final rawBase = result.quantity * factor;
    if ((rawBase - rawBase.roundToDouble()).abs() > 1e-6) {
      return 'La cantidad debe equivaler a una cantidad entera en ${result.baseUnitLabel}.';
    }
    if (result.baseQuantity <= 0) {
      return 'La cantidad debe ser mayor a 0.';
    }
    if (result.allowsBonus) {
      final rawBonus = result.bonusQuantity * factor;
      if ((rawBonus - rawBonus.roundToDouble()).abs() > 1e-6) {
        return 'La bonificación debe equivaler a una cantidad entera en ${result.baseUnitLabel}.';
      }
      if (result.bonusQuantity < 0) {
        return 'La bonificación no puede ser negativa.';
      }
    }
    if (result.storedUnitCost <= 0) {
      return 'El costo en factura debe ser mayor a 0.';
    }
    if (result.discountType == PurchaseDiscountType.percentage &&
        (result.discountValue < 0 || result.discountValue > 100)) {
      return 'El descuento porcentual debe estar entre 0 y 100.';
    }
    if (result.discountType == PurchaseDiscountType.amount &&
        result.discountValue > result.grossSubtotal) {
      return 'El descuento no puede superar el subtotal bruto de la línea.';
    }
    if (result.allowsSalePriceUpdate &&
        result.salePriceEdited &&
        result.displaySalePrice < 0) {
      return 'El precio de venta no puede ser negativo.';
    }
    if (widget.captureExpirationDate) {
      final expText = _expirationController.text.trim();
      if (expText.isNotEmpty) {
        try {
          DateTimeTool.fromMMYY(expText);
        } catch (_) {
          return 'Ingresa una fecha de vencimiento válida (MM/AA).';
        }
      }
    }
    return null;
  }

  void _focusAfterQuantity() {
    if (result.allowsBonus) {
      _bonusFocusNode.requestFocus();
    } else {
      _costFocusNode.requestFocus();
    }
  }

  void _accept() {
    final error = _validate();
    if (error != null) {
      DialogManager.showErrorDialog(context, error);
      return;
    }
    widget.onAccept(result);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ProductHeaderInfo(product: product),
                const SizedBox(height: 12),
                _StockRow(result: result),
                const Divider(height: 24),
                _buildUnitAndQuantity(),
                const SizedBox(height: 12),
                _buildCostAndDiscount(),
                const SizedBox(height: 10),
                _buildTaxToggle(),
                const SizedBox(height: 12),
                _CostSummaryCard(result: result),
                if (result.allowsSalePriceUpdate) ...[
                  const SizedBox(height: 12),
                  _buildSalePrice(),
                ],
                if (widget.captureExpirationDate) ...[
                  const SizedBox(height: 12),
                  _buildExpirationDate(),
                ],
                const SizedBox(height: 12),
                _LineTotalsCard(result: result),
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        _BottomBar(
          result: result,
          onCancel: widget.onCancel,
          onAccept: _accept,
        ),
      ],
    );
  }

  Widget _buildUnitAndQuantity() {
    final items = <DropdownMenuItem<int>>[
      if (_showBaseUnit)
        DropdownMenuItem(value: 0, child: Text(product.unitName)),
      for (var index = 0; index < product.extraUnits.length; index++)
        DropdownMenuItem(
          value: index + 1,
          child: Text(product.extraUnits[index].name),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LabeledField(
          title: 'Unidad de compra',
          child: DropdownButtonFormField<int>(
            key: ValueKey('unit_${_effectiveUnitIndex}_${result.conversionFactor}'),
            initialValue: _effectiveUnitIndex,
            isExpanded: true,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            ),
            items: items,
            onChanged: (value) {
              if (value == null) return;
              _changeUnit(value);
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: QuantityField(
                key: ValueKey('quantity_${result.selectedUnitIndex}'),
                controller: _quantityController,
                focusNode: _quantityFocusNode,
                autofocus: true,
                conversionFactor: result.conversionFactor,
                allowDecimals:
                    result.conversionFactor > 1 && !result.isSuperiorUnit,
                step: result.isSuperiorUnit
                    ? 1
                    : UnitConversionTool.minimumStep(result.conversionFactor),
                showTitle: true,
                title: 'Cantidad (${result.selectedUnitName})',
                equivalenceUnitName: product.defaultUnitName,
                equivalenceFactor: product.defaultUnitFactor,
                onEditingComplete: _focusAfterQuantity,
                onChanged: (value) {
                  result.quantity = value;
                  setState(() {});
                },
              ),
            ),
            if (result.allowsBonus) ...[
              const SizedBox(width: 10),
              Expanded(
                child: QuantityField(
                  key: ValueKey('bonus_${result.selectedUnitIndex}'),
                  controller: _bonusController,
                  focusNode: _bonusFocusNode,
                  conversionFactor: result.conversionFactor,
                  allowDecimals:
                      result.conversionFactor > 1 && !result.isSuperiorUnit,
                  step: result.isSuperiorUnit
                      ? 1
                      : UnitConversionTool.minimumStep(result.conversionFactor),
                  showTitle: true,
                  title: 'Bonificación (${result.selectedUnitName})',
                  onEditingComplete: () => _costFocusNode.requestFocus(),
                  onChanged: (value) {
                    result.bonusQuantity = value;
                    setState(() {});
                  },
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildCostAndDiscount() {
    final costText = result.displayUnitCost <= 0
        ? ''
        : NumberFormatter.convertFromCentsToDouble(result.displayUnitCost)
            .toStringAsFixed(2);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TitleTextField(
            key: ValueKey('cost_${result.selectedUnitIndex}'),
            title: 'Costo en factura (${result.selectedUnitName})',
            focusNode: _costFocusNode,
            initialValue: costText,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: const [DecimalTextInputFormatter()],
            onChanged: (value) {
              result.displayUnitCost = NumberFormatter.convertFromDoubleToCents(
                double.tryParse(value.replaceAll(',', '.')) ?? 0,
              );
              setState(() {});
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _LabeledField(
                title: 'Descuento del producto',
                child: DropdownButtonFormField<PurchaseDiscountType>(
                  key: ValueKey('discount_type_${result.discountType.name}'),
                  initialValue: result.discountType,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: PurchaseDiscountType.none,
                      child: Text('Sin descuento'),
                    ),
                    DropdownMenuItem(
                      value: PurchaseDiscountType.percentage,
                      child: Text('Porcentaje'),
                    ),
                    DropdownMenuItem(
                      value: PurchaseDiscountType.amount,
                      child: Text('Monto'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      result.discountType = value;
                      result.discountValue = 0;
                    });
                  },
                ),
              ),
              if (result.discountType != PurchaseDiscountType.none) ...[
                const SizedBox(height: 8),
                TitleTextField(
                  key: ValueKey(
                    'discount_value_${result.discountType.name}',
                  ),
                  title: result.discountType == PurchaseDiscountType.percentage
                      ? 'Descuento (%)'
                      : 'Descuento (monto total línea)',
                  initialValue: result.discountType ==
                          PurchaseDiscountType.percentage
                      ? result.discountValue.toString()
                      : NumberFormatter.convertFromCentsToDouble(
                          result.discountValue,
                        ).toStringAsFixed(2),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: const [DecimalTextInputFormatter()],
                  onChanged: (value) {
                    final parsed =
                        double.tryParse(value.replaceAll(',', '.')) ?? 0;
                    result.discountValue =
                        result.discountType == PurchaseDiscountType.percentage
                            ? parsed.round()
                            : NumberFormatter.convertFromDoubleToCents(parsed);
                    setState(() {});
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTaxToggle() {
    return Material(
      color: result.applyTax ? Colors.teal.shade50 : Colors.grey.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: result.applyTax ? Colors.teal.shade200 : Colors.grey.shade200,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile.adaptive(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
        title: Text(
          'Aplica ${result.taxDisplayLabel}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: result.applyTax ? Colors.teal.shade900 : Colors.black87,
          ),
        ),
        subtitle: Text(
          result.applyTax
              ? 'Suma ${AppTaxLabel.formatRate(result.taxRate)}% al costo de inventario y al total de la línea.'
              : 'Producto exento en esta compra.',
          style: const TextStyle(fontSize: 11.5, color: Colors.black54),
        ),
        value: result.applyTax,
        onChanged: (value) {
          setState(() {
            result.applyTax = value;
          });
        },
      ),
    );
  }

  AppSettingsPolicy? _resolveAppSettingsPolicy() {
    if (widget.appSettingsPolicy != null) return widget.appSettingsPolicy;
    if (getIt.isRegistered<AppSettingsCubit>()) {
      return getIt<AppSettingsCubit>().policy;
    }
    return null;
  }

  Widget _buildSalePrice() {
    final policy = _resolveAppSettingsPolicy() ?? const AppSettingsPolicy();
    final level = result.selectedPriceLevel;
    final storedPrice = result.storedSalePriceForSelectedLevel;
    final effectivePriceCost = result.effectivePriceUnitCost;
    final marginCents = storedPrice - effectivePriceCost;
    final marginPercent = effectivePriceCost > 0
        ? (marginCents / effectivePriceCost) * 100
        : 0.0;
    final suggestion = policy.suggestedPriceFor(
      costInCents: result.effectiveBaseUnitCost,
      unitFactor: result.conversionFactor,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _LabeledField(
                title: 'Nivel de precio de venta',
                child: DropdownButtonFormField<int>(
                  key: ValueKey('price_level_$level'),
                  initialValue: level,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  ),
                  items: [
                    for (final itemLevel in policy.activePriceLevels)
                      DropdownMenuItem<int>(
                        value: itemLevel,
                        child: Text(policy.priceLabelFor(itemLevel)),
                      ),
                  ],
                  onChanged: (selected) {
                    if (selected == null) return;
                    _changePriceLevel(selected);
                  },
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TitleTextField(
                title: 'Precio venta (${result.selectedUnitName})',
                controller: _salePriceController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: const [DecimalTextInputFormatter()],
                onChanged: (value) {
                  final cents = NumberFormatter.convertFromDoubleToCents(
                    double.tryParse(value.replaceAll(',', '.')) ?? 0,
                  );
                  result.markSalePriceEdited(cents);
                  setState(() {});
                },
              ),
            ),
          ],
        ),
        if (result.salePriceEdited) ...[
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.shade300),
              ),
              child: const Text(
                'Precio modificado',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.brown,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 4),
        Text(
          'Margen (${result.priceUnitLabel}): '
          '${NumberFormatter.convertToMoneyLike(marginCents)} '
          '(${marginPercent.toStringAsFixed(1)}%)',
          style: TextStyle(
            fontSize: 13,
            color: marginPercent <= 0 ? Colors.red.shade700 : Colors.green.shade700,
          ),
        ),
        if (suggestion != null) ...[
          const SizedBox(height: 8),
          SuggestedPriceCard(
            suggestion: suggestion,
            baseUnitName: product.unitName,
            selectedUnitName:
                result.conversionFactor > 1 ? result.selectedUnitName : null,
            onApplySuggested: (baseCents) {
              final displayCents = UnitConversionTool.toDisplayPriceOrCost(
                baseCents * product.priceUnitFactor,
                result.conversionFactor,
                priceUnitFactor: product.priceUnitFactor,
              );
              result.markSalePriceEdited(displayCents);
              _salePriceController.text = _formatSalePrice(displayCents);
              setState(() {});
            },
          ),
        ],
      ],
    );
  }

  Widget _buildExpirationDate() {
    return TitleTextField(
      title: 'Fecha de vencimiento (MM/AA)',
      controller: _expirationController,
      keyboardType: const TextInputType.numberWithOptions(decimal: false),
      inputFormatters: [MonthYearInputFormatter()],
      decoration: InputDecoration(
        hintText: 'MM/AA',
        border: const OutlineInputBorder(),
        isDense: true,
        suffixIcon: _expirationController.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Quitar fecha',
                onPressed: () {
                  _expirationController.clear();
                  setState(() => result.expirationDate = null);
                },
                icon: const Icon(Icons.clear_rounded, size: 18),
              ),
      ),
      onChanged: (value) {
        try {
          result.expirationDate = DateTimeTool.fromMMYY(value);
        } catch (_) {
          result.expirationDate = null;
        }
        setState(() {});
      },
    );
  }

  String _formatQuantity(num value) {
    return UnitConversionTool.formatQuantity(value, maxDecimals: 6);
  }

  String _formatSalePrice(int cents) {
    return NumberFormatter.convertFromCentsToDouble(cents).toStringAsFixed(2);
  }

  String _formatExpiration(DateTime? date) {
    if (date == null) return '';
    final mm = date.month.toString().padLeft(2, '0');
    final yy = (date.year % 100).toString().padLeft(2, '0');
    return '$mm/$yy';
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _StockRow extends StatelessWidget {
  const _StockRow({required this.result});

  final PurchaseProductResult result;

  @override
  Widget build(BuildContext context) {
    final stock = UnitDisplayFormatter.formatUnitQuantity(
      baseQuantity: result.product.account.availableStock,
      conversionFactor: result.conversionFactor,
      selectedUnitName: result.selectedUnitName,
      standardUnitName: result.product.defaultUnitName,
      standardUnitFactor: result.product.defaultUnitFactor,
    );

    return Row(
      children: [
        const Icon(Icons.inventory_2_outlined, size: 16),
        const SizedBox(width: 6),
        const Text('Existencia: ', style: TextStyle(fontWeight: FontWeight.w600)),
        Text('${stock.quantityText} ${stock.unitName}'),
        const Spacer(),
        Text(
          'Costo ref. base: ${NumberFormatter.convertToMoneyLike(result.product.account.averageCost)}',
          style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
        ),
      ],
    );
  }
}

class _CostSummaryCard extends StatelessWidget {
  const _CostSummaryCard({required this.result});

  final PurchaseProductResult result;

  String _formatPercent(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
  }

  int _previousComparableCost() {
    final account = result.product.account;
    final storedRef =
        account.lastCost > 0 ? account.lastCost : account.averageCost;
    if (storedRef <= 0) return 0;
    if (result.isContinuousDecimalScale || result.product.priceUnitFactor <= 1) {
      return storedRef;
    }
    return (storedRef / result.product.priceUnitFactor).round();
  }

  @override
  Widget build(BuildContext context) {
    final costs = result.effectiveCostPresentations;
    final invoicePercent = result.appliedCostInvoiceDiscountPercent;
    final additionalPercent = result.appliedCostAdditionalDiscountPercent;
    final discountParts = <String>[
      if (invoicePercent > 0)
        'desc. factura (${_formatPercent(invoicePercent)}%)',
      if (additionalPercent > 0)
        'desc. adicional (${_formatPercent(additionalPercent)}%)',
      if (result.applyTax && result.taxRate > 0) result.taxDisplayLabel,
    ];
    final previousCost = _previousComparableCost();
    final newCost = result.primaryEffectiveCost;
    final showComparison = newCost > 0 && previousCost > 0;
    final diff = newCost - previousCost;
    final diffPercent = previousCost > 0 ? (diff / previousCost) * 100 : 0.0;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.indigo.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.indigo.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var index = 0; index < costs.length; index++) ...[
                if (index > 0) const SizedBox(width: 8),
                Expanded(
                  child: _CostPill(
                    label: 'Costo final / ${costs[index].label}',
                    value: costs[index].value,
                    emphasized: costs[index].isPrimary,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Total pagado línea: ${NumberFormatter.convertToMoneyLike(result.finalLineTotal)} '
            '· ${result.totalQuantity} ${result.baseUnitLabel}',
            style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
          ),
          if (showComparison) ...[
            const SizedBox(height: 4),
            _CostComparisonLine(
              previousCost: previousCost,
              diff: diff,
              diffPercent: diffPercent,
              unitLabel: result.primaryEffectiveCostLabel,
            ),
          ],
          if (discountParts.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.local_offer_outlined,
                  size: 13,
                  color: Colors.indigo.shade700,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Costo neto aplicando: ${discountParts.join(' + ')}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.indigo.shade800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CostComparisonLine extends StatelessWidget {
  const _CostComparisonLine({
    required this.previousCost,
    required this.diff,
    required this.diffPercent,
    required this.unitLabel,
  });

  final int previousCost;
  final int diff;
  final double diffPercent;
  final String unitLabel;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final IconData icon;
    final String deltaText;

    if (diff > 0) {
      color = Colors.red.shade700;
      icon = Icons.trending_up_rounded;
      deltaText =
          '+${NumberFormatter.convertToMoneyLike(diff)} (+${diffPercent.toStringAsFixed(1)}%)';
    } else if (diff < 0) {
      color = Colors.green.shade700;
      icon = Icons.trending_down_rounded;
      deltaText =
          '-${NumberFormatter.convertToMoneyLike(diff.abs())} (${diffPercent.toStringAsFixed(1)}%)';
    } else {
      color = Colors.grey.shade700;
      icon = Icons.trending_flat_rounded;
      deltaText = 'Sin cambio (0.0%)';
    }

    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            'Vs. costo ant. ($unitLabel): ${NumberFormatter.convertToMoneyLike(previousCost)} · $deltaText',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _CostPill extends StatelessWidget {
  const _CostPill({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final int value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: Colors.black54,
          ),
        ),
        Text(
          NumberFormatter.convertToMoneyLike(value),
          style: TextStyle(
            fontSize: emphasized ? 17 : 14,
            fontWeight: emphasized ? FontWeight.w900 : FontWeight.w700,
            color: emphasized ? Colors.indigo.shade900 : Colors.black87,
          ),
        ),
      ],
    );
  }
}

class _LineTotalsCard extends StatelessWidget {
  const _LineTotalsCard({required this.result});

  final PurchaseProductResult result;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SummaryValue(
              label: 'Bruto',
              value: result.grossSubtotal,
            ),
          ),
          Expanded(
            child: _SummaryValue(
              label: 'Descuento línea',
              value: result.discountAmount,
            ),
          ),
          Expanded(
            child: _SummaryValue(
              label: 'Subtotal',
              value: result.netLineTotal,
              emphasized: !(result.applyTax && result.taxRate > 0),
            ),
          ),
          if (result.applyTax && result.taxRate > 0) ...[
            Expanded(
              child: _SummaryValue(
                label: result.taxDisplayLabel,
                value: result.taxAmount,
              ),
            ),
            Expanded(
              child: _SummaryValue(
                label: 'Total línea',
                value: result.lineTotalWithTax,
                emphasized: true,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final int value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: Colors.black54),
        ),
        Text(
          NumberFormatter.convertToMoneyLike(value),
          style: TextStyle(
            fontSize: 13,
            fontWeight: emphasized ? FontWeight.w900 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.result,
    required this.onCancel,
    required this.onAccept,
  });

  final PurchaseProductResult result;
  final VoidCallback onCancel;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  result.applyTax && result.taxRate > 0
                      ? 'Total línea: ${NumberFormatter.convertToMoneyLike(result.lineTotalWithTax)}'
                      : 'Subtotal: ${NumberFormatter.convertToMoneyLike(result.netLineTotal)}',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                ),
                Text(
                  'Costo final / ${result.primaryEffectiveCostLabel.trim()}: '
                  '${NumberFormatter.convertToMoneyLike(result.primaryEffectiveCost)}',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(onPressed: onCancel, child: const Text('Cancelar')),
          const SizedBox(width: 4),
          FilledButton.icon(
            onPressed: onAccept,
            icon: const Icon(Icons.check_rounded, size: 18),
            label: const Text('Aceptar'),
          ),
        ],
      ),
    );
  }
}
