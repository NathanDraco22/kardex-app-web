import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/models/purchase_product_result.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/purchase_entry_form_actions.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/purchase_entry_mediator.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/view_controller.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/widgets/purchase_entry_header_fields.dart';
import 'package:kardex_app_front/src/tools/row_color_tool.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/widgets/display_product_code.dart';
import 'package:kardex_app_front/widgets/title_label.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';

class PurchaseEntryFormMobileScreen extends StatelessWidget {
  const PurchaseEntryFormMobileScreen({
    super.key,
    required this.editingEntry,
    required this.isEditing,
  });

  final PurchaseEntryInDb? editingEntry;
  final bool isEditing;

  @override
  Widget build(BuildContext context) {
    final viewController = PurchaseEntryMediator.watch(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar Compra' : 'Nueva Compra'),
      ),
      floatingActionButton: Visibility(
        visible: MediaQuery.viewInsetsOf(context).bottom == 0,
        child: FloatingActionButton.extended(
          onPressed: () => addPurchaseEntryProductAction(context),
          icon: const Icon(Icons.add),
          label: const Text('Agregar Producto'),
        ),
      ),
      bottomNavigationBar: _BottomBar(
        viewController: viewController,
        editingEntry: editingEntry,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 100),
        children: [
          PurchaseEntryHeaderFields(
            viewController: viewController,
            isEditing: isEditing,
            compact: true,
          ),
          const SizedBox(height: 8),
          _ItemsCard(viewController: viewController),
        ],
      ),
    );
  }
}

class _ItemsCard extends StatelessWidget {
  const _ItemsCard({required this.viewController});

  final PurchaseEntryViewController viewController;

  @override
  Widget build(BuildContext context) {
    final rows = viewController.rows;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: rows.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'Agrega productos a la compra',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ),
            )
          : Column(
              children: [
                for (var index = 0; index < rows.length; index++) ...[
                  _ItemRow(
                    row: rows[index],
                    policy: viewController.policy,
                    color: RowColorTool.getRowColor(index),
                    onEdit: () => openPurchaseEntryProductAction(
                      context,
                      rows[index].product,
                    ),
                    onRemove: () => _removeRow(context, rows[index]),
                  ),
                  if (index < rows.length - 1)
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

  Future<void> _removeRow(
    BuildContext context,
    PurchaseProductResult row,
  ) async {
    final result = await DialogManager.confirmActionDialog(
      context,
      '¿Deseas eliminar la línea de ${row.product.name}?',
    );
    if (result != true || !context.mounted) return;
    PurchaseEntryMediator.read(context).removeRow(row);
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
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
    final costs = row.effectiveCostPresentations;

    return Container(
      padding: const EdgeInsets.all(10),
      color: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ImageViewerWidget(
                imageUrls: product.image.isNotEmpty ? [product.image] : [],
                width: 46,
                height: 46,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DisplayProductCode(product: product),
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${product.brandName} · ${row.selectedUnitName}',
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
              PopupMenuButton<String>(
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
                        Text(
                          'Eliminar línea',
                          style: TextStyle(color: Colors.red),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _InfoPill(
                  label: 'Cantidad',
                  value: UnitConversionTool.formatQuantity(row.quantity),
                ),
              ),
              if (policy.allowsBonus) ...[
                const SizedBox(width: 6),
                Expanded(
                  child: _InfoPill(
                    label: 'Bonificación',
                    value: UnitConversionTool.formatQuantity(row.bonusQuantity),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              Expanded(
                child: _InfoPill(
                  label: 'Costo',
                  value: NumberFormatter.convertCentsDecimalToMoneyLike(
                    row.displayUnitCostDecimal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var index = 0; index < costs.length; index++) ...[
                if (index > 0) const SizedBox(width: 6),
                Expanded(
                  child: _InfoPill(
                    label: 'Costo final / ${costs[index].label}',
                    value: NumberFormatter.convertToMoneyLike(
                      costs[index].value,
                    ),
                    emphasized: costs[index].isPrimary,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              if (policy.allowsSalePriceUpdate) ...[
                Expanded(
                  child: _InfoPill(
                    label: 'Precio venta / ${row.selectedUnitLabel}',
                    value: NumberFormatter.convertToMoneyLike(
                      row.displaySalePrice,
                    ),
                    color: row.salePriceEdited ? Colors.amber.shade800 : null,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: _InfoPill(
                  label: 'Subtotal',
                  value: NumberFormatter.convertToMoneyLike(row.netLineTotal),
                  emphasized: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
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

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.viewController,
    required this.editingEntry,
  });

  final PurchaseEntryViewController viewController;
  final PurchaseEntryInDb? editingEntry;

  @override
  Widget build(BuildContext context) {
    final totals = viewController.totals;

    return BottomAppBar(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: TitleLabel(
                title: 'Subtotal',
                bigTitle: NumberFormatter.convertToMoneyLike(totals.itemsSubtotal),
              ),
            ),
          ),
          if (totals.taxAmount > 0)
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: TitleLabel(
                  title: viewController.taxDisplayLabel,
                  bigTitle: NumberFormatter.convertToMoneyLike(totals.taxAmount),
                ),
              ),
            ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: TitleLabel(
                title: 'Total',
                bigTitle: NumberFormatter.convertToMoneyLike(totals.total),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: viewController.canSave
                ? () => savePurchaseEntryAction(
                      context,
                      editingEntry: editingEntry,
                    )
                : null,
            icon: const Icon(Icons.save, size: 18),
            label: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}
