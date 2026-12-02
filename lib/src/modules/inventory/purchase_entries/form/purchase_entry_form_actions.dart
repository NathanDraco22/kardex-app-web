import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/cubit/write_purchase_entry_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/dialogs/purchase_product_dialog.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/dialogs/purchase_product_modal.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/models/purchase_product_result.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/purchase_entry_mediator.dart';
import 'package:kardex_app_front/src/tools/extensiones.dart';
import 'package:kardex_app_front/widgets/dialogs/dialog_manager.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/basic_search/search_product_in_branch_dialog.dart';
import 'package:kardex_business/kardex_business.dart';

Future<void> addPurchaseEntryProductAction(BuildContext context) async {
  final product = await showSearchProductInBranchDialog(
    context,
    useAverageCost: true,
    onlyInventory: true,
  );
  if (product == null || !context.mounted) return;

  await openPurchaseEntryProductAction(context, product);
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
