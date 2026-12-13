import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:kardex_business/kardex_business.dart';

import 'variant_cell_input.dart';
import 'variant_quantity_selection.dart';

/// Matriz 2D para productos con 2 ejes de variantes (por ejemplo: Talla × Color).
///
/// Soporta scroll horizontal y vertical, navegación con teclas de flecha/Enter
/// entre celdas habilitadas y celdas vacías (`—`) para combinaciones inexistentes.
class VariantMatrixGrid extends StatefulWidget {
  const VariantMatrixGrid({
    super.key,
    required this.rowAxis,
    required this.columnAxis,
    required this.variants,
    required this.quantities,
    required this.restrictStock,
    required this.allowNegativeStock,
    required this.onQuantityChanged,
    this.priceLevel = 1,
    this.showUnitPrice = false,
  });

  final String rowAxis;
  final String columnAxis;
  final List<ProductInDbInBranch> variants;
  final Map<String, int> quantities;
  final bool restrictStock;
  final bool allowNegativeStock;
  final void Function(String variantId, int quantity) onQuantityChanged;
  final int priceLevel;
  final bool showUnitPrice;

  @override
  State<VariantMatrixGrid> createState() => _VariantMatrixGridState();
}

class _VariantMatrixGridState extends State<VariantMatrixGrid> {
  final Map<String, FocusNode> _focusNodes = {};
  final ScrollController _horizontalController = ScrollController();
  final ScrollController _verticalController = ScrollController();

  @override
  void dispose() {
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    _horizontalController.dispose();
    _verticalController.dispose();
    super.dispose();
  }

  FocusNode _focusNodeFor(String variantId) {
    return _focusNodes.putIfAbsent(variantId, FocusNode.new);
  }

  bool _isVariantEnabled(ProductInDbInBranch variant) {
    if (!variant.isActive || variant.isDeleted) return false;
    if (widget.restrictStock && !widget.allowNegativeStock) {
      return variant.account.availableStock > 0;
    }
    return true;
  }

  void _navigateFrom({
    required int rowIndex,
    required int colIndex,
    required LogicalKeyboardKey key,
    required List<String> rowValues,
    required List<String> colValues,
    required Map<String, ProductInDbInBranch> cellMap,
  }) {
    final rowDelta = switch (key) {
      LogicalKeyboardKey.arrowUp => -1,
      LogicalKeyboardKey.arrowDown || LogicalKeyboardKey.enter => 1,
      _ => 0,
    };
    final colDelta = switch (key) {
      LogicalKeyboardKey.arrowLeft => -1,
      LogicalKeyboardKey.arrowRight => 1,
      _ => 0,
    };

    var r = rowIndex + rowDelta;
    var c = colIndex + colDelta;
    while (r >= 0 && r < rowValues.length && c >= 0 && c < colValues.length) {
      final candidate = cellMap['${rowValues[r]}||${colValues[c]}'];
      if (candidate != null && _isVariantEnabled(candidate)) {
        _focusNodeFor(candidate.id).requestFocus();
        return;
      }
      r += rowDelta;
      c += colDelta;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final rowValues = <String>[];
    final colValues = <String>[];
    final cellMap = <String, ProductInDbInBranch>{};

    String axisValue(Map<String, String> attrs, String axis) {
      final direct = attrs[axis];
      if (direct != null) return direct.trim();
      final lowerAxis = axis.trim().toLowerCase();
      for (final entry in attrs.entries) {
        if (entry.key.trim().toLowerCase() == lowerAxis) {
          return entry.value.trim();
        }
      }
      return '';
    }

    for (final variant in widget.variants) {
      final rowVal = axisValue(variant.variantAttributes, widget.rowAxis);
      final colVal = axisValue(variant.variantAttributes, widget.columnAxis);
      if (rowVal.isEmpty || colVal.isEmpty) continue;
      if (!rowValues.contains(rowVal)) rowValues.add(rowVal);
      if (!colValues.contains(colVal)) colValues.add(colVal);
      cellMap['$rowVal||$colVal'] = variant;
    }

    if (rowValues.isEmpty || colValues.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No hay combinaciones disponibles para este producto.'),
        ),
      );
    }

    const rowHeaderWidth = 130.0;
    const cellWidth = 96.0;

    return Scrollbar(
      controller: _verticalController,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _verticalController,
        child: Scrollbar(
          controller: _horizontalController,
          thumbVisibility: true,
          notificationPredicate: (n) => n.depth == 0,
          child: SingleChildScrollView(
            controller: _horizontalController,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: Table(
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              columnWidths: {
                0: const FixedColumnWidth(rowHeaderWidth),
                for (var i = 0; i < colValues.length; i++)
                  i + 1: const FixedColumnWidth(cellWidth),
              },
              children: [
                TableRow(
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.6,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      child: Text(
                        '${widget.rowAxis} \\ ${widget.columnAxis}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    for (final colVal in colValues)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 10,
                        ),
                        child: Text(
                          colVal,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
                for (var r = 0; r < rowValues.length; r++)
                  TableRow(
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.4,
                          ),
                        ),
                      ),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Text(
                          rowValues[r],
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      for (var c = 0; c < colValues.length; c++)
                        Padding(
                          padding: const EdgeInsets.all(4),
                          child: _buildCell(
                            context: context,
                            variant: cellMap['${rowValues[r]}||${colValues[c]}'],
                            rowIndex: r,
                            colIndex: c,
                            rowValues: rowValues,
                            colValues: colValues,
                            cellMap: cellMap,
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

  Widget _buildCell({
    required BuildContext context,
    required ProductInDbInBranch? variant,
    required int rowIndex,
    required int colIndex,
    required List<String> rowValues,
    required List<String> colValues,
    required Map<String, ProductInDbInBranch> cellMap,
  }) {
    if (variant == null) {
      return Container(
        height: 70,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest
              .withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          '—',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(
              alpha: 0.5,
            ),
          ),
        ),
      );
    }

    final enabled = _isVariantEnabled(variant);
    final available = variant.account.availableStock;
    final maxQuantity = widget.restrictStock && !widget.allowNegativeStock
        ? (available > 0 ? available : 0)
        : null;
    final priceLabel = widget.showUnitPrice
        ? NumberFormatter.convertToMoneyLike(
            VariantQuantitySelection.resolveUnitPrice(
              variant,
              widget.priceLevel,
            ),
          )
        : null;

    return VariantCellInput(
      key: ValueKey('variant_cell_${variant.id}'),
      quantity: widget.quantities[variant.id] ?? 0,
      availableStock: available,
      enabled: enabled,
      maxQuantity: maxQuantity,
      priceLabel: priceLabel,
      focusNode: _focusNodeFor(variant.id),
      onChanged: (qty) => widget.onQuantityChanged(variant.id, qty),
      onNavigate: (key) => _navigateFrom(
        rowIndex: rowIndex,
        colIndex: colIndex,
        key: key,
        rowValues: rowValues,
        colValues: colValues,
        cellMap: cellMap,
      ),
    );
  }
}
