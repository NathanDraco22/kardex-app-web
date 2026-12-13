part of '../../inventory_entry_screen.dart';

class _ContentSection extends StatelessWidget {
  const _ContentSection();

  @override
  Widget build(BuildContext context) {
    final viewController = InventoryEntryMediator.read(context);
    final tableController = viewController.tableController;
    return InventoryMovementProductTable(
      controller: tableController,
      onAddRowAction: (controller) => addInventoryEntryProductAction(
        context,
        controller,
        isMobile: false,
      ),
      onRemoveRowAction: (controller, row) {
        controller.removeRow(row);
      },
      onUpdateRowAction: (controller, row) => updateInventoryEntryProductAction(
        context,
        controller,
        row,
      ),
    );
  }
}
