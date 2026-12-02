import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/src/tools/row_color_tool.dart';
import 'package:kardex_app_front/widgets/super_widgets/image_viewer_widget.dart';
import 'package:kardex_business/kardex_business.dart';

class PurchaseEntryItemTable extends StatelessWidget {
  const PurchaseEntryItemTable({
    super.key,
    required this.entry,
  });

  final PurchaseEntryInDb entry;

  bool get _showBonus => entry.items.any((item) => item.bonusQuantity > 0);
  bool get _showDiscount =>
      entry.items.any((item) => item.discountType != PurchaseDiscountType.none);
  bool get _showSalePrice =>
      entry.items.any((item) => item.previousSalePrice > 0 || item.updatedSalePrice != null);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const minWidth = 1040.0;
        if (constraints.maxWidth >= minWidth) {
          return _buildCard();
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: minWidth,
            height: constraints.maxHeight,
            child: _buildCard(),
          ),
        );
      },
    );
  }

  Widget _buildCard() {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            _Header(
              showBonus: _showBonus,
              showDiscount: _showDiscount,
              showSalePrice: _showSalePrice,
            ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                itemCount: entry.items.length,
                itemBuilder: (context, index) {
                  return _ItemRow(
                    item: entry.items[index],
                    index: index,
                    showBonus: _showBonus,
                    showDiscount: _showDiscount,
                    showSalePrice: _showSalePrice,
                  );
                },
              ),
            ),
            const Divider(height: 0),
            _Footer(entry: entry),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.showBonus,
    required this.showDiscount,
    required this.showSalePrice,
  });

  final bool showBonus;
  final bool showDiscount;
  final bool showSalePrice;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          const Flexible(
            flex: 3,
            fit: FlexFit.tight,
            child: Text('Producto'),
          ),
          const Flexible(
            flex: 1,
            fit: FlexFit.tight,
            child: Center(child: Text('Unidad')),
          ),
          const Flexible(
            flex: 1,
            fit: FlexFit.tight,
            child: Center(child: Text('Cantidad')),
          ),
          if (showBonus)
            const Flexible(
              flex: 1,
              fit: FlexFit.tight,
              child: Center(child: Text('Bonif.')),
            ),
          const Flexible(
            flex: 1,
            fit: FlexFit.tight,
            child: Center(child: Text('Costo Unit.')),
          ),
          if (showDiscount)
            const Flexible(
              flex: 1,
              fit: FlexFit.tight,
              child: Center(child: Text('Desc.')),
            ),
          const Flexible(
            flex: 1,
            fit: FlexFit.tight,
            child: Center(child: Text('Costo Final')),
          ),
          const Flexible(
            flex: 1,
            fit: FlexFit.tight,
            child: Center(child: Text('Subtotal')),
          ),
          if (showSalePrice)
            const Flexible(
              flex: 1,
              fit: FlexFit.tight,
              child: Center(child: Text('Precio Venta')),
            ),
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    required this.item,
    required this.index,
    required this.showBonus,
    required this.showDiscount,
    required this.showSalePrice,
  });

  final PurchaseEntryItem item;
  final int index;
  final bool showBonus;
  final bool showDiscount;
  final bool showSalePrice;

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
    final secondaryCosts = costs.where((cost) => !cost.isPrimary).toList();
    final costSubtitle = secondaryCosts.isEmpty
        ? primaryCost.label
        : '${primaryCost.label} · '
            '${secondaryCosts.map((cost) => '${NumberFormatter.convertToMoneyLike(cost.value)} / ${cost.label}').join(' · ')}';

    return Ink(
      color: RowColorTool.getRowColor(index),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      height: 76,
      child: Row(
        children: [
          Flexible(
            flex: 3,
            fit: FlexFit.tight,
            child: Row(
              children: [
                ImageViewerWidget(
                  imageUrls:
                      item.imageUrl != null && item.imageUrl!.isNotEmpty
                          ? [item.imageUrl!]
                          : [],
                  width: 40,
                  height: 40,
                  borderRadius: BorderRadius.circular(8),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.code ?? '-',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        item.productName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        item.brandName ?? '',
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
          ),
          Flexible(
            fit: FlexFit.tight,
            child: Center(
              child: Text(
                unitName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: factor > 1 ? Colors.blue.shade700 : Colors.black87,
                ),
              ),
            ),
          ),
          Flexible(
            fit: FlexFit.tight,
            child: _CenterText(
              UnitConversionTool.formatQuantity(
                UnitConversionTool.toDisplayQuantity(item.quantity, factor),
              ),
            ),
          ),
          if (showBonus)
            Flexible(
              fit: FlexFit.tight,
              child: _CenterText(
                UnitConversionTool.formatQuantity(
                  UnitConversionTool.toDisplayQuantity(
                    item.bonusQuantity,
                    factor,
                  ),
                ),
              ),
            ),
          Flexible(
            fit: FlexFit.tight,
            child: _MoneyCell(
              value: displayUnitCost,
              subtitle: factor != priceFactor
                  ? '= ${NumberFormatter.convertToMoneyLike(item.cost)} / $priceUnitName'
                  : null,
              subtitleFirst: false,
            ),
          ),
          if (showDiscount)
            Flexible(
              fit: FlexFit.tight,
              child: Center(
                child: Text(
                  _formatDiscount(item),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          Flexible(
            fit: FlexFit.tight,
            child: _MoneyCell(
              value: primaryCost.value,
              subtitle: costSubtitle,
              subtitleFirst: false,
              bold: true,
            ),
          ),
          Flexible(
            fit: FlexFit.tight,
            child: _MoneyCell(value: item.netLineTotal, bold: true),
          ),
          if (showSalePrice)
            Flexible(
              fit: FlexFit.tight,
              child: _MoneyCell(
                value: item.updatedSalePrice ?? item.previousSalePrice,
                subtitle: '${item.updatedSalePrice != null ? 'Modificado' : 'Nivel ${item.selectedPriceLevel}'} · $priceUnitName',
                subtitleFirst: false,
                subtitleColor: item.updatedSalePrice != null
                    ? Colors.amber.shade800
                    : Colors.grey.shade600,
              ),
            ),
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

class _Footer extends StatelessWidget {
  const _Footer({required this.entry});

  final PurchaseEntryInDb entry;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Productos: ${entry.items.length}',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const SizedBox(width: 32),
            const Text(
              'Subtotal: ',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            Text(
              NumberFormatter.convertToMoneyLike(entry.itemsSubtotal),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            if (entry.invoiceDiscountPercent > 0) ...[
              const SizedBox(width: 16),
              Text(
                'Desc. factura (${entry.invoiceDiscountPercent.toStringAsFixed(2)}%): ',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
              Text(
                NumberFormatter.convertToMoneyLike(entry.invoiceDiscountAmount),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: Colors.red.shade700,
                ),
              ),
            ],
            if (entry.additionalDiscountPercent > 0) ...[
              const SizedBox(width: 16),
              Text(
                'Desc. adicional (${entry.additionalDiscountPercent.toStringAsFixed(2)}%): ',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
              Text(
                NumberFormatter.convertToMoneyLike(entry.additionalDiscountAmount),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: Colors.red.shade700,
                ),
              ),
            ],
            const SizedBox(width: 24),
            const Text(
              'Total: ',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Text(
              NumberFormatter.convertToMoneyLike(entry.total),
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

class _CenterText extends StatelessWidget {
  const _CenterText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
      ),
    );
  }
}

class _MoneyCell extends StatelessWidget {
  const _MoneyCell({
    required this.value,
    this.subtitle,
    this.subtitleFirst = true,
    this.subtitleColor,
    this.bold = false,
  });

  final int value;
  final String? subtitle;
  final bool subtitleFirst;
  final Color? subtitleColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final subtitleWidget = subtitle == null
        ? null
        : Text(
            subtitle!,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              height: 1.2,
              color: subtitleColor ?? Colors.grey.shade600,
            ),
          );

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (subtitleFirst && subtitleWidget != null) subtitleWidget,
          Text(
            NumberFormatter.convertToMoneyLike(value),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
          if (!subtitleFirst && subtitleWidget != null) subtitleWidget,
        ],
      ),
    );
  }
}
