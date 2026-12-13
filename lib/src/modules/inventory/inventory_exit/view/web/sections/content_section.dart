part of '../inventory_exit_screen_web.dart';

class _ContentSection extends StatelessWidget {
  const _ContentSection();

  @override
  Widget build(BuildContext context) {
    final viewController = InventoryExitMediator.read(context);
    final tableController = viewController.tableController;
    return InventoryMovementProductTable(
      controller: tableController,
      haveExpirationDate: false,
      onAddRowAction: (controller) => addInventoryExitProductAction(
        context,
        controller,
        isMobile: false,
      ),
      onRemoveRowAction: (controller, row) {
        controller.removeRow(row);
      },
      onUpdateRowAction: (controller, row) => updateInventoryExitProductAction(
        context,
        controller,
        row,
      ),
    );
  }
}
