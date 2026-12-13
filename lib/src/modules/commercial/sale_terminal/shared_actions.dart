import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/constants/route_names.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/cubits/shift/shift_cubit.dart';
import 'package:kardex_app_front/src/core/terminal_draft_manager.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/cubit/read_terminal_product_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/view_controller.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/widgets/hold_sale_description_dialog.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/widgets/hold_sales_dialog.dart';
import 'package:kardex_app_front/src/modules/commercial/pending_invoice/web/pending_invoice_web_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/dialogs/cash_movements_list_dialog.dart';
import 'package:kardex_app_front/src/tools/printers/print_manager.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/widgets/dialogs/dialog_manager.dart';
import 'package:kardex_app_front/widgets/dialogs/pending_clients_dialog.dart';
import 'package:kardex_app_front/widgets/dialogs/recent_invoices_dialog.dart';
import 'package:kardex_app_front/widgets/variants/variant_quantity_matrix_dialog.dart';
import 'package:kardex_business/kardex_business.dart';

/// Abre la matriz de cantidades de variantes para un [parentProduct] y agrega
/// las variantes confirmadas al carrito de la terminal.
Future<bool> openVariantMatrixForParent(
  BuildContext context, {
  required ProductInDbInBranch parentProduct,
  required SaleTerminalViewController viewController,
}) async {
  final authState = getIt<AuthCubit>().state;
  if (authState is! Authenticated) return false;

  final settingsPolicy = getIt.isRegistered<AppSettingsCubit>()
      ? getIt<AppSettingsCubit>().policy
      : null;
  final allowNegativeStock = settingsPolicy?.allowNegativeStock ?? false;

  var variants = parentProduct.children;
  if (variants.isEmpty) {
    final productsRepo = context.read<ProductsRepository>();
    var loadingOpen = true;
    LoadingDialogManager.showLoadingDialog(context);
    try {
      variants = await productsRepo.getProductVariants(
        parentProduct.id,
        branchId: authState.branch.id,
      );
      if (context.mounted) {
        LoadingDialogManager.closeLoadingDialog(context);
        loadingOpen = false;
      }
    } catch (error) {
      if (context.mounted && loadingOpen) {
        LoadingDialogManager.closeLoadingDialog(context);
        loadingOpen = false;
      }
      if (context.mounted) {
        await DialogManager.showErrorDialog(
          context,
          'No se pudieron cargar las variantes: $error',
        );
      }
      return false;
    } finally {
      if (context.mounted && loadingOpen) {
        LoadingDialogManager.closeLoadingDialog(context);
      }
    }
  }

  if (!context.mounted) return false;

  final selections = await showVariantQuantityMatrixDialog(
    context,
    parentProduct: parentProduct,
    variants: variants,
    priceLevel: viewController.selectedPriceLevel,
    restrictStock: !allowNegativeStock,
    allowNegativeStock: allowNegativeStock,
    confirmLabel: 'Agregar',
  );

  if (!context.mounted) return false;
  if (selections == null || selections.isEmpty) {
    viewController.requestSearchFocus();
    return false;
  }

  viewController.addVariantSelections(
    selections,
    allowNegativeStock: allowNegativeStock,
  );
  viewController.requestSearchFocus();
  return true;
}

/// Procesa la búsqueda en la terminal de venta con soporte para escáner
/// de código de barras y auto-agregado por coincidencia exacta de código.
Future<void> processTerminalSearch({
  required BuildContext context,
  required String value,
  required SaleTerminalViewController viewController,
  required TextEditingController searchController,
  required bool isSubmitted,
  VoidCallback? onCleared,
}) async {
  final query = value.trim();
  if (query.isEmpty) {
    context.read<ReadTerminalProductCubit>().searchProducts('');
    return;
  }

  // Si los ajustes aún no cargaron, no se auto-agrega por código: evita
  // ignorar una bandera apagada por el usuario durante el arranque.
  final settingsCubit = getIt.isRegistered<AppSettingsCubit>()
      ? getIt<AppSettingsCubit>()
      : null;
  final autoAddByCode =
      settingsCubit != null &&
      settingsCubit.currentSettings != null &&
      settingsCubit.policy.autoAddProductByCodeInTerminal;

  final results = await context.read<ReadTerminalProductCubit>().searchProducts(query);
  if (!context.mounted) return;

  ProductInDbInBranch? exactMatch;
  if (autoAddByCode) {
    for (final p in results) {
      if (p.code.trim().toLowerCase() == query.toLowerCase()) {
        exactMatch = p;
        break;
      }
    }
  }

  if (exactMatch != null) {
    final added = exactMatch.isVariantParent
        ? await openVariantMatrixForParent(
            context,
            parentProduct: exactMatch,
            viewController: viewController,
          )
        : viewController.quickAddProduct(context, exactMatch);
    if (added) {
      searchController.clear();
      if (context.mounted) {
        context.read<ReadTerminalProductCubit>().searchProducts('');
      }
      onCleared?.call();
    }
  } else if (isSubmitted && results.length == 1) {
    final singleProduct = results.first;
    final added = singleProduct.isVariantParent
        ? await openVariantMatrixForParent(
            context,
            parentProduct: singleProduct,
            viewController: viewController,
          )
        : viewController.quickAddProduct(context, singleProduct);
    if (added) {
      searchController.clear();
      if (context.mounted) {
        context.read<ReadTerminalProductCubit>().searchProducts('');
      }
      onCleared?.call();
    }
  }

  viewController.requestSearchFocus();
}

/// Guarda la venta actual en espera mediante SaleTerminalDraftManager.
Future<void> holdTerminalSale(
  BuildContext context, {
  required SaleTerminalViewController viewController,
  VoidCallback? onHoldCompleted,
}) async {
  if (viewController.items.isEmpty) return;

  final authState = getIt<AuthCubit>().state;
  if (authState is! Authenticated) return;

  final enteredDescription = await showHoldSaleDescriptionDialog(
    context,
    initialValue: viewController.description,
    clientName: viewController.selectedClient?.name,
  );

  // Si el usuario canceló el diálogo, no guardamos
  if (enteredDescription == null) return;

  viewController.description = enteredDescription;
  final currentUser = authState.session.user;
  final userInfo = UserInfo(id: currentUser.id, name: currentUser.username);

  final draft = viewController.exportToDraft(
    branchId: authState.branch.id,
    createdBy: userInfo,
  );
  await SaleTerminalDraftManager().saveDraft(
    authState.branch.id,
    draft,
    existingId: viewController.currentDraftId,
  );

  onHoldCompleted?.call();
  viewController.clear();

  if (!context.mounted) return;
  final message = enteredDescription.isNotEmpty
      ? "Venta \"$enteredDescription\" guardada en espera"
      : "Venta guardada en espera";
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

/// Abre el diálogo modal de ventas en espera.
void openHoldSalesModal(
  BuildContext context, {
  required SaleTerminalViewController viewController,
}) {
  final authState = getIt<AuthCubit>().state;
  if (authState is! Authenticated) return;

  showHoldSalesDialog(
    context,
    branchId: authState.branch.id,
    viewController: viewController,
  );
}

/// Abre el diálogo modal con las últimas 15 facturas emitidas en la sucursal.
Future<void> openRecentInvoicesModal(
  BuildContext context, {
  SaleTerminalViewController? viewController,
}) async {
  final authState = getIt<AuthCubit>().state;
  if (authState is! Authenticated) return;

  await showRecentInvoicesDialog(
    context,
    branchId: authState.branch.id,
  );

  if (context.mounted) {
    viewController?.requestSearchFocus();
  }
}

/// Abre el diálogo de clientes con saldo pendiente (cuentas por cobrar)
/// y navega al detalle de facturas pendientes del cliente seleccionado.
Future<void> openPendingClientsModal(
  BuildContext context, {
  SaleTerminalViewController? viewController,
}) async {
  final selectedClient = await showPendingClientsDialog(context);
  if (!context.mounted) return;

  if (selectedClient != null) {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PendingInvoiceWebScreen(client: selectedClient),
      ),
    );
  }

  if (context.mounted) {
    viewController?.requestSearchFocus();
  }
}

/// Abre directamente el diálogo de movimientos de efectivo.
///
/// Con turnos activos usa el turno abierto de la sucursal actual. Con turnos
/// desactivados abre los Movimientos de Caja de la sucursal filtrados por el
/// usuario loggeado.
Future<void> openShiftCashMovementsModal(
  BuildContext context, {
  SaleTerminalViewController? viewController,
}) async {
  final settingsCubit = getIt.isRegistered<AppSettingsCubit>()
      ? getIt<AppSettingsCubit>()
      : null;
  if (settingsCubit == null || settingsCubit.currentSettings == null) return;

  if (!settingsCubit.policy.useShifts) {
    await showUserCashMovements(context, onlyCurrentUser: true);
    if (context.mounted) {
      viewController?.requestSearchFocus();
    }
    return;
  }

  final shiftCubit = getIt<ShiftCubit>();
  if (!shiftCubit.isOpenInCurrentBranch) return;

  final activeShift = shiftCubit.currentShift;
  if (activeShift == null) return;

  await showCashMovementsListDialog(context, shift: activeShift);

  if (context.mounted) {
    viewController?.requestSearchFocus();
  }
}

/// Navega a la vista "Arqueo y Resultados por Usuario" cuando los turnos están
/// deshabilitados (`useShifts == false`).
Future<void> openUserOperationsResults(
  BuildContext context, {
  SaleTerminalViewController? viewController,
}) async {
  final settingsCubit = getIt.isRegistered<AppSettingsCubit>()
      ? getIt<AppSettingsCubit>()
      : null;
  if (settingsCubit == null || settingsCubit.currentSettings == null) return;
  if (settingsCubit.policy.useShifts) return;

  await context.pushNamed(RouteNames.userOperationsResults);

  if (context.mounted) {
    viewController?.requestSearchFocus();
  }
}

/// Solicita confirmación al usuario antes de vaciar los productos de la venta actual.
Future<void> confirmAndClearCart(
  BuildContext context, {
  required SaleTerminalViewController viewController,
  VoidCallback? onCleared,
}) async {
  if (viewController.items.isEmpty) return;

  final confirm = await DialogManager.confirmActionDialog(
    context,
    "¿Estás seguro de que deseas vaciar todos los productos de la venta actual?",
  );
  if (confirm != true) return;

  onCleared?.call();
  viewController.clear();
}

/// Intercepta la salida de la terminal cuando hay productos en el carrito,
/// permitiendo guardar en espera, descartar o continuar vendiendo.
Future<void> handleTerminalExit(
  BuildContext context, {
  required SaleTerminalViewController viewController,
}) async {
  if (viewController.items.isEmpty) {
    if (context.mounted) {
      context.pop();
    }
    return;
  }

  final option = await DialogManager.showSaveDraftDialog(
    context,
    title: "Venta en Progreso",
    content: "Tienes una venta con productos en el carrito. ¿Deseas guardarla en espera para continuar después?",
    saveButtonText: "Salir y Guardar en Espera",
    discardButtonText: "Salir y no guardar",
    cancelButtonText: "Continuar vendiendo",
  );

  if (option == 1) {
    if (!context.mounted) return;
    final authState = getIt<AuthCubit>().state;
    if (authState is! Authenticated) return;

    final enteredDescription = await showHoldSaleDescriptionDialog(
      context,
      initialValue: viewController.description,
      clientName: viewController.selectedClient?.name,
    );

    // Si el usuario canceló el diálogo de descripción, cancelamos la salida
    if (enteredDescription == null) return;

    viewController.description = enteredDescription;
    final currentUser = authState.session.user;
    final userInfo = UserInfo(id: currentUser.id, name: currentUser.username);

    final draft = viewController.exportToDraft(
      branchId: authState.branch.id,
      createdBy: userInfo,
    );
    await SaleTerminalDraftManager().saveDraft(
      authState.branch.id,
      draft,
      existingId: viewController.currentDraftId,
    );

    viewController.clear();

    if (!context.mounted) return;
    context.pop();
  } else if (option == 2) {
    viewController.clear();
    if (context.mounted) {
      context.pop();
    }
  }
}

/// Envía un trabajo de impresión mínimo para disparar la apertura del cajón de
/// dinero configurado en el driver de la impresora.
Future<void> openCashDrawerFromTerminal(
  BuildContext context, {
  SaleTerminalViewController? viewController,
}) async {
  try {
    final sent = await PrintManager.openCashDrawer();
    if (!context.mounted) return;
    if (!sent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("No se completó el envío para abrir la caja."),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("No se pudo abrir la caja: $e"),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  } finally {
    if (context.mounted) {
      viewController?.requestSearchFocus();
    }
  }
}

