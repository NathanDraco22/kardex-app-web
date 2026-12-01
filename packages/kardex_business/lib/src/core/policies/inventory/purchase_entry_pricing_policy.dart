/// Aritmética pura de líneas y totales de una entrada por compra.
///
/// Espeja `purchase_entry_pricing_policy.py` del backend:
/// - `cost` en centavos por unidad de precio.
/// - `quantity` y `bonusQuantity` en unidades base (`int`).
/// - `priceUnitFactor` expresa cuántas unidades base tiene la unidad de precio.
/// - Los descuentos globales se aplican como basis points en cascada.
/// - `calculateTotals` usa `netLineTotal` (antes de descuentos globales);
///   `finalLineTotal` es solo la base de los costos de inventario.
library;

const int purchaseEntryMaxBasisPoints = 10000;

/// Divide enteros con redondeo half-up, igual que el backend (no banker's).
int divRoundHalfUp(int numerator, int denominator) {
  if (denominator <= 0) {
    throw ArgumentError.value(denominator, 'denominator', 'debe ser > 0');
  }
  if (numerator >= 0) {
    return (numerator + denominator ~/ 2) ~/ denominator;
  }
  return -((-numerator + denominator ~/ 2) ~/ denominator);
}

/// Convierte un porcentaje (0..100) a basis points enteros (0..10000).
///
/// Usa redondeo half-up, igual que `Decimal(str(percent)) * 100` con
/// `ROUND_HALF_UP` en Python.
int toPurchaseEntryBasisPoints(num percent) {
  final basisPoints = (percent * 100).round();
  if (basisPoints < 0) return 0;
  if (basisPoints > purchaseEntryMaxBasisPoints) {
    return purchaseEntryMaxBasisPoints;
  }
  return basisPoints;
}

class PurchaseEntryLineCalculation {
  final int grossSubtotal;
  final int discountAmount;
  final int netLineTotal;
  final int finalLineTotal;
  final int totalQuantity;
  final int effectiveBaseUnitCost;
  final int effectivePriceUnitCost;

  const PurchaseEntryLineCalculation({
    required this.grossSubtotal,
    required this.discountAmount,
    required this.netLineTotal,
    required this.finalLineTotal,
    required this.totalQuantity,
    required this.effectiveBaseUnitCost,
    required this.effectivePriceUnitCost,
  });
}

class PurchaseEntryTotalsCalculation {
  final int itemsSubtotal;
  final int invoiceDiscountAmount;
  final int additionalDiscountAmount;
  final int total;

  const PurchaseEntryTotalsCalculation({
    required this.itemsSubtotal,
    required this.invoiceDiscountAmount,
    required this.additionalDiscountAmount,
    required this.total,
  });
}

class PurchaseEntryPricingPolicy {
  const PurchaseEntryPricingPolicy();

  /// Calcula una línea usando los basis points de costo.
  ///
  /// `discountType` acepta `none`, `percentage` o `amount`.
  static PurchaseEntryLineCalculation calculateLine({
    required int cost,
    required int quantity,
    int bonusQuantity = 0,
    int priceUnitFactor = 1,
    String discountType = 'none',
    int discountValue = 0,
    int invoiceBasisPoints = 0,
    int additionalBasisPoints = 0,
  }) {
    final safeFactor = priceUnitFactor < 1 ? 1 : priceUnitFactor;
    final safeQuantity = quantity < 0 ? 0 : quantity;
    final safeBonus = bonusQuantity < 0 ? 0 : bonusQuantity;
    final safeCost = cost < 0 ? 0 : cost;

    final grossSubtotal = divRoundHalfUp(safeCost * safeQuantity, safeFactor);

    int discountAmount;
    switch (discountType) {
      case 'percentage':
        final percent = discountValue.clamp(0, 100);
        discountAmount = divRoundHalfUp(grossSubtotal * percent, 100);
      case 'amount':
        final requested = discountValue < 0 ? 0 : discountValue;
        discountAmount = requested > grossSubtotal ? grossSubtotal : requested;
      default:
        discountAmount = 0;
    }

    final netLineTotal =
        grossSubtotal - discountAmount < 0 ? 0 : grossSubtotal - discountAmount;

    final safeInvoiceBp = invoiceBasisPoints.clamp(0, purchaseEntryMaxBasisPoints);
    final lineInvoiceDiscount = divRoundHalfUp(
      netLineTotal * safeInvoiceBp,
      purchaseEntryMaxBasisPoints,
    );
    final afterInvoice = netLineTotal - lineInvoiceDiscount;

    final safeAdditionalBp =
        additionalBasisPoints.clamp(0, purchaseEntryMaxBasisPoints);
    final lineAdditionalDiscount = divRoundHalfUp(
      afterInvoice * safeAdditionalBp,
      purchaseEntryMaxBasisPoints,
    );
    final finalLineTotal = afterInvoice - lineAdditionalDiscount < 0
        ? 0
        : afterInvoice - lineAdditionalDiscount;

    final totalQuantity = safeQuantity + safeBonus;

    final int effectiveBaseUnitCost;
    final int effectivePriceUnitCost;
    if (totalQuantity > 0) {
      // Costo por unidad base: el "costo unitario" por cápsula/unidad.
      effectiveBaseUnitCost = divRoundHalfUp(finalLineTotal, totalQuantity);
      // Costo por unidad de precio: el que consume ProductAccount/Kárdex.
      effectivePriceUnitCost = divRoundHalfUp(
        finalLineTotal * safeFactor,
        totalQuantity,
      );
    } else {
      effectiveBaseUnitCost = 0;
      effectivePriceUnitCost = 0;
    }

    return PurchaseEntryLineCalculation(
      grossSubtotal: grossSubtotal,
      discountAmount: discountAmount,
      netLineTotal: netLineTotal,
      finalLineTotal: finalLineTotal,
      totalQuantity: totalQuantity,
      effectiveBaseUnitCost: effectiveBaseUnitCost,
      effectivePriceUnitCost: effectivePriceUnitCost,
    );
  }

  /// Calcula totales financieros usando `netLineTotal`, nunca
  /// `finalLineTotal`, para no restar dos veces los descuentos globales.
  static PurchaseEntryTotalsCalculation calculateTotals(
    List<int> netLineTotals, {
    int invoiceBasisPoints = 0,
    int additionalBasisPoints = 0,
  }) {
    final itemsSubtotal = netLineTotals.fold<int>(
      0,
      (sum, total) => sum + (total < 0 ? 0 : total),
    );

    final safeInvoiceBp = invoiceBasisPoints.clamp(0, purchaseEntryMaxBasisPoints);
    final invoiceDiscountAmount = divRoundHalfUp(
      itemsSubtotal * safeInvoiceBp,
      purchaseEntryMaxBasisPoints,
    );
    final afterInvoiceDiscount = itemsSubtotal - invoiceDiscountAmount;

    final safeAdditionalBp =
        additionalBasisPoints.clamp(0, purchaseEntryMaxBasisPoints);
    final additionalDiscountAmount = divRoundHalfUp(
      afterInvoiceDiscount * safeAdditionalBp,
      purchaseEntryMaxBasisPoints,
    );
    final total = afterInvoiceDiscount - additionalDiscountAmount < 0
        ? 0
        : afterInvoiceDiscount - additionalDiscountAmount;

    return PurchaseEntryTotalsCalculation(
      itemsSubtotal: itemsSubtotal,
      invoiceDiscountAmount: invoiceDiscountAmount,
      additionalDiscountAmount: additionalDiscountAmount,
      total: total,
    );
  }

  /// Costo efectivo mostrado en la unidad seleccionada.
  ///
  /// Se calcula desde `finalLineTotal` para no arrastrar el redondeo por
  /// unidad base: `finalLineTotal * conversionFactor / totalQuantity`.
  static int displayEffectiveCost({
    required int finalLineTotal,
    required int totalQuantityBase,
    required int conversionFactor,
  }) {
    if (totalQuantityBase <= 0) return 0;
    final safeFactor = conversionFactor < 1 ? 1 : conversionFactor;
    return divRoundHalfUp(finalLineTotal * safeFactor, totalQuantityBase);
  }

  /// Identifica una escala continua decimal como `0.01 Libra`.
  ///
  /// No depende de `priceUnitFactor > 1`: un empaque discreto (caja de 30)
  /// también tiene factor mayor a 1 y debe mostrar el costo por unidad base
  /// como principal. La marca real es la unidad base expresada en centésimas.
  static bool isContinuousDecimalScale({
    required String baseUnitName,
    required int priceUnitFactor,
  }) {
    if (priceUnitFactor <= 1) return false;
    final trimmed = baseUnitName.trim();
    return RegExp(r'^0[.,]\d+').hasMatch(trimmed);
  }

  /// Resuelve los basis points financieros y los de costo según las banderas.
  /// Devuelve `(invoiceBasisPoints, additionalBasisPoints,
  /// costInvoiceBasisPoints, costAdditionalBasisPoints)`.
  static ({
    int invoiceBasisPoints,
    int additionalBasisPoints,
    int costInvoiceBasisPoints,
    int costAdditionalBasisPoints,
  }) resolveDiscountBasisPoints({
    required num invoiceDiscountPercent,
    required num additionalDiscountPercent,
    required bool allowsInvoiceDiscount,
    required bool allowsAdditionalDiscount,
    required bool appliesGlobalDiscountsToCost,
  }) {
    final invoiceBp =
        allowsInvoiceDiscount ? toPurchaseEntryBasisPoints(invoiceDiscountPercent) : 0;
    final additionalBp = allowsAdditionalDiscount
        ? toPurchaseEntryBasisPoints(additionalDiscountPercent)
        : 0;
    return (
      invoiceBasisPoints: invoiceBp,
      additionalBasisPoints: additionalBp,
      costInvoiceBasisPoints: appliesGlobalDiscountsToCost ? invoiceBp : 0,
      costAdditionalBasisPoints: appliesGlobalDiscountsToCost ? additionalBp : 0,
    );
  }
}
