import 'package:kardex_business/src/domain/models/common/discount_type.dart';
import 'package:kardex_business/src/domain/models/common/sale_item_model.dart';

/// Entrada de una línea de factura para [InvoiceTotalsPolicy].
///
/// Los importes están en centavos. `discountType == null` equivale a `none`.
class InvoiceLineInput {
  const InvoiceLineInput({
    required this.index,
    required this.price,
    required this.quantity,
    this.priceUnitFactor = 1,
    this.discountType,
    this.discountValue = 0,
  });

  final int index;
  final int price;
  final int quantity;
  final int priceUnitFactor;
  final DiscountType? discountType;
  final int discountValue;
}

/// Entrada completa de la factura para [InvoiceTotalsPolicy].
class InvoiceTotalsInput {
  const InvoiceTotalsInput({
    required this.lines,
    this.discountType,
    this.discountValue = 0,
    this.roundUp = false,
  });

  /// Construye la entrada a partir de [SaleItem] ya materializados.
  ///
  /// El tipo/valor solicitado de cada línea se infiere igual que en el backend:
  /// `percentage` usa [SaleItem.discountPercentage], `amount` usa
  /// [SaleItem.totalDiscount] y, sin tipo explícito, se deduce por los valores.
  ///
  /// Si `price <= 0` o `quantity <= 0`, se reproduce el fallback histórico del
  /// backend: se conserva el subtotal recibido como precio de una sola unidad
  /// base (`priceUnitFactor = 1`).
  factory InvoiceTotalsInput.fromSaleItems({
    required List<SaleItem> saleItems,
    DiscountType? discountType,
    int discountValue = 0,
    bool roundUp = false,
  }) {
    return InvoiceTotalsInput(
      lines: [
        for (var index = 0; index < saleItems.length; index++)
          _lineInput(index, saleItems[index]),
      ],
      discountType: discountType,
      discountValue: discountValue,
      roundUp: roundUp,
    );
  }

  static InvoiceLineInput _lineInput(int index, SaleItem item) {
    final useStoredPriceAndQuantity = item.price > 0 && item.quantity > 0;
    final discountType = _requestedDiscountType(item);
    return InvoiceLineInput(
      index: index,
      price: useStoredPriceAndQuantity
          ? item.price
          : (item.subTotal < 0 ? 0 : item.subTotal),
      quantity: useStoredPriceAndQuantity ? item.quantity : 1,
      priceUnitFactor: useStoredPriceAndQuantity ? item.priceUnitFactor : 1,
      discountType: discountType,
      discountValue: _requestedDiscountValue(item, discountType),
    );
  }

  final List<InvoiceLineInput> lines;
  final DiscountType? discountType;
  final int discountValue;

  /// Reproduce el modo legado de `roundUpInvoiceTotals`.
  final bool roundUp;

  static DiscountType? _requestedDiscountType(SaleItem item) {
    if (item.discountType == DiscountType.percentage) {
      return DiscountType.percentage;
    }
    if (item.discountType == DiscountType.amount) {
      return DiscountType.amount;
    }
    if (item.discountPercentage > 0) {
      return DiscountType.percentage;
    }
    if (item.totalDiscount > 0) {
      return DiscountType.amount;
    }
    return null;
  }

  static int _requestedDiscountValue(SaleItem item, DiscountType? type) {
    if (type == DiscountType.percentage) {
      return item.discountPercentage;
    }
    if (type == DiscountType.amount) {
      return item.totalDiscount;
    }
    return 0;
  }
}

/// Totales de una línea ya repartidos por [InvoiceTotalsPolicy].
class InvoiceLineResult {
  const InvoiceLineResult({
    required this.index,
    required this.subTotal,
    required this.totalDiscount,
    required this.total,
  });

  final int index;
  final int subTotal;
  final int totalDiscount;
  final int total;
}

/// Resultado completo de [InvoiceTotalsPolicy].
class InvoiceTotalsResult {
  const InvoiceTotalsResult({
    required this.lines,
    required this.subTotal,
    required this.itemDiscounts,
    required this.itemsNetTotal,
    required this.invoiceDiscount,
    required this.total,
  });

  final List<InvoiceLineResult> lines;
  final int subTotal;
  final int itemDiscounts;
  final int itemsNetTotal;
  final int invoiceDiscount;
  final int total;

  int get totalDiscount => itemDiscounts + invoiceDiscount;
}

/// Política pura de redondeo y reparto de importes de factura.
///
/// Trabaja internamente en micro-centavos (`1 centavo = 1_000_000 micros`) para
/// no perder fracciones al sumar líneas. La salida siempre es `int` en centavos.
/// No conoce Flutter, cubits, repositorios ni I/O.
class InvoiceTotalsPolicy {
  const InvoiceTotalsPolicy._();

  static final BigInt _microsPerCent = BigInt.from(1000000);
  static final BigInt _oneHundred = BigInt.from(100);

  static InvoiceTotalsResult calculate(InvoiceTotalsInput input) {
    if (input.lines.isEmpty) {
      return const InvoiceTotalsResult(
        lines: [],
        subTotal: 0,
        itemDiscounts: 0,
        itemsNetTotal: 0,
        invoiceDiscount: 0,
        total: 0,
      );
    }

    return input.roundUp ? _calculateLegacy(input) : _calculateNormal(input);
  }

  static InvoiceTotalsResult _calculateNormal(InvoiceTotalsInput input) {
    final lineCount = input.lines.length;
    final grossMicros = List<BigInt>.filled(lineCount, BigInt.zero);
    final discountMicros = List<BigInt>.filled(lineCount, BigInt.zero);

    var grossSum = BigInt.zero;
    var discountSum = BigInt.zero;
    var netSum = BigInt.zero;

    for (var i = 0; i < lineCount; i++) {
      final line = input.lines[i];
      final factor = _safeFactor(line.priceUnitFactor);
      final quantity = _nonNegative(BigInt.from(line.quantity));
      final price = _nonNegative(BigInt.from(line.price));

      final gross = _divRoundHalfUp(price * quantity * _microsPerCent, factor);
      final discount = _lineDiscountMicros(
        type: line.discountType,
        value: line.discountValue,
        grossMicros: gross,
      );
      final net = gross - discount;

      grossMicros[i] = gross;
      discountMicros[i] = discount;
      grossSum += gross;
      discountSum += discount;
      netSum += net;
    }

    final subTotalTarget = _roundMicrosToCents(grossSum);
    var itemDiscountsTarget = _roundMicrosToCents(discountSum);
    itemDiscountsTarget = _clamp(
      itemDiscountsTarget,
      BigInt.zero,
      subTotalTarget,
    );
    final itemsNetTarget = subTotalTarget - itemDiscountsTarget;

    final invoiceDiscountMicros = _globalDiscountMicros(
      type: input.discountType,
      value: input.discountValue,
      baseMicros: netSum,
    );
    var invoiceDiscountTarget = _roundMicrosToCents(invoiceDiscountMicros);
    invoiceDiscountTarget = _clamp(
      invoiceDiscountTarget,
      BigInt.zero,
      itemsNetTarget,
    );

    final subTotals = _allocateSubTotals(
      grossMicros: grossMicros,
      lines: input.lines,
      target: subTotalTarget,
    );
    final discounts = _allocateDiscounts(
      discountMicros: discountMicros,
      lines: input.lines,
      subTotals: subTotals,
      target: itemDiscountsTarget,
    );

    final lineResults = <InvoiceLineResult>[];
    var subTotal = BigInt.zero;
    var itemDiscounts = BigInt.zero;
    var itemsNetTotal = BigInt.zero;
    for (var i = 0; i < lineCount; i++) {
      final lineSubTotal = subTotals[i];
      final lineDiscount = discounts[i];
      final lineTotal = lineSubTotal - lineDiscount;
      subTotal += lineSubTotal;
      itemDiscounts += lineDiscount;
      itemsNetTotal += lineTotal;
      lineResults.add(
        InvoiceLineResult(
          index: input.lines[i].index,
          subTotal: lineSubTotal.toInt(),
          totalDiscount: lineDiscount.toInt(),
          total: lineTotal.toInt(),
        ),
      );
    }

    final total = _nonNegative(itemsNetTotal - invoiceDiscountTarget);
    return InvoiceTotalsResult(
      lines: List.unmodifiable(lineResults),
      subTotal: subTotal.toInt(),
      itemDiscounts: itemDiscounts.toInt(),
      itemsNetTotal: itemsNetTotal.toInt(),
      invoiceDiscount: invoiceDiscountTarget.toInt(),
      total: total.toInt(),
    );
  }

  static InvoiceTotalsResult _calculateLegacy(InvoiceTotalsInput input) {
    final lineResults = <InvoiceLineResult>[];
    var subTotal = 0;
    var itemDiscounts = 0;
    var itemsNetTotal = 0;

    for (final line in input.lines) {
      final factor = _safeFactor(line.priceUnitFactor);
      final quantity = _nonNegative(BigInt.from(line.quantity));
      final price = _nonNegative(BigInt.from(line.price));

      final grossCents = _divRoundHalfUp(price * quantity, factor);
      final lineSubTotal = _roundUpWholeUnit(grossCents);
      final rawDiscount = _legacyLineDiscount(
        type: line.discountType,
        value: line.discountValue,
        subTotal: lineSubTotal,
      );
      final lineDiscount = _roundDownWholeUnit(rawDiscount);
      final lineTotal = lineSubTotal - lineDiscount;

      subTotal += lineSubTotal.toInt();
      itemDiscounts += lineDiscount.toInt();
      itemsNetTotal += lineTotal.toInt();
      lineResults.add(
        InvoiceLineResult(
          index: line.index,
          subTotal: lineSubTotal.toInt(),
          totalDiscount: lineDiscount.toInt(),
          total: lineTotal.toInt(),
        ),
      );
    }

    final itemsNet = BigInt.from(itemsNetTotal);
    final rawInvoiceDiscount = _legacyGlobalDiscount(
      type: input.discountType,
      value: input.discountValue,
      itemsNet: itemsNet,
    );
    final invoiceDiscount = _roundDownWholeUnit(rawInvoiceDiscount);
    final total = _nonNegative(itemsNet - invoiceDiscount);

    return InvoiceTotalsResult(
      lines: List.unmodifiable(lineResults),
      subTotal: subTotal,
      itemDiscounts: itemDiscounts,
      itemsNetTotal: itemsNetTotal,
      invoiceDiscount: invoiceDiscount.toInt(),
      total: total.toInt(),
    );
  }

  static List<BigInt> _allocateSubTotals({
    required List<BigInt> grossMicros,
    required List<InvoiceLineInput> lines,
    required BigInt target,
  }) {
    final subTotals = List<BigInt>.filled(lines.length, BigInt.zero);
    final remainders = List<BigInt>.filled(lines.length, BigInt.zero);
    var assigned = BigInt.zero;

    for (var i = 0; i < lines.length; i++) {
      final gross = grossMicros[i];
      final base = gross ~/ _microsPerCent;
      subTotals[i] = base;
      remainders[i] = gross % _microsPerCent;
      assigned += base;
    }

    final order = _remainderOrder(lines, remainders);
    var residual = target - assigned;
    while (residual > BigInt.zero) {
      var applied = false;
      for (final index in order) {
        if (residual == BigInt.zero) break;
        subTotals[index] += BigInt.one;
        residual -= BigInt.one;
        applied = true;
      }
      if (!applied) break;
    }
    return subTotals;
  }

  static List<BigInt> _allocateDiscounts({
    required List<BigInt> discountMicros,
    required List<InvoiceLineInput> lines,
    required List<BigInt> subTotals,
    required BigInt target,
  }) {
    final discounts = List<BigInt>.filled(lines.length, BigInt.zero);
    final remainders = List<BigInt>.filled(lines.length, BigInt.zero);
    var assigned = BigInt.zero;

    for (var i = 0; i < lines.length; i++) {
      final discount = discountMicros[i];
      final base = discount ~/ _microsPerCent;
      discounts[i] = base;
      remainders[i] = discount % _microsPerCent;
      assigned += base;
    }

    final order = _remainderOrder(lines, remainders);
    var residual = target - assigned;
    while (residual > BigInt.zero) {
      var applied = false;
      for (final index in order) {
        if (residual == BigInt.zero) break;
        if (discounts[index] >= subTotals[index]) continue;
        discounts[index] += BigInt.one;
        residual -= BigInt.one;
        applied = true;
      }
      if (!applied) break;
    }
    return discounts;
  }

  static List<int> _remainderOrder(
    List<InvoiceLineInput> lines,
    List<BigInt> remainders,
  ) {
    final order = List<int>.generate(lines.length, (index) => index);
    order.sort((a, b) {
      final byRemainder = remainders[b].compareTo(remainders[a]);
      if (byRemainder != 0) return byRemainder;
      final byIndex = lines[a].index.compareTo(lines[b].index);
      if (byIndex != 0) return byIndex;
      return a.compareTo(b);
    });
    return order;
  }

  static BigInt _lineDiscountMicros({
    required DiscountType? type,
    required int value,
    required BigInt grossMicros,
  }) {
    switch (type) {
      case DiscountType.percentage:
        final pct = _clamp(BigInt.from(value), BigInt.zero, _oneHundred);
        return _divRoundHalfUp(grossMicros * pct, _oneHundred);
      case DiscountType.amount:
        final amount = _nonNegative(BigInt.from(value)) * _microsPerCent;
        return amount < grossMicros ? amount : grossMicros;
      case null:
        return BigInt.zero;
    }
  }

  static BigInt _globalDiscountMicros({
    required DiscountType? type,
    required int value,
    required BigInt baseMicros,
  }) {
    switch (type) {
      case DiscountType.percentage:
        final pct = _clamp(BigInt.from(value), BigInt.zero, _oneHundred);
        return _divRoundHalfUp(baseMicros * pct, _oneHundred);
      case DiscountType.amount:
        final amount = _nonNegative(BigInt.from(value)) * _microsPerCent;
        return amount < baseMicros ? amount : baseMicros;
      case null:
        return BigInt.zero;
    }
  }

  static BigInt _legacyLineDiscount({
    required DiscountType? type,
    required int value,
    required BigInt subTotal,
  }) {
    switch (type) {
      case DiscountType.percentage:
        final pct = _clamp(BigInt.from(value), BigInt.zero, _oneHundred);
        return _divRoundHalfUp(subTotal * pct, _oneHundred);
      case DiscountType.amount:
        final amount = _nonNegative(BigInt.from(value));
        return amount < subTotal ? amount : subTotal;
      case null:
        return BigInt.zero;
    }
  }

  static BigInt _legacyGlobalDiscount({
    required DiscountType? type,
    required int value,
    required BigInt itemsNet,
  }) {
    switch (type) {
      case DiscountType.percentage:
        final pct = _clamp(BigInt.from(value), BigInt.zero, _oneHundred);
        return _divRoundHalfUp(itemsNet * pct, _oneHundred);
      case DiscountType.amount:
        final amount = _nonNegative(BigInt.from(value));
        return amount < itemsNet ? amount : itemsNet;
      case null:
        return BigInt.zero;
    }
  }

  static BigInt _divRoundHalfUp(BigInt numerator, BigInt denominator) {
    if (denominator <= BigInt.zero) {
      throw ArgumentError.value(
        denominator,
        'denominator',
        'El denominador debe ser mayor que cero.',
      );
    }
    if (numerator <= BigInt.zero) return BigInt.zero;
    return (numerator * BigInt.two + denominator) ~/ (denominator * BigInt.two);
  }

  static BigInt _roundMicrosToCents(BigInt micros) {
    return _divRoundHalfUp(micros, _microsPerCent);
  }

  static BigInt _roundUpWholeUnit(BigInt cents) {
    final safe = _nonNegative(cents);
    return ((safe + BigInt.from(99)) ~/ _oneHundred) * _oneHundred;
  }

  static BigInt _roundDownWholeUnit(BigInt cents) {
    final safe = _nonNegative(cents);
    return (safe ~/ _oneHundred) * _oneHundred;
  }

  static BigInt _safeFactor(int factor) {
    return factor > 0 ? BigInt.from(factor) : BigInt.one;
  }

  static BigInt _nonNegative(BigInt value) {
    return value < BigInt.zero ? BigInt.zero : value;
  }

  static BigInt _clamp(BigInt value, BigInt min, BigInt max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }
}
