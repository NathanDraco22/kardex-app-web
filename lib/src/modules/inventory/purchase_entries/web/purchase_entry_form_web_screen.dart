import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/models/purchase_product_result.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/purchase_entry_form_actions.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/purchase_entry_mediator.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/widgets/purchase_entry_editor_table.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/widgets/purchase_entry_header_fields.dart';
import 'package:kardex_app_front/widgets/buttons/elevated_ctrl_button.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';

class PurchaseEntryFormWebScreen extends StatelessWidget {
  const PurchaseEntryFormWebScreen({
    super.key,
    required this.editingEntry,
    required this.isEditing,
  });

  final PurchaseEntryInDb? editingEntry;
  final bool isEditing;

  @override
  Widget build(BuildContext context) {
    return ShortcutContainer(
      child: _WebScaffold(
        editingEntry: editingEntry,
        isEditing: isEditing,
      ),
    );
  }
}

class _WebScaffold extends StatelessWidget {
  const _WebScaffold({required this.editingEntry, required this.isEditing});

  final PurchaseEntryInDb? editingEntry;
  final bool isEditing;

  @override
  Widget build(BuildContext context) {
    final viewController = PurchaseEntryMediator.watch(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar Compra' : 'Nueva Compra'),
        leading: IconButton(
          onPressed: () async {
            if (!viewController.hasAnyData) {
              context.pop();
              return;
            }
            final result = await DialogManager.confirmActionDialog(
              context,
              '¿Deseas salir sin guardar? (Perderás los cambios)',
            );
            if (result != true) return;
            if (!context.mounted) return;
            context.pop();
          },
          icon: const Icon(Icons.arrow_back),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: ElevatedCtrlButton(
              hotKey: 'G',
              onPressed: viewController.canSave
                  ? () => savePurchaseEntryAction(
                        context,
                        editingEntry: editingEntry,
                      )
                  : null,
              icon: Icons.save,
              label: 'Guardar Pendiente',
            ),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 230,
                child: PurchaseEntryHeaderFields(
                  viewController: viewController,
                  isEditing: isEditing,
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                fit: FlexFit.tight,
                child: PurchaseEntryEditorTable(
                  viewController: viewController,
                  onAddProduct: () => addPurchaseEntryProductAction(context),
                  onEditRow: (row) =>
                      openPurchaseEntryProductAction(context, row.product),
                  onRemoveRow: (row) => _removeRow(context, row),
                ),
              ),
            ],
          ),
        ),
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
