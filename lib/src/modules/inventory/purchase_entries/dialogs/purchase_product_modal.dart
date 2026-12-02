import 'package:material_ui/material_ui.dart';
import 'package:kardex_business/kardex_business.dart';

import '../models/purchase_product_result.dart';
import '../widgets/purchase_product_form.dart';

/// Modal de producto de compra para móvil y tablet.
Future<PurchaseProductResult?> showPurchaseProductModal(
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

  return Navigator.push<PurchaseProductResult>(
    context,
    MaterialPageRoute(
      builder: (modalContext) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              result == null ? 'Agregar producto a la compra' : 'Editar producto de compra',
            ),
            leading: IconButton(
              onPressed: () => Navigator.of(modalContext).pop(),
              icon: const Icon(Icons.arrow_back),
            ),
          ),
          body: PurchaseProductForm(
            result: initialResult,
            captureExpirationDate: captureExpirationDate,
            onCancel: () => Navigator.of(modalContext).pop(),
            onAccept: (value) => Navigator.of(modalContext).pop(value),
          ),
        );
      },
    ),
  );
}
