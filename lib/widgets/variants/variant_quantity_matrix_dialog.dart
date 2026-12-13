import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:kardex_business/kardex_business.dart';

import 'variant_list_table.dart';
import 'variant_matrix_grid.dart';
import 'variant_mobile_list.dart';
import 'variant_quantity_selection.dart';
import 'variant_selection_summary_bar.dart';

/// Abre el diálogo de selección multi-variante para un producto padre.
///
/// Retorna una lista de [VariantQuantitySelection] con todas las variantes cuya
/// cantidad ingresada sea mayor que cero, o `null` si el usuario cancela.
Future<List<VariantQuantitySelection>?> showVariantQuantityMatrixDialog(
  BuildContext context, {
  required ProductInDbInBranch parentProduct,
  List<ProductInDbInBranch>? variants,
  int priceLevel = 1,
  bool restrictStock = true,
  bool allowNegativeStock = false,
  String confirmLabel = 'Agregar',
}) {
  return showDialog<List<VariantQuantitySelection>>(
    context: context,
    builder: (context) => VariantQuantityMatrixDialog(
      parentProduct: parentProduct,
      variants: variants ?? parentProduct.children,
      priceLevel: priceLevel,
      restrictStock: restrictStock,
      allowNegativeStock: allowNegativeStock,
      confirmLabel: confirmLabel,
    ),
  );
}

class VariantQuantityMatrixDialog extends StatefulWidget {
  const VariantQuantityMatrixDialog({
    super.key,
    required this.parentProduct,
    required this.variants,
    this.priceLevel = 1,
    this.restrictStock = true,
    this.allowNegativeStock = false,
    this.confirmLabel = 'Agregar',
  });

  final ProductInDbInBranch parentProduct;
  final List<ProductInDbInBranch> variants;
  final int priceLevel;
  final bool restrictStock;
  final bool allowNegativeStock;
  final String confirmLabel;

  @override
  State<VariantQuantityMatrixDialog> createState() =>
      _VariantQuantityMatrixDialogState();
}

class _VariantQuantityMatrixDialogState
    extends State<VariantQuantityMatrixDialog> {
  final Map<String, int> _quantities = {};

  List<ProductInDbInBranch> get _activeVariants => widget.variants
      .where((v) => v.isActive && !v.isDeleted)
      .toList(growable: false);

  void _updateQuantity(String variantId, int quantity) {
    setState(() {
      if (quantity <= 0) {
        _quantities.remove(variantId);
      } else {
        _quantities[variantId] = quantity;
      }
    });
  }

  List<VariantQuantitySelection> _buildSelections() {
    final selections = <VariantQuantitySelection>[];
    for (final variant in _activeVariants) {
      final qty = _quantities[variant.id] ?? 0;
      if (qty <= 0) continue;
      final unitPrice = VariantQuantitySelection.resolveUnitPrice(
        variant,
        widget.priceLevel,
      );
      selections.add(
        VariantQuantitySelection(
          product: variant,
          quantity: qty,
          unitPrice: unitPrice,
          priceLevel: widget.priceLevel,
        ),
      );
    }
    return selections;
  }

  String _formatPriceRange(VariantPriceRange? range) {
    if (range == null) return '';
    final minStr = NumberFormatter.convertToMoneyLike(range.minPrice);
    if (range.isSinglePrice) return minStr;
    final maxStr = NumberFormatter.convertToMoneyLike(range.maxPrice);
    return '$minStr – $maxStr';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final activeVariants = _activeVariants;
    final selections = _buildSelections();
    final totalUnits = selections.fold<int>(0, (sum, s) => sum + s.quantity);
    final totalAmount = selections.fold<int>(0, (sum, s) => sum + s.subtotal);
    final totalStock = ProductVariantPolicy.computeParentTotalStock(
      activeVariants,
    );
    final priceRange = ProductVariantPolicy.computeParentPriceRange(
      activeVariants,
      priceLevel: widget.priceLevel,
    );
    final priceRangeLabel = _formatPriceRange(priceRange);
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
                Padding(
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
                                  'Stock total: $totalStock',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                if (priceRangeLabel.isNotEmpty)
                                  Text(
                                    priceRangeLabel,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.primary,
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
                ),
                Divider(height: 1, color: colorScheme.outlineVariant),
                Flexible(
                  child: activeVariants.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(
                            child: Text(
                              'Este producto no tiene variantes activas.',
                            ),
                          ),
                        )
                      : isMobile
                          ? VariantMobileList(
                              axisOrder: axes,
                              variants: activeVariants,
                              quantities: _quantities,
                              priceLevel: widget.priceLevel,
                              restrictStock: widget.restrictStock,
                              allowNegativeStock: widget.allowNegativeStock,
                              onQuantityChanged: _updateQuantity,
                            )
                          : axes.length == 2
                              ? VariantMatrixGrid(
                                  rowAxis: axes[0],
                                  columnAxis: axes[1],
                                  variants: activeVariants,
                                  quantities: _quantities,
                                  restrictStock: widget.restrictStock,
                                  allowNegativeStock: widget.allowNegativeStock,
                                  priceLevel: widget.priceLevel,
                                  showUnitPrice:
                                      priceRange != null &&
                                      !priceRange.isSinglePrice,
                                  onQuantityChanged: _updateQuantity,
                                )
                              : VariantListTable(
                                  axisOrder: axes,
                                  variants: activeVariants,
                                  quantities: _quantities,
                                  priceLevel: widget.priceLevel,
                                  restrictStock: widget.restrictStock,
                                  allowNegativeStock: widget.allowNegativeStock,
                                  onQuantityChanged: _updateQuantity,
                                ),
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
}
