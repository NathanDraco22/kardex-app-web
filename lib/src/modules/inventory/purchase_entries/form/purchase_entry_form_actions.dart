import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/cubit/write_purchase_entry_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/dialogs/purchase_product_dialog.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/dialogs/purchase_product_modal.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/models/purchase_product_result.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/purchase_entry_mediator.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/widgets/dialogs/dialog_manager.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/basic_search/search_product_in_branch_dialog.dart';
import 'package:kardex_app_front/widgets/variants/variant_entry_matrix_dialog.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';

/// Construye o actualiza una fila [PurchaseProductResult] a partir de una
/// selección de variante confirmada en [VariantEntryMatrixDialog].
PurchaseProductResult buildPurchaseProductResultFromVariantSelection({
  required VariantEntrySelection selection,
  required PurchaseEntrySettings settings,
  required double invoiceDiscountPercent,
  required double additionalDiscountPercent,
  required String taxName,
  required double taxRate,
  PurchaseProductResult? existing,
}) {
  final variant = selection.product;
  final storedCost = selection.unitCost > 0
      ? selection.unitCost
      : (variant.account.lastCost > 0
          ? variant.account.lastCost
          : variant.account.averageCost);
  final factor = UnitConversionTool.ensureSafeFactor(variant.defaultUnitFactor);
  final displayCost = storedCost > 0
      ? UnitConversionTool.toDisplayPriceOrCost(
          storedCost,
          factor,
          priceUnitFactor: variant.priceUnitFactor,
        )
      : 0;

  if (existing != null) {
    final updated = existing.copy();
    updated.updateHeaderDiscounts(
      invoiceDiscountPercent: invoiceDiscountPercent,
      additionalDiscountPercent: additionalDiscountPercent,
    );
    updated.quantity += selection.quantity.toDouble();
    if (selection.unitCost > 0) {
      final existingFactor = UnitConversionTool.ensureSafeFactor(
        updated.conversionFactor,
      );
      updated.displayUnitCostDecimal = UnitConversionTool.toDisplayPriceOrCost(
        selection.unitCost,
        existingFactor,
        priceUnitFactor: variant.priceUnitFactor,
      ).toDouble();
    }
    return updated;
  }

  return PurchaseProductResult(
    product: variant,
    settings: settings,
    invoiceDiscountPercent: invoiceDiscountPercent,
    additionalDiscountPercent: additionalDiscountPercent,
    taxName: taxName,
    taxRate: taxRate,
    quantity: selection.quantity.toDouble(),
    displayUnitCost: displayCost,
  );
}

Future<void> addPurchaseEntryProductAction(BuildContext context) async {
  final useProductVariants = getIt<AppSettingsCubit>().policy.useProductVariants;
  final product = await showSearchProductInBranchDialog(
    context,
    useAverageCost: true,
    onlyInventory: true,
    onlyRootProducts: useProductVariants,
    includeChildren: useProductVariants,
  );
  if (product == null || !context.mounted) return;

  if (product.isVariantParent) {
    await _openPurchaseEntryVariantsMatrixAction(context, product);
    return;
  }

  await openPurchaseEntryProductAction(context, product);
}

Future<void> _openPurchaseEntryVariantsMatrixAction(
  BuildContext context,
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

  final selections = await showVariantEntryMatrixDialog(
    context,
    parentProduct: parentProduct,
    variants: variants,
    confirmLabel: 'Agregar',
  );
  if (selections == null || selections.isEmpty || !context.mounted) return;

  final viewController = PurchaseEntryMediator.read(context);
  final settings = getIt<AppSettingsCubit>().policy.purchaseEntries;

  for (final selection in selections) {
    final row = buildPurchaseProductResultFromVariantSelection(
      selection: selection,
      settings: settings,
      invoiceDiscountPercent: viewController.invoiceDiscountPercent,
      additionalDiscountPercent: viewController.additionalDiscountPercent,
      taxName: viewController.taxName,
      taxRate: viewController.taxRate,
      existing: viewController.rowForProduct(selection.product.id),
    );
    viewController.addOrReplaceRow(row);
  }
}

Future<void> openPurchaseEntryProductAction(
  BuildContext context,
  ProductInDbInBranch product,
) async {
  final viewController = PurchaseEntryMediator.read(context);
  final settingsCubit = getIt<AppSettingsCubit>();
  final settings = settingsCubit.policy.purchaseEntries;
  final captureExpirationDate =
      settingsCubit.policy.useExpirationDates;
  final existing = viewController.rowForProduct(product.id);

  final result = existing != null
      ? existing.copy()
      : PurchaseProductResult(
          product: product,
          settings: settings,
          invoiceDiscountPercent: viewController.invoiceDiscountPercent,
          additionalDiscountPercent:
              viewController.additionalDiscountPercent,
          taxName: viewController.taxName,
          taxRate: viewController.taxRate,
        );
  if (existing != null) {
    result.updateHeaderDiscounts(
      invoiceDiscountPercent: viewController.invoiceDiscountPercent,
      additionalDiscountPercent:
          viewController.additionalDiscountPercent,
    );
  }

  final updated = context.isMobileOrTablet()
      ? await showPurchaseProductModal(
          context,
          product: product,
          settings: settings,
          result: result,
          invoiceDiscountPercent: viewController.invoiceDiscountPercent,
          additionalDiscountPercent:
              viewController.additionalDiscountPercent,
          taxName: viewController.taxName,
          taxRate: viewController.taxRate,
          captureExpirationDate: captureExpirationDate,
        )
      : await showPurchaseProductDialog(
          context,
          product: product,
          settings: settings,
          result: result,
          invoiceDiscountPercent: viewController.invoiceDiscountPercent,
          additionalDiscountPercent:
              viewController.additionalDiscountPercent,
          taxName: viewController.taxName,
          taxRate: viewController.taxRate,
          captureExpirationDate: captureExpirationDate,
        );

  if (updated == null || !context.mounted) return;
  viewController.addOrReplaceRow(updated);
}

Future<void> savePurchaseEntryAction(
  BuildContext context, {
  PurchaseEntryInDb? editingEntry,
}) async {
  final viewController = PurchaseEntryMediator.read(context);
  final validation = viewController.validationMessage;

  if (validation != null) {
    await DialogManager.showErrorDialog(context, validation);
    return;
  }

  final confirm = await DialogManager.slideToConfirmActionDialog(
    context,
    editingEntry == null
        ? '¿Deseas guardar la compra como pendiente?'
        : '¿Deseas actualizar la compra ${editingEntry.docNumber}?',
  );
  if (confirm != true || !context.mounted) return;

  final writeCubit = context.read<WritePurchaseEntryCubit>();

  if (editingEntry == null) {
    final dto = viewController.generateCreate();
    if (dto == null) {
      await DialogManager.showErrorDialog(
        context,
        'No se pudo generar la compra.',
      );
      return;
    }
    await writeCubit.create(dto);
    return;
  }

  final dto = viewController.generateUpdate();
  if (dto == null) {
    await DialogManager.showErrorDialog(
      context,
      'No se pudo generar la actualización de la compra.',
    );
    return;
  }
  await writeCubit.update(editingEntry.id, dto);
}
