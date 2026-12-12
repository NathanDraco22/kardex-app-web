import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/src/tools/row_color_tool.dart';
import 'package:kardex_app_front/widgets/super_widgets/image_viewer_widget.dart';
import 'package:kardex_business/kardex_business.dart';

class PurchaseEntryItemCards extends StatelessWidget {
  const PurchaseEntryItemCards({super.key, required this.entry});

  final PurchaseEntryInDb entry;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var index = 0; index < entry.items.length; index++) ...[
            _ItemCard(
              item: entry.items[index],
              index: index,
            ),
            if (index < entry.items.length - 1)
              const Divider(
                height: 1,
                thickness: 1,
                color: Color(0xFFE2E8F0),
              ),
          ],
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item, required this.index});

  final PurchaseEntryItem item;
  final int index;

  @override
  Widget build(BuildContext context) {
    final factor = UnitConversionTool.ensureSafeFactor(item.conversionFactor);
    final priceFactor = UnitConversionTool.ensureSafeFactor(item.priceUnitFactor);
    final unitName = item.unitName ?? item.baseUnitName ?? 'Unidad';
    final baseUnitName = item.baseUnitName ?? unitName;
    final priceUnitName = item.priceUnitName ?? unitName;
    final displayUnitCost = UnitConversionTool.toDisplayPriceOrCost(
      item.cost,
      factor,
      priceUnitFactor: priceFactor,
    );
    final displayUnitCostText = item.costDecimal != null
        ? NumberFormatter.convertCentsDecimalToMoneyLike(
            PurchaseEntryPricingPolicy.toDisplayCostDecimal(
              item.costDecimal!,
              factor,
              priceUnitFactor: priceFactor,
            ),
          )
        : NumberFormatter.convertToMoneyLike(displayUnitCost);
    final totalQuantity =
        item.totalQuantity > 0 ? item.totalQuantity : item.quantity + item.bonusQuantity;
    final costs = PurchaseEntryPricingPolicy.effectiveCostPresentations(
      finalLineTotal: item.finalLineTotal,
      totalQuantityBase: totalQuantity,
      conversionFactor: factor,
      priceUnitFactor: priceFactor,
      baseUnitName: baseUnitName,
      priceUnitName: priceUnitName,
      selectedUnitName: unitName,
      effectiveBaseUnitCost: item.effectiveBaseUnitCost,
      effectivePriceUnitCost: item.effectivePriceUnitCost,
    );
    final primaryCost = costs.firstWhere((cost) => cost.isPrimary);
    final extraCosts = costs.where((cost) => !cost.isPrimary).toList();

    return Container(
      padding: const EdgeInsets.all(10),
      color: RowColorTool.getRowColor(index),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ImageViewerWidget(
                imageUrls: item.imageUrl != null && item.imageUrl!.isNotEmpty
                    ? [item.imageUrl!]
                    : [],
                width: 46,
                height: 46,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.code ?? '-',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Colors.grey,
                      ),
                    ),
                    Text(
                      item.productName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${item.brandName ?? ''} · $unitName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _InfoPill(
                  label: 'Cantidad',
                  value: UnitConversionTool.formatQuantity(
                    UnitConversionTool.toDisplayQuantity(
                      item.quantity,
                      factor,
                    ),
                  ),
                ),
              ),
              if (item.bonusQuantity > 0) ...[
                const SizedBox(width: 6),
                Expanded(
                  child: _InfoPill(
                    label: 'Bonificación',
                    value: UnitConversionTool.formatQuantity(
                      UnitConversionTool.toDisplayQuantity(
                        item.bonusQuantity,
                        factor,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              Expanded(
                child: _InfoPill(
                  label: 'Costo',
                  value: displayUnitCostText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _InfoPill(
                  label: 'Costo final / ${primaryCost.label}',
                  value: NumberFormatter.convertToMoneyLike(primaryCost.value),
                  emphasized: true,
                ),
              ),
              if (item.discountType != PurchaseDiscountType.none) ...[
                const SizedBox(width: 6),
                Expanded(
                  child: _InfoPill(
                    label: 'Descuento',
                    value: _formatDiscount(item),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              Expanded(
                child: _InfoPill(
                  label: 'Subtotal',
                  value: NumberFormatter.convertToMoneyLike(item.netLineTotal),
                  emphasized: true,
                ),
              ),
            ],
          ),
          if (extraCosts.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                for (var index = 0; index < extraCosts.length; index++) ...[
                  if (index > 0) const SizedBox(width: 6),
                  Expanded(
                    child: _InfoPill(
                      label: 'Costo final / ${extraCosts[index].label}',
                      value: NumberFormatter.convertToMoneyLike(
                        extraCosts[index].value,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
          if (item.updatedSalePrice != null) ...[
            const SizedBox(height: 6),
            _InfoPill(
              label: 'Precio de venta actualizado / ${item.priceUnitName ?? unitName}',
              value: NumberFormatter.convertToMoneyLike(item.updatedSalePrice!),
              color: Colors.amber.shade800,
            ),
          ],
        ],
      ),
    );
  }

  String _formatDiscount(PurchaseEntryItem item) {
    return switch (item.discountType) {
      PurchaseDiscountType.percentage => '${item.discountValue}%',
      PurchaseDiscountType.amount =>
        NumberFormatter.convertToMoneyLike(item.discountValue),
      PurchaseDiscountType.none => '—',
    };
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.label,
    required this.value,
    this.emphasized = false,
    this.color,
  });

  final String label;
  final String value;
  final bool emphasized;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: emphasized ? FontWeight.w900 : FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
