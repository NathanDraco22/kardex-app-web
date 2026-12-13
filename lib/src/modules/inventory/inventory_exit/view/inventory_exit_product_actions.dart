import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/widgets/dialogs/inventory_unit_picker.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/basic_search/search_product_in_branch_delegate.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/basic_search/search_product_in_branch_dialog.dart';
import 'package:kardex_app_front/widgets/variants/variant_quantity_matrix_dialog.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Agrega uno o varios productos (o variantes mediante matriz) a la tabla de
/// salida de inventario.
Future<void> addInventoryExitProductAction(
  BuildContext context,
  ProductTableController controller, {
  required bool isMobile,
}) async {
  final useProductVariants =
      getIt<AppSettingsCubit>().policy.useProductVariants;

  final res = isMobile
      ? await showSearchProductInBranchDelegate(
          context,
          true,
          onlyInventory: true,
          onlyRootProducts: useProductVariants,
          includeChildren: useProductVariants,
        )
      : await showSearchProductInBranchDialog(
          context,
          useAverageCost: true,
          onlyInventory: true,
          onlyRootProducts: useProductVariants,
          includeChildren: useProductVariants,
        );
  if (res == null || !context.mounted) return;

  if (res.isVariantParent) {
    await _openExitVariantsMatrixAction(context, controller, res);
    return;
  }

  if (controller.rows.length > 99) {
    await DialogManager.showErrorDialog(
      context,
      'No se pueden agregar mas de 100 productos',
    );
    return;
  }

  final unit = await showInventoryUnitPicker(context, res);
  if (unit == null) return;

  final productRow = ProductRow(
    product: res,
    quantity: 0,
    unitaryCost: UnitConversionTool.toDisplayPriceOrCost(
      res.account.averageCost,
      unit.conversionFactor,
      priceUnitFactor: res.priceUnitFactor,
    ),
    editableCost: false,
    haveExpirationDate: false,
    selectedUnitIndex: unit.unitIndex,
    conversionFactor: unit.conversionFactor,
    selectedUnitName: unit.unitName,
  );
  controller.addRow(productRow);
}

/// Reemplaza una fila existente en la tabla de salida de inventario (web).
Future<void> updateInventoryExitProductAction(
  BuildContext context,
  ProductTableController controller,
  ProductRow row,
) async {
  final useProductVariants =
      getIt<AppSettingsCubit>().policy.useProductVariants;

  final res = await showSearchProductInBranchDialog(
    context,
    product: row.product is ProductInDbInBranch
        ? row.product as ProductInDbInBranch
        : null,
    useAverageCost: true,
    onlyInventory: true,
    excludeVariantParents: useProductVariants,
  );
  if (res == null || !context.mounted) return;

  final unit = await showInventoryUnitPicker(context, res);
  if (unit == null) return;

  final newProductRow = ProductRow(
    product: res,
    quantity: 0,
    unitaryCost: UnitConversionTool.toDisplayPriceOrCost(
      res.account.averageCost,
      unit.conversionFactor,
      priceUnitFactor: res.priceUnitFactor,
    ),
    editableCost: false,
    haveExpirationDate: false,
    selectedUnitIndex: unit.unitIndex,
    conversionFactor: unit.conversionFactor,
    selectedUnitName: unit.unitName,
  );
  controller.updateRow(row, newProductRow);
}

Future<void> _openExitVariantsMatrixAction(
  BuildContext context,
  ProductTableController controller,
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
      final updatedRow = ProductRow(
        product: existing.product,
        quantity: existing.quantity + selection.quantity.toDouble(),
        unitaryCost: existing.unitaryCost,
        expirationDate: existing.expirationDate,
        editableCost: false,
        haveExpirationDate: false,
        selectedUnitIndex: existing.selectedUnitIndex,
        conversionFactor: existing.conversionFactor,
        selectedUnitName: existing.selectedUnitName,
      );
      controller.updateRow(existing, updatedRow);
      continue;
    }

    if (controller.rows.length > 99) {
      await DialogManager.showErrorDialog(
        context,
        'No se pueden agregar mas de 100 productos',
      );
      return;
    }

    final row = ProductRow(
      product: selection.product,
      quantity: selection.quantity.toDouble(),
      unitaryCost: UnitConversionTool.toDisplayPriceOrCost(
        selection.product.account.averageCost,
        1,
        priceUnitFactor: selection.product.priceUnitFactor,
      ),
      editableCost: false,
      haveExpirationDate: false,
      selectedUnitIndex: 0,
      conversionFactor: 1,
      selectedUnitName: selection.product.unitName,
    );
    controller.addRow(row);
  }
}
