import 'package:kardex_app_front/widgets/dialogs/models/commercial_product_result.dart';
import 'package:kardex_business/kardex_business.dart';

/// Recalcula y expone los totales de la factura usando [InvoiceTotalsPolicy].
///
/// El controlador que use este mixin debe llamar a [recalculateInvoiceTotals]
/// después de cada mutación que afecte importes y notificar a sus listeners.
mixin InvoiceTotalsRecalculator {
  InvoiceTotalsResult? _invoiceTotals;

  List<CommercialProductResult> get invoiceItems;

  DiscountType? get invoiceDiscountType;

  int get invoiceDiscountValue;

  /// Indica si aplica el modo legado `roundUp` del subtotal de línea.
  bool get invoiceRoundingEnabled;

  InvoiceTotalsResult? get invoiceTotals => _invoiceTotals;

  int get itemsSubTotal => _invoiceTotals?.subTotal ?? invoiceItems.fold<int>(0, (sum, item) => sum + item.subTotal);

  int get itemDiscounts =>
      _invoiceTotals?.itemDiscounts ?? invoiceItems.fold<int>(0, (sum, item) => sum + item.totalDiscount);

  int get itemsNetTotal => _invoiceTotals?.itemsNetTotal ?? invoiceItems.fold<int>(0, (sum, item) => sum + item.total);

  int get invoiceDiscountAmount => _invoiceTotals?.invoiceDiscount ?? 0;

  int get totalDiscount => itemDiscounts + invoiceDiscountAmount;

  int get totalAmount => _invoiceTotals?.total ?? (itemsNetTotal - invoiceDiscountAmount).clamp(0, itemsNetTotal);

  /// Recalcula los totales de la factura con la policy y aplica a cada ítem su
  /// subtotal, descuento y total de línea.
  ///
  /// No llama `notifyListeners`; eso queda a cargo del controlador.
  void recalculateInvoiceTotals() {
    final input = InvoiceTotalsInput(
      lines: [
        for (var index = 0; index < invoiceItems.length; index++)
          InvoiceLineInput(
            index: index,
            price: invoiceItems[index].newPrice,
            quantity: invoiceItems[index].baseQuantity,
            priceUnitFactor: invoiceItems[index].product.priceUnitFactor,
            discountType: invoiceItems[index].requestedDiscountType,
            discountValue: invoiceItems[index].requestedDiscountValue,
          ),
      ],
      discountType: invoiceDiscountType,
      discountValue: invoiceDiscountValue,
      roundUp: invoiceRoundingEnabled,
    );

    final result = InvoiceTotalsPolicy.calculate(input);
    _invoiceTotals = result;

    for (var index = 0; index < invoiceItems.length; index++) {
      final line = result.lines[index];
      invoiceItems[index].applyInvoiceTotals(
        subTotal: line.subTotal,
        totalDiscount: line.totalDiscount,
        total: line.total,
      );
    }
  }

  /// Limpia el resultado y los overlays de todas las líneas.
  void resetInvoiceTotals() {
    _invoiceTotals = null;
    for (final item in invoiceItems) {
      item.clearInvoiceTotals();
    }
  }
}
