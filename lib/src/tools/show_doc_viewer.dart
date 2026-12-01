import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/constants/route_names.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/adjust_entry_viewer.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/adjust_exit_viewer.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/credit_note_viewer.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/devolution_viewer.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/entry_history_viewer.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/exit_history_viewer.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/invoice_viewer.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/transfer_viewer.dart';

Future<void> showDocumentViewer(BuildContext context, ProductTransactionInDb currentTransaction) async {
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
      context.pushNamed(
        RouteNames.purchaseEntryDetail,
        pathParameters: {'purchaseEntryId': currentTransaction.documentId},
      );
      break;
  }
}
