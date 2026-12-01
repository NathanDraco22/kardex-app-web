import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/core/terminal_draft_manager.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/cubit/read_terminal_product_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/cubit/write_terminal_invoice_cubit.dart';
import 'package:kardex_app_front/src/tools/printers/print_manager.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/invoice_viewer.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:toastification/toastification.dart';

const _printTimeout = Duration(seconds: 15);
const _draftDeleteTimeout = Duration(seconds: 8);
const _draftDeleteDelays = [
  Duration(seconds: 2),
  Duration(seconds: 5),
];

Future<void> handleTerminalSaleCompletion(BuildContext context, InvoiceInDb invoice) async {
  final viewController = context.read<WriteTerminalInvoiceCubit>().viewController;
  final draftId = viewController.currentDraftId;
  final authState = getIt<AuthCubit>().state;

  // La factura ya existe: el carrito no debe quedarse con la venta cobrada,
  // aunque fallen la impresión, el borrador o el visor.
  viewController.clear();

  if (context.mounted) {
    try {
      context.read<ReadTerminalProductCubit>().loadProducts();
    } catch (error, stackTrace) {
      debugPrint('[Terminal] No se pudieron recargar los productos: $error\n$stackTrace');
    }

    final scaffold = Scaffold.maybeOf(context);
    if (scaffold != null && scaffold.hasEndDrawer) {
      scaffold.closeEndDrawer();
    }
  }

  if (draftId != null && authState is Authenticated) {
    unawaited(
      _deleteDraftWithRetry(
        context,
        branchId: authState.branch.id,
        draftId: draftId,
        invoiceDocNumber: invoice.docNumber,
      ),
    );
  }

  unawaited(_autoPrintSafely(context, invoice, authState));

  try {
    await showInvoiceViewerDialog(context, invoice);
  } catch (error, stackTrace) {
    debugPrint(
      '[Terminal] No se pudo abrir el visor de la factura ${invoice.docNumber}: $error\n$stackTrace',
    );
    if (context.mounted) {
      await _showInvoiceViewerFailureDialog(context, invoice);
    }
  }
}

/// Borra la venta en espera con reintentos, sin bloquear el cierre de la venta.
/// Un 404 se considera éxito porque significa que el borrador ya no existe.
Future<void> _deleteDraftWithRetry(
  BuildContext context, {
  required String branchId,
  required String draftId,
  required String invoiceDocNumber,
}) async {
  final maxAttempts = _draftDeleteDelays.length + 1;

  for (var attempt = 1; attempt <= maxAttempts; attempt++) {
    try {
      await SaleTerminalDraftManager()
          .removeDraft(branchId, draftId)
          .timeout(_draftDeleteTimeout);
      return;
    } on BadRequestException catch (error, stackTrace) {
      if (error.statusCode == 404) {
        return;
      }
      debugPrint(
        '[Terminal] No se pudo eliminar el borrador $draftId '
        '(intento $attempt/$maxAttempts): $error\n$stackTrace',
      );
    } on TimeoutException catch (error, stackTrace) {
      debugPrint(
        '[Terminal] El borrado del borrador $draftId excedió el tiempo '
        '(intento $attempt/$maxAttempts): $error\n$stackTrace',
      );
    } catch (error, stackTrace) {
      debugPrint(
        '[Terminal] Error al eliminar el borrador $draftId '
        '(intento $attempt/$maxAttempts): $error\n$stackTrace',
      );
    }

    if (attempt < maxAttempts) {
      await Future.delayed(_draftDeleteDelays[attempt - 1]);
    }
  }

  if (!context.mounted) return;
  await _showDraftDeletionFailureDialog(context, invoiceDocNumber);
}

/// Imprime en segundo plano con timeout. Cualquier fallo se avisa sin bloquear
/// la venta ni el visor de la factura.
Future<void> _autoPrintSafely(
  BuildContext context,
  InvoiceInDb invoice,
  AuthState authState,
) async {
  if (authState is! Authenticated) return;

  bool enabled;
  try {
    enabled = await PrintManager.getAutoPrintOnBillingEnabled();
  } catch (error, stackTrace) {
    debugPrint(
      '[Terminal] No se pudo leer la configuración de impresión: $error\n$stackTrace',
    );
    return;
  }

  if (!enabled) return;

  try {
    final printed = await PrintManager.autoPrintIfEnabled(
      invoice,
      authState.branch,
    ).timeout(_printTimeout);

    if (!printed && context.mounted) {
      _notifyPrintFailure(context, invoice);
    }
  } on TimeoutException catch (error, stackTrace) {
    debugPrint(
      '[Terminal] La impresión de la factura ${invoice.docNumber} excedió el tiempo: '
      '$error\n$stackTrace',
    );
    if (context.mounted) {
      _notifyPrintFailure(context, invoice, timedOut: true);
    }
  } catch (error, stackTrace) {
    debugPrint(
      '[Terminal] Error al imprimir la factura ${invoice.docNumber}: $error\n$stackTrace',
    );
    if (context.mounted) {
      _notifyPrintFailure(context, invoice);
    }
  }
}

void _notifyPrintFailure(
  BuildContext context,
  InvoiceInDb invoice, {
  bool timedOut = false,
}) {
  if (!context.mounted) return;
  try {
    toastification.show(
      context: context,
      type: ToastificationType.warning,
      title: Text('Factura #${invoice.docNumber} creada'),
      description: Text(
        timedOut
            ? 'La impresora no respondió. La venta se registró; puedes reimprimirla desde el visor o el historial.'
            : 'No se pudo imprimir automáticamente. La venta se registró; puedes reimprimirla desde el visor o el historial.',
      ),
      autoCloseDuration: const Duration(seconds: 12),
      style: ToastificationStyle.flatColored,
    );
  } catch (error, stackTrace) {
    debugPrint(
      '[Terminal] No se pudo mostrar el aviso de impresión: $error\n$stackTrace',
    );
  }
}

Future<void> _showDraftDeletionFailureDialog(
  BuildContext context,
  String invoiceDocNumber,
) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Venta en espera pendiente'),
        icon: Icon(
          Icons.warning_amber_rounded,
          color: Colors.amber.shade800,
        ),
        content: Text(
          'La factura #$invoiceDocNumber se creó correctamente, pero la venta en espera no se pudo eliminar.\n\n'
          'No vuelvas a cobrar ese borrador. Elimínalo manualmente desde "Ventas en Espera".',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Entendido'),
          ),
        ],
      );
    },
  );
}

Future<void> _showInvoiceViewerFailureDialog(
  BuildContext context,
  InvoiceInDb invoice,
) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text('Factura #${invoice.docNumber} creada'),
        icon: Icon(
          Icons.check_circle_outline,
          color: Colors.green.shade600,
        ),
        content: const Text(
          'La venta se registró correctamente, pero no se pudo abrir el visor de la factura.\n\n'
          'También puedes encontrarla en el historial de facturas.',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              if (!context.mounted) return;
              try {
                await showInvoiceViewerDialog(context, invoice);
              } catch (error, stackTrace) {
                debugPrint(
                  '[Terminal] El reintento del visor de la factura ${invoice.docNumber} falló: '
                  '$error\n$stackTrace',
                );
                if (!context.mounted) return;
                try {
                  toastification.show(
                    context: context,
                    type: ToastificationType.error,
                    title: const Text('No se pudo abrir la factura'),
                    description: const Text('Búscala en el historial de facturas.'),
                    autoCloseDuration: const Duration(seconds: 10),
                    style: ToastificationStyle.flatColored,
                  );
                } catch (toastError, toastStackTrace) {
                  debugPrint(
                    '[Terminal] No se pudo mostrar el aviso del visor: '
                    '$toastError\n$toastStackTrace',
                  );
                }
              }
            },
            child: const Text('Reintentar visor'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      );
    },
  );
}
