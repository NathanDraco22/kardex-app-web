import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/src/tools/input_formatters.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/widgets/price_level_dropdown_selector.dart';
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
  });

  final PurchaseProductResult result;
  final ValueChanged<PurchaseProductResult> onAccept;
  final VoidCallback onCancel;
  final bool captureExpirationDate;

  @override
  State<PurchaseProductForm> createState() => _PurchaseProductFormState();
}

class _PurchaseProductFormState extends State<PurchaseProductForm> {
  late PurchaseProductResult result;

  late final TextEditingController _quantityController;
  late final TextEditingController _bonusController;

  @override
  void initState() {
    super.initState();
    result = widget.result;
    _quantityController = TextEditingController(
      text: _formatQuantity(result.quantity),
    );
    _bonusController = TextEditingController(
      text: _formatQuantity(result.bonusQuantity),
    );
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _bonusController.dispose();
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
    setState(() {});
  }

  void _changePriceLevel(int level) {
    result.selectPriceLevel(level);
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
      return 'El costo unitario debe ser mayor a 0.';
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
    return null;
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
                if (result.allowsBonus) ...[
                  const SizedBox(height: 12),
                  QuantityField(
                    key: ValueKey(
                      'bonus_${result.selectedUnitIndex}',
                    ),
                    controller: _bonusController,
                    conversionFactor: result.conversionFactor,
                    allowDecimals: result.conversionFactor > 1 &&
                        !result.isSuperiorUnit,
                    step: result.isSuperiorUnit
                        ? 1
                        : UnitConversionTool.minimumStep(result.conversionFactor),
                    showTitle: true,
                    title: 'Bonificación (${result.selectedUnitName})',
                    onChanged: (value) {
                      result.bonusQuantity = value;
                      setState(() {});
                    },
                  ),
                ],
                const SizedBox(height: 12),
                _buildCostAndDiscount(),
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
        DropdownButtonFormField<int>(
          key: ValueKey('unit_${_effectiveUnitIndex}_${result.conversionFactor}'),
          initialValue: _effectiveUnitIndex,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Unidad de compra',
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
        const SizedBox(height: 12),
        QuantityField(
          key: ValueKey('quantity_${result.selectedUnitIndex}'),
          controller: _quantityController,
          conversionFactor: result.conversionFactor,
          allowDecimals: result.conversionFactor > 1 && !result.isSuperiorUnit,
          step: result.isSuperiorUnit
              ? 1
              : UnitConversionTool.minimumStep(result.conversionFactor),
          showTitle: true,
          title: 'Cantidad (${result.selectedUnitName})',
          equivalenceUnitName: product.defaultUnitName,
          equivalenceFactor: product.defaultUnitFactor,
          onChanged: (value) {
            result.quantity = value;
            setState(() {});
          },
        ),
      ],
    );
  }

  Widget _buildCostAndDiscount() {
    final costText =
        NumberFormatter.convertFromCentsToDouble(result.displayUnitCost)
            .toStringAsFixed(2);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TitleTextField(
            key: ValueKey('cost_${result.selectedUnitIndex}'),
            title: 'Costo unitario (${result.selectedUnitName})',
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
              DropdownButtonFormField<PurchaseDiscountType>(
                key: ValueKey('discount_type_${result.discountType.name}'),
                initialValue: result.discountType,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Descuento del producto',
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

  Widget _buildSalePrice() {
    final salePriceText =
        NumberFormatter.convertFromCentsToDouble(result.displaySalePrice)
            .toStringAsFixed(2);
    final level = result.selectedPriceLevel;
    final storedPrice = result.storedSalePriceForSelectedLevel;
    final effectivePriceCost = result.effectivePriceUnitCost;
    final marginCents = storedPrice - effectivePriceCost;
    final marginPercent = effectivePriceCost > 0
        ? (marginCents / effectivePriceCost) * 100
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: PriceLevelDropdown(
                title: 'Nivel de precio de venta',
                value: level,
                labelBuilder: (value) => 'Precio $value',
                onChanged: _changePriceLevel,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TitleTextField(
                key: ValueKey('sale_${level}_${result.selectedUnitIndex}'),
                title: 'Precio venta (${result.selectedUnitName})',
                initialValue: salePriceText,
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
          'Margen sobre costo (${result.priceUnitLabel}): '
          '${NumberFormatter.convertToMoneyLike(marginCents)} '
          '(${marginPercent.toStringAsFixed(1)}%)',
          style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
        ),
      ],
    );
  }

  Widget _buildExpirationDate() {
    final date = result.expirationDate;
    return Row(
      children: [
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: date ?? DateTime.now(),
                firstDate: DateTime.now().subtract(const Duration(days: 1)),
                lastDate: DateTime.now().add(const Duration(days: 3650)),
              );
              if (picked == null) return;
              setState(() => result.expirationDate = picked);
            },
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Fecha de vencimiento',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              child: Text(
                date == null
                    ? 'Sin fecha'
                    : DateTimeTool.formatddMMyy(date),
              ),
            ),
          ),
        ),
        if (date != null)
          IconButton(
            tooltip: 'Quitar fecha',
            onPressed: () => setState(() => result.expirationDate = null),
            icon: const Icon(Icons.clear_rounded),
          ),
      ],
    );
  }

  String _formatQuantity(num value) {
    return UnitConversionTool.formatQuantity(value, maxDecimals: 6);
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

  @override
  Widget build(BuildContext context) {
    final showSecondary = result.showsBothEffectiveCosts;
    final primaryIsPrice = result.isContinuousDecimalScale;
    final primaryLabel = primaryIsPrice
        ? result.priceUnitLabel
        : result.baseUnitLabel;
    final secondaryLabel = primaryIsPrice
        ? result.baseUnitLabel
        : result.priceUnitLabel;
    final primaryValue = primaryIsPrice
        ? result.effectivePriceUnitCost
        : result.effectiveBaseUnitCost;
    final secondaryValue = primaryIsPrice
        ? result.effectiveBaseUnitCost
        : result.effectivePriceUnitCost;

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
            children: [
              Expanded(
                child: _CostPill(
                  label: 'Costo final / $primaryLabel',
                  value: primaryValue,
                  emphasized: true,
                ),
              ),
              if (showSecondary) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: _CostPill(
                    label: 'Costo final / $secondaryLabel',
                    value: secondaryValue,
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
        ],
      ),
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
              emphasized: true,
            ),
          ),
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
                  'Subtotal: ${NumberFormatter.convertToMoneyLike(result.netLineTotal)}',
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
