import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/adjustment_request/adjustment_request_mediator.dart';
import 'package:kardex_app_front/src/modules/inventory/adjustment_request/cubit/write_adjustment_request_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/adjustment_request/view_controller.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/widgets/dialogs/dialog_manager.dart';
import 'package:kardex_app_front/widgets/dialogs/inventory_unit_picker.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/basic_search/search_product_in_branch_dialog.dart';
import 'package:kardex_app_front/widgets/variants/variant_quantity_matrix_dialog.dart';
import 'package:kardex_business/kardex_business.dart';

Future<void> addAdjustmentRequestProductAction(BuildContext context) async {
  final viewController = AdjustmentRequestMediator.read(context);
  final useProductVariants =
      getIt<AppSettingsCubit>().policy.useProductVariants;

  final product = await showSearchProductInBranchDialog(
    context,
    useAverageCost: true,
    onlyInventory: true,
    onlyRootProducts: useProductVariants,
    includeChildren: useProductVariants,
  );
  if (product == null || !context.mounted) return;

  if (product.isVariantParent && useProductVariants) {
    await _openAdjustmentRequestVariantsMatrixAction(
      context,
      viewController,
      product,
    );
    return;
  }

  if (viewController.containsProduct(product.id)) {
    await DialogManager.showErrorDialog(
      context,
      'El producto ${product.name} ya está incluido en la solicitud.',
    );
    return;
  }

  final unit = await showInventoryUnitPicker(context, product);
  if (unit == null || !context.mounted) return;

  final factor = UnitConversionTool.ensureSafeFactor(unit.conversionFactor);
  final initialCountedBase = product.account.currentStock < 0 ? 0 : product.account.currentStock;
  final countedQuantity = UnitConversionTool.toDisplayQuantity(initialCountedBase, factor).toDouble();

  final row = AdjustmentRequestRow(
    product: product,
    systemStock: product.account.currentStock,
    countedQuantity: countedQuantity,
    selectedUnitIndex: unit.unitIndex,
    conversionFactor: factor,
    selectedUnitName: unit.unitName,
    unitaryCost: UnitConversionTool.toDisplayPriceOrCost(
      product.account.averageCost,
      factor,
      priceUnitFactor: product.priceUnitFactor,
    ),
  );

  final added = viewController.addRow(row);
  if (!added && context.mounted) {
    await DialogManager.showErrorDialog(
      context,
      'El producto ${product.name} ya está incluido en la solicitud.',
    );
  }
}

Future<void> saveAdjustmentRequestAction(
  BuildContext context, {
  AdjustmentRequestInDb? editingRequest,
}) async {
  final viewController = AdjustmentRequestMediator.read(context);
  final validation = viewController.validationMessage;

  if (validation != null) {
    await DialogManager.showErrorDialog(context, validation);
    return;
  }

  final confirm = await DialogManager.slideToConfirmActionDialog(
    context,
    editingRequest == null
        ? '¿Deseas guardar la solicitud de ajuste?'
        : '¿Deseas actualizar la solicitud ${editingRequest.docNumber}?',
  );
  if (confirm != true || !context.mounted) return;

  final writeCubit = context.read<WriteAdjustmentRequestCubit>();

  if (editingRequest == null) {
    final dto = viewController.generateCreateAdjustmentRequest();
    if (dto == null) {
      await DialogManager.showErrorDialog(context, 'No se pudo generar la solicitud.');
      return;
    }
    await writeCubit.create(dto);
    return;
  }

  final dto = viewController.generateUpdateAdjustmentRequest();
  if (dto == null) {
    await DialogManager.showErrorDialog(context, 'No se pudo generar la solicitud.');
    return;
  }
  await writeCubit.update(editingRequest.id, dto);
}

Future<void> _openAdjustmentRequestVariantsMatrixAction(
  BuildContext context,
  AdjustmentRequestViewController viewController,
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
    restrictStock: false,
    confirmLabel: 'Agregar',
  );
  if (selections == null || selections.isEmpty || !context.mounted) return;

  for (final selection in selections) {
    final existingIndex = viewController.rows.indexWhere(
      (r) => r.product.id == selection.product.id,
    );
    if (existingIndex != -1) {
      final existing = viewController.rows[existingIndex];
      existing.countedQuantity += UnitConversionTool.toDisplayQuantity(
        selection.quantity,
        existing.safeFactor,
      ).toDouble();
      viewController.notifyRowChanged();
      continue;
    }

    final row = AdjustmentRequestRow(
      product: selection.product,
      systemStock: selection.product.account.currentStock,
      countedQuantity: selection.quantity.toDouble(),
      selectedUnitIndex: 0,
      conversionFactor: 1,
      selectedUnitName: selection.product.unitName,
      unitaryCost: UnitConversionTool.toDisplayPriceOrCost(
        selection.product.account.averageCost,
        1,
        priceUnitFactor: selection.product.priceUnitFactor,
      ),
    );
    viewController.addRow(row);
  }
}
