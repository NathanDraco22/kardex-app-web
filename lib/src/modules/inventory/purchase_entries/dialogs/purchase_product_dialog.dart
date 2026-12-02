import 'package:material_ui/material_ui.dart';
import 'package:kardex_business/kardex_business.dart';

import '../models/purchase_product_result.dart';
import '../widgets/purchase_product_form.dart';

/// Diálogo de producto de compra para desktop y web.
Future<PurchaseProductResult?> showPurchaseProductDialog(
  BuildContext context, {
  required ProductInDbInBranch product,
  required PurchaseEntrySettings settings,
  PurchaseProductResult? result,
  double invoiceDiscountPercent = 0,
  double additionalDiscountPercent = 0,
  String taxName = 'IVA',
  double taxRate = 15.0,
  bool captureExpirationDate = false,
}) {
  final initialResult = result ??
      PurchaseProductResult(
        product: product,
        settings: settings,
        invoiceDiscountPercent: invoiceDiscountPercent,
        additionalDiscountPercent: additionalDiscountPercent,
        taxName: taxName,
        taxRate: taxRate,
      );

  return showDialog<PurchaseProductResult>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680, maxHeight: 760),
          child: SizedBox(
            width: 680,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Material(
                color: Colors.white,
                child: PurchaseProductForm(
                  result: initialResult,
                  captureExpirationDate: captureExpirationDate,
                  onCancel: () => Navigator.of(dialogContext).pop(),
                  onAccept: (value) => Navigator.of(dialogContext).pop(value),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
