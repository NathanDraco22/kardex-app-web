import 'package:material_ui/material_ui.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/detail/purchase_entry_detail_screen.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/adjust_entry_viewer.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/adjust_exit_viewer.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/credit_note_viewer.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/devolution_viewer.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/entry_history_viewer.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/exit_history_viewer.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/invoice_viewer.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/transfer_viewer.dart';

Future<void> showDocumentViewer(BuildContext context, ProductTransactionInDb currentTransaction) async {
  if (!currentTransaction.canOpenDocument) return;

  switch (currentTransaction.subtype) {
    case TransactionSubType.entry:
      await showEntryHistoryViewerDialogFromId(context, currentTransaction.documentId);
      break;
    case TransactionSubType.exit:
      await showExitHistoryViewerDialogFromId(context, currentTransaction.documentId);
      break;
    case TransactionSubType.invoice:
    case TransactionSubType.invoiceCancellation:
      await showInvoiceViewerDialogFromDocNumber(context, currentTransaction.docNumber);
      break;
    case TransactionSubType.devolution:
      showDevolutionViewerDialogFromId(context, currentTransaction.documentId);
      break;
    case TransactionSubType.creditNote:
      await showCreditNoteViewerDialogFromId(context, currentTransaction.documentId);
      break;
    case TransactionSubType.transfer:
      showTransferViewerDialogFromId(context, currentTransaction.documentId);
      break;
    case TransactionSubType.adjustment:
      if (currentTransaction.type == TransactionType.exit) {
        showAdjustExitViewerDialogFromId(context, currentTransaction.documentId);
      } else {
        showAdjustEntryViewerDialogFromId(context, currentTransaction.documentId);
      }
      break;
    case TransactionSubType.loss:
      showAdjustExitViewerDialogFromId(context, currentTransaction.documentId);
      break;
    case TransactionSubType.purchase:
      await showPurchaseEntryDetailScreen(
        context,
        currentTransaction.documentId,
      );
      break;
  }
}

/// Muestra el número de documento de una transacción o una etiqueta sutil cuando no tiene documento adjunto.
class ProductTransactionDocLabel extends StatelessWidget {
  const ProductTransactionDocLabel({
    super.key,
    required this.transaction,
  });

  final ProductTransactionInDb transaction;

  @override
  Widget build(BuildContext context) {
    if (transaction.canOpenDocument) {
      return Text(
        "#${transaction.docNumber}",
        style: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
        textAlign: TextAlign.start,
      );
    }

    final label = transaction.docNumber == '0000'
        ? "Sin documento"
        : "#${transaction.docNumber} · Sin documento";

    return Tooltip(
      message: "Movimiento inicial sin documento adjunto",
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        textAlign: TextAlign.start,
      ),
    );
  }
}
