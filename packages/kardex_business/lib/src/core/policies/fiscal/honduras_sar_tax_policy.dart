import 'dart:math' as math;

import 'package:kardex_business/src/domain/models/common/fiscal_models.dart';
import 'package:kardex_business/src/domain/models/common/sale_item_model.dart';

/// Redondeo entero half-up seguro para montos no negativos en centavos.
int roundHalfUp(int numerator, int denominator) {
  if (denominator <= 0) {
    throw ArgumentError.value(
      denominator,
      'denominator',
      'El denominador debe ser mayor que cero.',
    );
  }
  if (numerator <= 0) {
    return 0;
  }
  return (numerator * 2 + denominator) ~/ (2 * denominator);
}

/// Política pura de cálculo de ISV y desglose fiscal para Honduras SAR.
class HondurasSarTaxPolicy {
  final bool pricesIncludeTax;
  final double defaultTaxRate;

  const HondurasSarTaxPolicy({
    this.pricesIncludeTax = true,
    this.defaultTaxRate = 15.0,
  });

  int _computeLineTax(int effectiveNet, int rateBps) {
    if (effectiveNet <= 0 || rateBps <= 0) {
      return 0;
    }
    if (pricesIncludeTax) {
      final base = roundHalfUp(effectiveNet * 10000, 10000 + rateBps);
      return effectiveNet - base;
    }
    return roundHalfUp(effectiveNet * rateBps, 10000);
  }

  /// Calcula el desglose fiscal SAR y el ISV por línea.
  ({FiscalTaxBreakdown breakdown, List<int> lineIvas}) calculateBreakdown(
    List<SaleItem> items, {
    int invoiceDiscount = 0,
    bool isExonerated = false,
  }) {
    if (items.isEmpty) {
      return (breakdown: FiscalTaxBreakdown.empty, lineIvas: <int>[]);
    }

    final lineNets = items
        .map((item) => math.max(0, item.subTotal - item.totalDiscount))
        .toList();
    final totalNet = lineNets.fold<int>(0, (sum, value) => sum + value);

    final allocated = List<int>.filled(lineNets.length, 0);
    if (invoiceDiscount > 0 && totalNet > 0) {
      var allocatedSum = 0;
      for (var idx = 0; idx < lineNets.length; idx++) {
        final share = (invoiceDiscount * lineNets[idx]) ~/ totalNet;
        allocated[idx] = share;
        allocatedSum += share;
      }
      final residual = invoiceDiscount - allocatedSum;
      if (residual > 0) {
        var maxIdx = 0;
        for (var idx = 1; idx < lineNets.length; idx++) {
          if (lineNets[idx] > lineNets[maxIdx]) {
            maxIdx = idx;
          }
        }
        allocated[maxIdx] += residual;
      }
    }

    final effectiveNets = List<int>.generate(
      lineNets.length,
      (idx) => math.max(0, lineNets[idx] - allocated[idx]),
    );

    var exemptAmount = 0;
    var exoneratedAmount = 0;
    var nonSubjectAmount = 0;
    var zeroRateAmount = 0;
    final taxedGroups = <double, List<int>>{};

    for (var idx = 0; idx < items.length; idx++) {
      final effectiveNet = effectiveNets[idx];
      var category = items[idx].taxCategory;
      if (isExonerated && category == TaxCategory.taxed) {
        category = TaxCategory.exonerated;
      }

      switch (category) {
        case TaxCategory.taxed:
          final rate = items[idx].taxRate > 0
              ? items[idx].taxRate
              : defaultTaxRate;
          (taxedGroups[rate] ??= <int>[]).add(idx);
        case TaxCategory.exempt:
          exemptAmount += effectiveNet;
        case TaxCategory.exonerated:
          exoneratedAmount += effectiveNet;
        case TaxCategory.nonSubject:
          nonSubjectAmount += effectiveNet;
        case TaxCategory.zeroRate:
          zeroRateAmount += effectiveNet;
      }
    }

    final lineIvas = List<int>.filled(items.length, 0);
    final taxLines = <FiscalTaxLine>[];
    var totalTax = 0;

    final sortedRates = taxedGroups.keys.toList()..sort();
    for (final rate in sortedRates) {
      final groupIndices = taxedGroups[rate]!;
      final subtotal = groupIndices.fold<int>(
        0,
        (sum, idx) => sum + effectiveNets[idx],
      );
      final rateBps = (rate * 100).round();

      final int base;
      final int isv;
      if (pricesIncludeTax) {
        base = roundHalfUp(subtotal * 10000, 10000 + rateBps);
        isv = subtotal - base;
      } else {
        base = subtotal;
        isv = roundHalfUp(subtotal * rateBps, 10000);
      }

      taxLines.add(FiscalTaxLine(rate: rate, baseAmount: base, taxAmount: isv));
      totalTax += isv;

      var groupLineTaxSum = 0;
      for (final idx in groupIndices) {
        final lineIsv = _computeLineTax(effectiveNets[idx], rateBps);
        lineIvas[idx] = lineIsv;
        groupLineTaxSum += lineIsv;
      }

      final taxResidual = isv - groupLineTaxSum;
      if (taxResidual != 0 && groupIndices.isNotEmpty) {
        var maxGroupIdx = groupIndices.first;
        for (final idx in groupIndices.skip(1)) {
          if (effectiveNets[idx] > effectiveNets[maxGroupIdx]) {
            maxGroupIdx = idx;
          }
        }
        lineIvas[maxGroupIdx] += taxResidual;
      }
    }

    final breakdown = FiscalTaxBreakdown(
      taxLines: taxLines,
      exemptAmount: exemptAmount,
      exoneratedAmount: exoneratedAmount,
      nonSubjectAmount: nonSubjectAmount,
      zeroRateAmount: zeroRateAmount,
      totalTax: totalTax,
    );
    return (breakdown: breakdown, lineIvas: lineIvas);
  }

  /// Proyecta el total a pagar en centavos según si los precios incluyen ISV.
  int projectTotalCents(
    List<SaleItem> items, {
    int invoiceDiscount = 0,
    bool isExonerated = false,
  }) {
    if (items.isEmpty) {
      return 0;
    }
    if (pricesIncludeTax) {
      final totalNet = items.fold<int>(
        0,
        (sum, item) => sum + math.max(0, item.subTotal - item.totalDiscount),
      );
      return math.max(0, totalNet - invoiceDiscount);
    }
    final (:breakdown, lineIvas: _) = calculateBreakdown(
      items,
      invoiceDiscount: invoiceDiscount,
      isExonerated: isExonerated,
    );
    final taxedBase = breakdown.taxLines.fold<int>(
      0,
      (sum, line) => sum + line.baseAmount,
    );
    return taxedBase +
        breakdown.exemptAmount +
        breakdown.exoneratedAmount +
        breakdown.zeroRateAmount +
        breakdown.totalTax;
  }
}
