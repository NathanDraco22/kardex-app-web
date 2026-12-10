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

import 'dart:math' as math;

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

int _divRoundHalfUpBigInt(BigInt numerator, BigInt denominator) {
  if (denominator <= BigInt.zero) {
    throw ArgumentError.value(denominator, 'denominator', 'debe ser > 0');
  }
  final half = denominator ~/ BigInt.two;
  if (numerator >= BigInt.zero) {
    return ((numerator + half) ~/ denominator).toInt();
  }
  return -(((-numerator + half) ~/ denominator).toInt());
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
  final int taxAmount;
  final int finalLineTotal;
  final int totalQuantity;
  final int effectiveBaseUnitCost;
  final int effectivePriceUnitCost;

  const PurchaseEntryLineCalculation({
    required this.grossSubtotal,
    required this.discountAmount,
    required this.netLineTotal,
    this.taxAmount = 0,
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
  final int taxAmount;
  final int total;

  const PurchaseEntryTotalsCalculation({
    required this.itemsSubtotal,
    required this.invoiceDiscountAmount,
    required this.additionalDiscountAmount,
    this.taxAmount = 0,
    required this.total,
  });
}

/// Costo efectivo listo para mostrarse en la UI.
class PurchaseEffectiveCostPresentation {
  const PurchaseEffectiveCostPresentation({
    required this.label,
    required this.value,
    this.isPrimary = false,
    this.isSelected = false,
  });

  /// Nombre dinámico de la unidad (`baseUnitName`, `priceUnitName` o
  /// `selectedUnitName`).
  final String label;

  /// Costo efectivo en centavos.
  final int value;

  /// `true` para el costo principal según la escala del producto.
  final bool isPrimary;

  /// `true` cuando corresponde a la unidad seleccionada en la compra.
  final bool isSelected;
}

class PurchaseEntryPricingPolicy {
  const PurchaseEntryPricingPolicy();

  static double? normalizeCostDecimal(double? value, {int decimals = 6}) {
    if (value == null) return null;
    final safe = value < 0 || value.isNaN || value.isInfinite ? 0.0 : value;
    final factor = math.pow(10, decimals).toDouble();
    return (safe * factor).round() / factor;
  }

  static int costDecimalToCents(double value) {
    final safe = value < 0 || value.isNaN || value.isInfinite ? 0.0 : value;
    final micros = (safe * 1000000).round();
    return _divRoundHalfUpBigInt(BigInt.from(micros), BigInt.from(10000));
  }

  static double toStoredCostDecimal(
    double displayCostDecimal,
    int conversionFactor, {
    int priceUnitFactor = 1,
  }) {
    final safeFactor = conversionFactor < 1 ? 1 : conversionFactor;
    final safePriceFactor = priceUnitFactor < 1 ? 1 : priceUnitFactor;
    final safeDisplay = displayCostDecimal < 0 ? 0.0 : displayCostDecimal;
    return normalizeCostDecimal(
          safeDisplay * safePriceFactor / safeFactor,
          decimals: 6,
        ) ??
        0.0;
  }

  static double toDisplayCostDecimal(
    double storedCostDecimal,
    int conversionFactor, {
    int priceUnitFactor = 1,
  }) {
    final safeFactor = conversionFactor < 1 ? 1 : conversionFactor;
    final safePriceFactor = priceUnitFactor < 1 ? 1 : priceUnitFactor;
    final safeStored = storedCostDecimal < 0 ? 0.0 : storedCostDecimal;
    return normalizeCostDecimal(
          safeStored * safeFactor / safePriceFactor,
          decimals: 4,
        ) ??
        0.0;
  }

  /// Calcula una línea usando los basis points de costo.
  ///
  /// `discountType` acepta `none`, `percentage` o `amount`.
  static PurchaseEntryLineCalculation calculateLine({
    required int cost,
    double? costDecimal,
    required int quantity,
    int bonusQuantity = 0,
    int priceUnitFactor = 1,
    String discountType = 'none',
    int discountValue = 0,
    int invoiceBasisPoints = 0,
    int additionalBasisPoints = 0,
    int taxBasisPoints = 0,
  }) {
    final safeFactor = priceUnitFactor < 1 ? 1 : priceUnitFactor;
    final safeQuantity = quantity < 0 ? 0 : quantity;
    final safeBonus = bonusQuantity < 0 ? 0 : bonusQuantity;
    final safeCost = cost < 0 ? 0 : cost;

    final int grossSubtotal;
    if (costDecimal != null) {
      final safeCostDecimal =
          (!costDecimal.isFinite || costDecimal < 0) ? 0.0 : costDecimal;
      final costMicros = (safeCostDecimal * 1000000).round();
      grossSubtotal = _divRoundHalfUpBigInt(
        BigInt.from(costMicros) * BigInt.from(safeQuantity),
        BigInt.from(safeFactor) * BigInt.from(10000),
      );
    } else {
      grossSubtotal = divRoundHalfUp(safeCost * safeQuantity, safeFactor);
    }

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
    final afterDiscounts = afterInvoice - lineAdditionalDiscount < 0
        ? 0
        : afterInvoice - lineAdditionalDiscount;

    final safeTaxBp = taxBasisPoints.clamp(0, purchaseEntryMaxBasisPoints);
    final taxAmount = divRoundHalfUp(
      afterDiscounts * safeTaxBp,
      purchaseEntryMaxBasisPoints,
    );
    final finalLineTotal = afterDiscounts + taxAmount;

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
      taxAmount: taxAmount,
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
    List<bool>? applyTaxFlags,
    int taxBasisPoints = 0,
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
    final afterAdditionalDiscount =
        afterInvoiceDiscount - additionalDiscountAmount < 0
            ? 0
            : afterInvoiceDiscount - additionalDiscountAmount;

    final safeTaxBp = taxBasisPoints.clamp(0, purchaseEntryMaxBasisPoints);
    var taxAmount = 0;
    if (applyTaxFlags != null && safeTaxBp > 0) {
      var taxableSubtotal = 0;
      final count = netLineTotals.length < applyTaxFlags.length
          ? netLineTotals.length
          : applyTaxFlags.length;
      for (var i = 0; i < count; i++) {
        if (applyTaxFlags[i]) {
          final value = netLineTotals[i];
          taxableSubtotal += value < 0 ? 0 : value;
        }
      }
      final taxableInvoiceDisc = divRoundHalfUp(
        taxableSubtotal * safeInvoiceBp,
        purchaseEntryMaxBasisPoints,
      );
      final taxableAfterInvoice = taxableSubtotal - taxableInvoiceDisc;
      final taxableAdditionalDisc = divRoundHalfUp(
        taxableAfterInvoice * safeAdditionalBp,
        purchaseEntryMaxBasisPoints,
      );
      final taxableNet = taxableAfterInvoice - taxableAdditionalDisc < 0
          ? 0
          : taxableAfterInvoice - taxableAdditionalDisc;
      taxAmount = divRoundHalfUp(
        taxableNet * safeTaxBp,
        purchaseEntryMaxBasisPoints,
      );
    }

    final total = afterAdditionalDiscount + taxAmount;

    return PurchaseEntryTotalsCalculation(
      itemsSubtotal: itemsSubtotal,
      invoiceDiscountAmount: invoiceDiscountAmount,
      additionalDiscountAmount: additionalDiscountAmount,
      taxAmount: taxAmount,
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

  /// Costos efectivos que la UI debe mostrar, en orden de presentación.
  ///
  /// El principal depende de la escala: `effectiveBaseUnitCost` en empaques
  /// discretos y `effectivePriceUnitCost` en escalas decimales continuas.
  /// Siempre incluye la unidad seleccionada; cuando coincide con la principal
  /// hereda su énfasis y no se duplica.
  static List<PurchaseEffectiveCostPresentation> effectiveCostPresentations({
    required int finalLineTotal,
    required int totalQuantityBase,
    required int conversionFactor,
    required int priceUnitFactor,
    required String baseUnitName,
    required String priceUnitName,
    required String selectedUnitName,
    int? effectiveBaseUnitCost,
    int? effectivePriceUnitCost,
  }) {
    final safeFactor = conversionFactor < 1 ? 1 : conversionFactor;
    final safePriceFactor = priceUnitFactor < 1 ? 1 : priceUnitFactor;
    final totalQuantity = totalQuantityBase < 0 ? 0 : totalQuantityBase;
    final safeFinalLineTotal = finalLineTotal < 0 ? 0 : finalLineTotal;

    final baseLabel =
        baseUnitName.trim().isEmpty ? 'unidad base' : baseUnitName.trim();
    final priceLabel =
        priceUnitName.trim().isEmpty ? baseLabel : priceUnitName.trim();
    final selectedLabel =
        selectedUnitName.trim().isEmpty ? baseLabel : selectedUnitName.trim();

    final baseCost = effectiveBaseUnitCost ??
        (totalQuantity > 0
            ? divRoundHalfUp(safeFinalLineTotal, totalQuantity)
            : 0);
    final priceCost = effectivePriceUnitCost ??
        (totalQuantity > 0
            ? divRoundHalfUp(
                safeFinalLineTotal * safePriceFactor,
                totalQuantity,
              )
            : 0);
    final selectedCost = displayEffectiveCost(
      finalLineTotal: safeFinalLineTotal,
      totalQuantityBase: totalQuantity,
      conversionFactor: safeFactor,
    );

    final isDecimal = isContinuousDecimalScale(
      baseUnitName: baseUnitName,
      priceUnitFactor: safePriceFactor,
    );
    final selectedIsBase = safeFactor == 1;
    final selectedIsPrice = safeFactor == safePriceFactor;
    final primaryIsSelected = isDecimal ? selectedIsPrice : selectedIsBase;
    final secondaryIsSelected = isDecimal ? selectedIsBase : selectedIsPrice;
    final showSecondary = safePriceFactor > 1 &&
        safeFactor != safePriceFactor &&
        !secondaryIsSelected;

    final presentations = <PurchaseEffectiveCostPresentation>[];
    if (primaryIsSelected) {
      presentations.add(
        PurchaseEffectiveCostPresentation(
          label: selectedLabel,
          value: selectedCost,
          isPrimary: true,
          isSelected: true,
        ),
      );
    } else {
      presentations.add(
        PurchaseEffectiveCostPresentation(
          label: isDecimal ? priceLabel : baseLabel,
          value: isDecimal ? priceCost : baseCost,
          isPrimary: true,
        ),
      );
    }
    if (showSecondary) {
      presentations.add(
        PurchaseEffectiveCostPresentation(
          label: isDecimal ? baseLabel : priceLabel,
          value: isDecimal ? baseCost : priceCost,
        ),
      );
    }
    if (!primaryIsSelected) {
      presentations.add(
        PurchaseEffectiveCostPresentation(
          label: selectedLabel,
          value: selectedCost,
          isSelected: true,
        ),
      );
    }
    return presentations;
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
