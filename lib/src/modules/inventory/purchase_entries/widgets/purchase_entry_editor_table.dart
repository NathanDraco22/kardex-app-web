import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/models/purchase_product_result.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/view_controller.dart';
import 'package:kardex_app_front/src/tools/row_color_tool.dart';
import 'package:kardex_app_front/widgets/buttons/elevated_ctrl_button.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/widgets/display_product_code.dart';
import 'package:kardex_app_front/widgets/super_widgets/image_viewer_widget.dart';
import 'package:kardex_business/kardex_business.dart';

class PurchaseEntryEditorTable extends StatelessWidget {
  const PurchaseEntryEditorTable({
    super.key,
    required this.viewController,
    required this.onAddProduct,
    required this.onEditRow,
    required this.onRemoveRow,
  });

  final PurchaseEntryViewController viewController;
  final Future<void> Function() onAddProduct;
  final ValueChanged<PurchaseProductResult> onEditRow;
  final ValueChanged<PurchaseProductResult> onRemoveRow;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const minWidth = 1080.0;
        if (constraints.maxWidth >= minWidth) {
          return _buildCard(context);
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: minWidth,
            height: constraints.maxHeight,
            child: _buildCard(context),
          ),
        );
      },
    );
  }

  Widget _buildCard(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            _HeaderTable(viewController: viewController),
            const Divider(),
            Expanded(
              child: _RowsList(
                viewController: viewController,
                onAddProduct: onAddProduct,
                onEditRow: onEditRow,
                onRemoveRow: onRemoveRow,
              ),
            ),
            const Divider(height: 0),
            _TableFooter(viewController: viewController),
          ],
        ),
      ),
    );
  }
}

class _HeaderTable extends StatelessWidget {
  const _HeaderTable({required this.viewController});

  final PurchaseEntryViewController viewController;

  @override
  Widget build(BuildContext context) {
    final showBonus = viewController.policy.allowsBonus;
    final showSalePrice = viewController.policy.allowsSalePriceUpdate;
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
          const SizedBox(width: 36),
        ],
      ),
    );
  }
}

class _RowsList extends StatelessWidget {
  const _RowsList({
    required this.viewController,
    required this.onAddProduct,
    required this.onEditRow,
    required this.onRemoveRow,
  });

  final PurchaseEntryViewController viewController;
  final Future<void> Function() onAddProduct;
  final ValueChanged<PurchaseProductResult> onEditRow;
  final ValueChanged<PurchaseProductResult> onRemoveRow;

  @override
  Widget build(BuildContext context) {
    final rows = viewController.rows;

    if (rows.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.shopping_cart_outlined,
              size: 56,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 8),
            const Text('Agrega productos a la compra'),
            const SizedBox(height: 12),
            ElevatedCtrlButton(
              hotKey: '1',
              onPressed: onAddProduct,
              icon: Icons.add,
              label: 'Agregar Producto',
            ),
          ],
        ),
      );
    }

    return ListView(
      children: [
        for (var index = 0; index < rows.length; index++)
          _EditorRow(
            key: ValueKey(rows[index].product.id),
            row: rows[index],
            policy: viewController.policy,
            color: RowColorTool.getRowColor(index),
            onEdit: () => onEditRow(rows[index]),
            onRemove: () => onRemoveRow(rows[index]),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            ElevatedCtrlButton(
              hotKey: '1',
              onPressed: onAddProduct,
              icon: Icons.add,
              label: 'Agregar Producto',
            ),
          ],
        ),
      ],
    );
  }
}

class _EditorRow extends StatelessWidget {
  const _EditorRow({
    super.key,
    required this.row,
    required this.policy,
    required this.color,
    required this.onEdit,
    required this.onRemove,
  });

  final PurchaseProductResult row;
  final PurchaseEntryFeaturePolicy policy;
  final Color color;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final product = row.product;
    final showBonus = policy.allowsBonus;
    final showSalePrice = policy.allowsSalePriceUpdate;
    final costs = row.effectiveCostPresentations;
    final primaryCost = costs.firstWhere((cost) => cost.isPrimary);
    final secondaryCosts = costs.where((cost) => !cost.isPrimary).toList();
    final costSubtitle = secondaryCosts.isEmpty
        ? primaryCost.label
        : '${primaryCost.label} · '
            '${secondaryCosts.map((cost) => '${NumberFormatter.convertToMoneyLike(cost.value)} / ${cost.label}').join(' · ')}';

    return Ink(
      color: color,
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
                  imageUrls: product.image.isNotEmpty ? [product.image] : [],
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
                      DisplayProductCode(product: product),
                      Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        product.brandName,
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
                row.selectedUnitName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: row.selectedUnitIndex > 0
                      ? Colors.blue.shade700
                      : Colors.black87,
                ),
              ),
            ),
          ),
          Flexible(
            fit: FlexFit.tight,
            child: _QuantityCell(text: UnitConversionTool.formatQuantity(row.quantity)),
          ),
          if (showBonus)
            Flexible(
              fit: FlexFit.tight,
              child: _QuantityCell(
                text: UnitConversionTool.formatQuantity(row.bonusQuantity),
              ),
            ),
          Flexible(
            fit: FlexFit.tight,
            child: _MoneyCell(
              value: row.displayUnitCost,
              subtitle: '= ${NumberFormatter.convertToMoneyLike(row.storedUnitCost)} / ${row.priceUnitLabel}',
              subtitleFirst: false,
            ),
          ),
          Flexible(
            fit: FlexFit.tight,
            child: Center(
              child: Text(
                _formatDiscount(row),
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
            child: _MoneyCell(
              value: row.netLineTotal,
              bold: true,
            ),
          ),
          if (showSalePrice)
            Flexible(
              fit: FlexFit.tight,
              child: _MoneyCell(
                value: row.displaySalePrice,
                subtitle: row.salePriceEdited ? 'Modificado' : 'Nivel ${row.selectedPriceLevel}',
                subtitleFirst: false,
                subtitleColor: row.salePriceEdited
                    ? Colors.amber.shade800
                    : Colors.grey.shade600,
              ),
            ),
          SizedBox(
            width: 36,
            child: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              tooltip: 'Opciones',
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'remove') onRemove();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 20),
                      SizedBox(width: 8),
                      Text('Editar línea'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'remove',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, size: 20, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Eliminar línea', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDiscount(PurchaseProductResult row) {
    return switch (row.discountType) {
      PurchaseDiscountType.percentage => '${row.discountValue}%',
      PurchaseDiscountType.amount =>
        NumberFormatter.convertToMoneyLike(row.discountValue),
      PurchaseDiscountType.none => '—',
    };
  }
}

class _QuantityCell extends StatelessWidget {
  const _QuantityCell({required this.text});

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
            maxLines: 2,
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

class _TableFooter extends StatelessWidget {
  const _TableFooter({required this.viewController});

  final PurchaseEntryViewController viewController;

  @override
  Widget build(BuildContext context) {
    final totals = viewController.totals;
    final policy = viewController.policy;

    return SizedBox(
      height: 36,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Productos: ${viewController.productCount}',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 32),
            const Text(
              'Subtotal: ',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            Text(
              NumberFormatter.convertToMoneyLike(totals.itemsSubtotal),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            if (policy.allowsInvoiceDiscount &&
                viewController.invoiceDiscountPercent > 0) ...[
              const SizedBox(width: 16),
              Text(
                'Desc. factura (${viewController.invoiceDiscountPercent.toStringAsFixed(2)}%): ',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              Text(
                NumberFormatter.convertToMoneyLike(
                  totals.invoiceDiscountAmount,
                ),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: Colors.red.shade700,
                ),
              ),
            ],
            if (policy.allowsAdditionalDiscount &&
                viewController.additionalDiscountPercent > 0) ...[
              const SizedBox(width: 16),
              Text(
                'Desc. adicional (${viewController.additionalDiscountPercent.toStringAsFixed(2)}%): ',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              Text(
                NumberFormatter.convertToMoneyLike(
                  totals.additionalDiscountAmount,
                ),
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
              NumberFormatter.convertToMoneyLike(totals.total),
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}
