import 'package:material_ui/material_ui.dart';
import 'package:kardex_business/kardex_business.dart';

import 'variant_attributes_chips.dart';
import 'variant_cell_input.dart';
import 'variant_quantity_selection.dart';

/// Tabla vertical para productos con 1 eje de variante (o fallback tabular).
class VariantListTable extends StatelessWidget {
  const VariantListTable({
    super.key,
    required this.axisOrder,
    required this.variants,
    required this.quantities,
    required this.priceLevel,
    required this.restrictStock,
    required this.allowNegativeStock,
    required this.onQuantityChanged,
  });

  final List<String> axisOrder;
  final List<ProductInDbInBranch> variants;
  final Map<String, int> quantities;
  final int priceLevel;
  final bool restrictStock;
  final bool allowNegativeStock;
  final void Function(String variantId, int quantity) onQuantityChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.all(12),
      itemCount: variants.length,
      separatorBuilder: (_, _) => Divider(
        height: 1,
        color: colorScheme.outlineVariant.withValues(alpha: 0.4),
      ),
      itemBuilder: (context, index) {
        final variant = variants[index];
        final available = variant.account.availableStock;
        final enabled = variant.isActive &&
            !variant.isDeleted &&
            (!restrictStock || allowNegativeStock || available > 0);
        final maxQuantity = restrictStock && !allowNegativeStock
            ? (available > 0 ? available : 0)
            : null;
        final unitPrice = VariantQuantitySelection.resolveUnitPrice(
          variant,
          priceLevel,
        );
        final priceDisplay = NumberFormatter.convertToMoneyLike(unitPrice);

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    VariantAttributesChips(
                      attributes: variant.variantAttributes,
                      axisOrder: axisOrder,
                    ),
                    if (variant.code.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        variant.code,
                        style: TextStyle(
                          fontSize: 11,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 90,
                child: Text(
                  priceDisplay,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 96,
                child: VariantCellInput(
                  key: ValueKey('variant_cell_${variant.id}'),
                  quantity: quantities[variant.id] ?? 0,
                  availableStock: available,
                  enabled: enabled,
                  maxQuantity: maxQuantity,
                  onChanged: (qty) => onQuantityChanged(variant.id, qty),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
