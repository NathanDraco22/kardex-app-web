import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

import '../../src/tools/input_formatters.dart';
import 'variant_attributes_chips.dart';
import 'variant_selection_summary_bar.dart';

/// Resultado individual por variante seleccionada en la matriz de ingreso
/// (compras o ajustes de entrada).
final class VariantEntrySelection {
  const VariantEntrySelection({
    required this.product,
    required this.quantity,
    required this.unitCost,
  });

  final ProductInDbInBranch product;
  final int quantity;
  final int unitCost; // centavos
}

/// Abre el diálogo de ingreso multi-variante (cantidades y costos) para un
/// producto padre.
///
/// Retorna una lista de [VariantEntrySelection] con todas las variantes cuya
/// cantidad ingresada sea mayor que cero, o `null` si el usuario cancela.
Future<List<VariantEntrySelection>?> showVariantEntryMatrixDialog(
  BuildContext context, {
  required ProductInDbInBranch parentProduct,
  List<ProductInDbInBranch>? variants,
  String confirmLabel = 'Agregar',
}) {
  return showDialog<List<VariantEntrySelection>>(
    context: context,
    builder: (context) => VariantEntryMatrixDialog(
      parentProduct: parentProduct,
      variants: variants ?? parentProduct.children,
      confirmLabel: confirmLabel,
    ),
  );
}

class VariantEntryMatrixDialog extends StatefulWidget {
  const VariantEntryMatrixDialog({
    super.key,
    required this.parentProduct,
    required this.variants,
    this.confirmLabel = 'Agregar',
  });

  final ProductInDbInBranch parentProduct;
  final List<ProductInDbInBranch> variants;
  final String confirmLabel;

  @override
  State<VariantEntryMatrixDialog> createState() =>
      _VariantEntryMatrixDialogState();
}

final class _VariantEntryRowState {
  _VariantEntryRowState({
    required this.variant,
    required this.qtyController,
    required this.qtyFocus,
    required this.costController,
    required this.costFocus,
  });

  final ProductInDbInBranch variant;
  final TextEditingController qtyController;
  final FocusNode qtyFocus;
  final TextEditingController costController;
  final FocusNode costFocus;

  void dispose() {
    qtyController.dispose();
    qtyFocus.dispose();
    costController.dispose();
    costFocus.dispose();
  }
}

class _VariantEntryMatrixDialogState extends State<VariantEntryMatrixDialog> {
  bool _useSameCost = true;
  late final TextEditingController _sharedCostController;
  late final FocusNode _sharedCostFocus;
  final List<_VariantEntryRowState> _rows = [];

  List<ProductInDbInBranch> get _activeVariants => widget.variants
      .where((v) => v.isActive && !v.isDeleted)
      .toList(growable: false);

  @override
  void initState() {
    super.initState();
    final active = _activeVariants;
    final initialSharedCents = _resolveInitialSharedCostCents(active);
    _sharedCostController = TextEditingController(
      text: initialSharedCents > 0
          ? NumberFormatter.formatEditableCentsDecimal(
              initialSharedCents.toDouble(),
              minDecimals: 2,
              maxDecimals: 2,
            )
          : '',
    );
    _sharedCostFocus = FocusNode();

    for (var i = 0; i < active.length; i++) {
      final variant = active[i];
      final rowIndex = i;
      final rowCostCents = _resolveVariantInitialCostCents(variant);
      _rows.add(
        _VariantEntryRowState(
          variant: variant,
          qtyController: TextEditingController(),
          qtyFocus: FocusNode(
            onKeyEvent: (_, event) => _handleVerticalArrow(
              event,
              rowIndex: rowIndex,
              isQuantityColumn: true,
            ),
          ),
          costController: TextEditingController(
            text: rowCostCents > 0
                ? NumberFormatter.formatEditableCentsDecimal(
                    rowCostCents.toDouble(),
                    minDecimals: 2,
                    maxDecimals: 2,
                  )
                : '',
          ),
          costFocus: FocusNode(
            onKeyEvent: (_, event) => _handleVerticalArrow(
              event,
              rowIndex: rowIndex,
              isQuantityColumn: false,
            ),
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _sharedCostController.dispose();
    _sharedCostFocus.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  static int _resolveVariantInitialCostCents(ProductInDbInBranch variant) {
    if (variant.account.lastCost > 0) return variant.account.lastCost;
    if (variant.account.averageCost > 0) return variant.account.averageCost;
    return 0;
  }

  static int _resolveInitialSharedCostCents(
    List<ProductInDbInBranch> variants,
  ) {
    for (final variant in variants) {
      final cost = _resolveVariantInitialCostCents(variant);
      if (cost > 0) return cost;
    }
    return 0;
  }

  KeyEventResult _handleVerticalArrow(
    KeyEvent event, {
    required int rowIndex,
    required bool isQuantityColumn,
  }) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    int? targetIndex;
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      if (rowIndex + 1 < _rows.length) {
        targetIndex = rowIndex + 1;
      }
    } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      if (rowIndex - 1 >= 0) {
        targetIndex = rowIndex - 1;
      }
    }

    if (targetIndex == null) {
      return KeyEventResult.ignored;
    }

    final targetNode = isQuantityColumn
        ? _rows[targetIndex].qtyFocus
        : _rows[targetIndex].costFocus;
    targetNode.requestFocus();
    return KeyEventResult.handled;
  }

  int _parseQuantity(String raw) {
    final parsed = int.tryParse(raw.trim()) ?? 0;
    return parsed > 0 ? parsed : 0;
  }

  int _parseCostCents(String raw) {
    final normalized = raw.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return 0;
    final parsed = double.tryParse(normalized) ?? 0.0;
    if (parsed <= 0) return 0;
    return NumberFormatter.convertFromDoubleToCents(parsed);
  }

  List<VariantEntrySelection> _buildSelections() {
    final sharedCostCents = _parseCostCents(_sharedCostController.text);
    final selections = <VariantEntrySelection>[];

    for (final row in _rows) {
      final qty = _parseQuantity(row.qtyController.text);
      if (qty <= 0) continue;
      final unitCost = _useSameCost
          ? sharedCostCents
          : _parseCostCents(row.costController.text);
      selections.add(
        VariantEntrySelection(
          product: row.variant,
          quantity: qty,
          unitCost: unitCost,
        ),
      );
    }
    return selections;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final selections = _buildSelections();
    final totalUnits = selections.fold<int>(0, (sum, s) => sum + s.quantity);
    final totalAmount = selections.fold<int>(
      0,
      (sum, s) => sum + (s.quantity * s.unitCost),
    );
    final axes = widget.parentProduct.variantAxes;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final screenSize = MediaQuery.sizeOf(context);
          final isMobile = screenSize.width < 600;
          final maxWidth = isMobile ? screenSize.width - 24 : 820.0;
          final maxHeight = screenSize.height * 0.94;
          final minHeight = math.min(maxHeight, isMobile ? 420.0 : 580.0);

          return ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxWidth,
              minHeight: minHeight,
              maxHeight: maxHeight,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context, colorScheme),
                Divider(height: 1, color: colorScheme.outlineVariant),
                if (_rows.isNotEmpty) _buildCostControls(context, colorScheme),
                Flexible(
                  child: _rows.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(
                            child: Text(
                              'Este producto no tiene variantes activas.',
                            ),
                          ),
                        )
                      : _buildVariantsTable(context, colorScheme, axes),
                ),
                VariantSelectionSummaryBar(
                  selectedVariantsCount: selections.length,
                  totalUnits: totalUnits,
                  totalAmountCents: totalAmount,
                  confirmLabel: widget.confirmLabel,
                  onCancel: () => Navigator.of(context).pop(null),
                  onConfirm: () => Navigator.of(context).pop(selections),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.parentProduct.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (widget.parentProduct.code.isNotEmpty)
                      Text(
                        'Cód: ${widget.parentProduct.code}',
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    Text(
                      '${_rows.length} variante(s) activa(s)',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Cerrar',
            onPressed: () => Navigator.of(context).pop(null),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }

  Widget _buildCostControls(BuildContext context, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        border: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _useSameCost = !_useSameCost),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      key: const ValueKey('variant_entry_same_cost_checkbox'),
                      value: _useSameCost,
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _useSameCost = value);
                      },
                    ),
                    const SizedBox(width: 4),
                    const Flexible(
                      child: Text(
                        'Usar el mismo costo para todas las variantes',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_useSameCost)
            SizedBox(
              width: 210,
              child: TextField(
                key: const ValueKey('variant_entry_shared_cost_input'),
                controller: _sharedCostController,
                focusNode: _sharedCostFocus,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                textAlign: TextAlign.right,
                inputFormatters: const [DecimalTextInputFormatter()],
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Costo unitario (todas)',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVariantInfo(
    ColorScheme colorScheme,
    ProductInDbInBranch variant,
    List<String> axes,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        VariantAttributesChips(
          attributes: variant.variantAttributes,
          axisOrder: axes,
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            if (variant.code.isNotEmpty)
              Text(
                variant.code,
                style: TextStyle(
                  fontSize: 11,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            Text(
              'Stock: ${variant.account.currentStock}',
              style: TextStyle(
                fontSize: 11,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuantityField(
    int index,
    _VariantEntryRowState row,
    bool hasQty, {
    String? labelText,
  }) {
    return FocusTraversalOrder(
      order: NumericFocusOrder((index * 2).toDouble()),
      child: TextField(
        key: ValueKey('variant_entry_qty_$index'),
        controller: row.qtyController,
        focusNode: row.qtyFocus,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        textAlign: TextAlign.center,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
        ],
        onChanged: (_) => setState(() {}),
        style: TextStyle(
          fontSize: 15,
          fontWeight: hasQty ? FontWeight.w700 : FontWeight.w500,
        ),
        decoration: InputDecoration(
          labelText: labelText,
          hintText: '0',
          isDense: true,
          filled: hasQty,
          fillColor: Colors.amber.shade200.withValues(alpha: 0.45),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }

  Widget _buildCostField(
    int index,
    _VariantEntryRowState row, {
    String? labelText,
  }) {
    return FocusTraversalOrder(
      order: NumericFocusOrder((index * 2 + 1).toDouble()),
      child: TextField(
        key: ValueKey('variant_entry_cost_$index'),
        controller: row.costController,
        focusNode: row.costFocus,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
        ),
        textInputAction: TextInputAction.next,
        textAlign: TextAlign.right,
        inputFormatters: const [
          DecimalTextInputFormatter(),
        ],
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontSize: 15),
        decoration: InputDecoration(
          labelText: labelText,
          hintText: '0.00',
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }

  Widget _buildVariantsTable(
    BuildContext context,
    ColorScheme colorScheme,
    List<String> axes,
  ) {
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final useTwoTierMobileRow = isMobile && !_useSameCost;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!useTwoTierMobileRow) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                const Expanded(
                  flex: 3,
                  child: Text(
                    'Variante',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 12),
                const SizedBox(
                  width: 104,
                  child: Text(
                    'Cantidad',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
                if (!_useSameCost) ...[
                  const SizedBox(width: 12),
                  const SizedBox(
                    width: 124,
                    child: Text(
                      'Costo unitario',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: colorScheme.outlineVariant),
        ],
        Flexible(
          child: FocusTraversalGroup(
            policy: OrderedTraversalPolicy(),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              itemCount: _rows.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                color: colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
              itemBuilder: (context, index) {
                final row = _rows[index];
                final variant = row.variant;
                final hasQty = _parseQuantity(row.qtyController.text) > 0;

                return DecoratedBox(
                  decoration: BoxDecoration(
                    color: hasQty
                        ? Colors.amber.shade200.withValues(alpha: 0.3)
                        : Colors.transparent,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 6,
                    ),
                    child: useTwoTierMobileRow
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildVariantInfo(colorScheme, variant, axes),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildQuantityField(
                                      index,
                                      row,
                                      hasQty,
                                      labelText: 'Cantidad',
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _buildCostField(
                                      index,
                                      row,
                                      labelText: 'Costo unitario',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: _buildVariantInfo(
                                  colorScheme,
                                  variant,
                                  axes,
                                ),
                              ),
                              const SizedBox(width: 12),
                              SizedBox(
                                width: 104,
                                child: _buildQuantityField(index, row, hasQty),
                              ),
                              if (!_useSameCost) ...[
                                const SizedBox(width: 12),
                                SizedBox(
                                  width: 124,
                                  child: _buildCostField(index, row),
                                ),
                              ],
                            ],
                          ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
