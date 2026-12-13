import 'package:material_ui/material_ui.dart';
import 'package:kardex_business/kardex_business.dart';

import 'variant_attributes_chips.dart';
import 'variant_quantity_selection.dart';

/// Lista compacta con botones `- / +` para selección de variantes en móvil.
class VariantMobileList extends StatelessWidget {
  const VariantMobileList({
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
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final variant = variants[index];
        final qty = quantities[variant.id] ?? 0;
        final available = variant.account.availableStock;
        final enabled = variant.isActive &&
            !variant.isDeleted &&
            (!restrictStock || allowNegativeStock || available > 0);
        final maxQuantity = restrictStock && !allowNegativeStock
            ? (available > 0 ? available : 0)
            : null;
        final canIncrement =
            enabled && (maxQuantity == null || qty < maxQuantity);
        final canDecrement = qty > 0;
        final unitPrice = VariantQuantitySelection.resolveUnitPrice(
          variant,
          priceLevel,
        );
        final priceDisplay = NumberFormatter.convertToMoneyLike(unitPrice);

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: qty > 0
                ? colorScheme.primaryContainer.withValues(alpha: 0.3)
                : colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: qty > 0
                  ? colorScheme.primary
                  : colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    VariantAttributesChips(
                      attributes: variant.variantAttributes,
                      axisOrder: axisOrder,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$priceDisplay · ${enabled ? 'Disp: $available' : 'Sin stock'}',
                      style: TextStyle(
                        fontSize: 12,
                        color: enabled
                            ? colorScheme.onSurfaceVariant
                            : colorScheme.error,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton.outlined(
                    visualDensity: VisualDensity.compact,
                    onPressed: canDecrement
                        ? () => onQuantityChanged(variant.id, qty - 1)
                        : null,
                    icon: const Icon(Icons.remove, size: 18),
                  ),
                  SizedBox(
                    width: 34,
                    child: Text(
                      '$qty',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight:
                            qty > 0 ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    visualDensity: VisualDensity.compact,
                    onPressed: canIncrement
                        ? () => onQuantityChanged(variant.id, qty + 1)
                        : null,
                    icon: const Icon(Icons.add, size: 18),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
