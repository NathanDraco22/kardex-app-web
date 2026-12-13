part of '../create_transfer_screen_web.dart';

class _ContentSection extends StatelessWidget {
  const _ContentSection();

  @override
  Widget build(BuildContext context) {
    final mediator = CreateTransferMediator.read(context)!;
    final tableController = mediator.productTableController;
    return TransferProductTable(
      controller: tableController,
      onAddRowAction: (controller) async {
        final useProductVariants =
            getIt<AppSettingsCubit>().policy.useProductVariants;

        final res = await showSearchProductInBranchDialog(
          context,
          onlyInventory: true,
          onlyRootProducts: useProductVariants,
          includeChildren: useProductVariants,
        );
        if (res == null || !context.mounted) return;

        if (res.isVariantParent && useProductVariants) {
          await openTransferVariantsMatrixAction(
            context,
            controller,
            mediator,
            res,
          );
          return;
        }

        final currentTotalRow = controller.totalRow;
        if (currentTotalRow > 99) {
          await DialogManager.showErrorDialog(context, "No se pueden agregar mas de 100 productos");
          return;
        }
        final unit = await showInventoryUnitPicker(context, res);
        if (unit == null) return;

        final productRow = TransferProductRow(
          product: res,
          quantity: 0,
          unitaryCost: UnitConversionTool.toDisplayPriceOrCost(
            res.account.averageCost,
            unit.conversionFactor,
            priceUnitFactor: res.priceUnitFactor,
          ),
          selectedUnitIndex: unit.unitIndex,
          conversionFactor: unit.conversionFactor,
          selectedUnitName: unit.unitName,
        );
        controller.addRow(productRow);
        mediator.refresh();
      },

      onRemoveRowAction: (controller, row) {
        controller.removeRow(row);
        mediator.refresh();
      },
      onUpdateRowAction: (controller, row) async {
        final useProductVariants =
            getIt<AppSettingsCubit>().policy.useProductVariants;

        final res = await showSearchProductInBranchDialog(
          context,
          product: row.product,
          onlyInventory: true,
          excludeVariantParents: useProductVariants,
        );
        if (res == null) return;
        if (!context.mounted) return;
        final unit = await showInventoryUnitPicker(context, res);
        if (unit == null) return;
        final newProductRow = TransferProductRow(
          product: res,
          quantity: 0,
          unitaryCost: UnitConversionTool.toDisplayPriceOrCost(
            res.account.averageCost,
            unit.conversionFactor,
            priceUnitFactor: res.priceUnitFactor,
          ),
          selectedUnitIndex: unit.unitIndex,
          conversionFactor: unit.conversionFactor,
          selectedUnitName: unit.unitName,
        );
        controller.updateRow(row, newProductRow);
        mediator.refresh();
      },
    );
  }
}

Future<void> openTransferVariantsMatrixAction(
  BuildContext context,
  TransferProductTableController controller,
  CreateTransferMediator mediator,
  ProductInDbInBranch parentProduct,
) async {
  var variants = parentProduct.children;
  if (variants.isEmpty) {
    final branchId = getIt<AuthCubit>().currentBranchId;
    LoadingDialogManager.showLoadingDialog(context);
    try {
      variants = await context.read<ProductsRepository>().getProductVariants(
        parentProduct.id,
        branchId: branchId,
      );
    } catch (error) {
      if (context.mounted) {
        LoadingDialogManager.closeLoadingDialog(context);
        await DialogManager.showErrorDialog(
          context,
          'No se pudieron cargar las variantes: $error',
        );
      }
      return;
    } finally {
      if (context.mounted) {
        LoadingDialogManager.closeLoadingDialog(context);
      }
    }
    if (!context.mounted) return;
  }

  if (variants.isEmpty) {
    await DialogManager.showErrorDialog(
      context,
      'Este producto padre no tiene variantes activas disponibles.',
    );
    return;
  }

  final selections = await showVariantQuantityMatrixDialog(
    context,
    parentProduct: parentProduct,
    variants: variants,
    restrictStock: true,
    confirmLabel: 'Agregar',
  );
  if (selections == null || selections.isEmpty || !context.mounted) return;

  for (final selection in selections) {
    final existingIndex = controller.rows.indexWhere(
      (r) => r.product.id == selection.product.id,
    );
    if (existingIndex != -1) {
      final existing = controller.rows[existingIndex];
      final updatedRow = TransferProductRow(
        product: existing.product,
        quantity: existing.quantity + selection.quantity.toDouble(),
        unitaryCost: existing.unitaryCost,
        expirationDate: existing.expirationDate,
        selectedUnitIndex: existing.selectedUnitIndex,
        conversionFactor: existing.conversionFactor,
        selectedUnitName: existing.selectedUnitName,
      );
      controller.updateRow(existing, updatedRow);
      continue;
    }

    if (controller.totalRow > 99) {
      await DialogManager.showErrorDialog(
        context,
        'No se pueden agregar mas de 100 productos',
      );
      mediator.refresh();
      return;
    }

    final row = TransferProductRow(
      product: selection.product,
      quantity: selection.quantity.toDouble(),
      unitaryCost: UnitConversionTool.toDisplayPriceOrCost(
        selection.product.account.averageCost,
        1,
        priceUnitFactor: selection.product.priceUnitFactor,
      ),
      selectedUnitIndex: 0,
      conversionFactor: 1,
      selectedUnitName: selection.product.unitName,
    );
    controller.addRow(row);
  }
  mediator.refresh();
}
