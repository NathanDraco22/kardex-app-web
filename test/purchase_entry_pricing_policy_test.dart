import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_business/kardex_business.dart';

void main() {
  group('divRoundHalfUp', () {
    test('redondea half-up con numeros positivos', () {
      expect(divRoundHalfUp(5, 2), 3);
      expect(divRoundHalfUp(463, 1), 463);
      expect(divRoundHalfUp(925, 2), 463);
      expect(divRoundHalfUp(9, 4), 2);
    });

    test('redondea half-up con numeros negativos', () {
      expect(divRoundHalfUp(-5, 2), -3);
      expect(divRoundHalfUp(-9, 4), -2);
    });

    test('rechaza denominador no positivo', () {
      expect(() => divRoundHalfUp(10, 0), throwsArgumentError);
      expect(() => divRoundHalfUp(10, -1), throwsArgumentError);
    });
  });

  group('toPurchaseEntryBasisPoints', () {
    test('convierte porcentajes con redondeo half-up', () {
      expect(toPurchaseEntryBasisPoints(10), 1000);
      expect(toPurchaseEntryBasisPoints(5), 500);
      expect(toPurchaseEntryBasisPoints(12.34), 1234);
      expect(toPurchaseEntryBasisPoints(12.345), 1235);
      expect(toPurchaseEntryBasisPoints(0.5), 50);
    });

    test('clampea fuera de rango', () {
      expect(toPurchaseEntryBasisPoints(-3), 0);
      expect(toPurchaseEntryBasisPoints(150), 10000);
    });
  });

  group('calculateLine - vectores del backend', () {
    final vectors = <(int, int, int, int, int, int, int, int)>[
      (250, 250, 0, 1, 0, 0, 250, 250),
      (300, 300, 60, 1, 0, 0, 250, 250),
      (300, 300, 60, 1, 1000, 500, 214, 214),
      (9000, 300, 60, 30, 0, 0, 250, 7500),
      (9000, 300, 60, 30, 1000, 500, 214, 6413),
      (10000, 10, 2, 1, 0, 0, 8333, 8333),
    ];

    for (final (cost, quantity, bonus, factor, invoiceBp, additionalBp, base, price) in vectors) {
      test('costo=$cost qty=$quantity bonus=$bonus factor=$factor '
          'invoiceBp=$invoiceBp additionalBp=$additionalBp', () {
        final line = PurchaseEntryPricingPolicy.calculateLine(
          cost: cost,
          quantity: quantity,
          bonusQuantity: bonus,
          priceUnitFactor: factor,
          invoiceBasisPoints: invoiceBp,
          additionalBasisPoints: additionalBp,
        );

        expect(line.effectiveBaseUnitCost, base);
        expect(line.effectivePriceUnitCost, price);
      });
    }

    test('caso farmacia: los dos costos son independientes', () {
      final line = PurchaseEntryPricingPolicy.calculateLine(
        cost: 9000,
        quantity: 300,
        bonusQuantity: 60,
        priceUnitFactor: 30,
        invoiceBasisPoints: 1000,
        additionalBasisPoints: 500,
      );

      expect(line.effectiveBaseUnitCost, 214);
      expect(line.effectivePriceUnitCost, 6413);
      expect(line.effectiveBaseUnitCost * 30, isNot(line.effectivePriceUnitCost));
      expect(line.totalQuantity, 360);
      expect(line.grossSubtotal, 90000);
      expect(line.finalLineTotal, 76950);
    });

    test('bonificacion simple 10 + 2 a 100.00', () {
      final line = PurchaseEntryPricingPolicy.calculateLine(
        cost: 10000,
        quantity: 10,
        bonusQuantity: 2,
      );

      expect(line.grossSubtotal, 100000);
      expect(line.finalLineTotal, 100000);
      expect(line.effectiveBaseUnitCost, 8333);
      expect(line.effectivePriceUnitCost, 8333);
    });

    test('escala decimal 2.5 kg = 250 unidades base con factor 100', () {
      final line = PurchaseEntryPricingPolicy.calculateLine(
        cost: 25000,
        quantity: 250,
        priceUnitFactor: 100,
      );

      expect(line.grossSubtotal, 62500);
      expect(line.effectiveBaseUnitCost, 250);
      expect(line.effectivePriceUnitCost, 25000);
    });

    test('displayEffectiveCost por caja usa finalLineTotal, no baseUnitCost', () {
      const line = PurchaseEntryLineCalculation(
        grossSubtotal: 90000,
        discountAmount: 0,
        netLineTotal: 90000,
        finalLineTotal: 76950,
        totalQuantity: 360,
        effectiveBaseUnitCost: 214,
        effectivePriceUnitCost: 6413,
      );

      final displayEffectiveCost =
          PurchaseEntryPricingPolicy.displayEffectiveCost(
        finalLineTotal: line.finalLineTotal,
        totalQuantityBase: line.totalQuantity,
        conversionFactor: 30,
      );

      expect(displayEffectiveCost, 6413);
      expect(displayEffectiveCost, isNot(line.effectiveBaseUnitCost * 30));
      expect(line.effectiveBaseUnitCost, 214);
    });

    test('displayEffectiveCost devuelve 0 sin cantidad', () {
      expect(
        PurchaseEntryPricingPolicy.displayEffectiveCost(
          finalLineTotal: 1000,
          totalQuantityBase: 0,
          conversionFactor: 30,
        ),
        0,
      );
    });
  });

  group('calculateLine - descuentos de linea', () {
    test('sin descuento ignora el valor', () {
      final line = PurchaseEntryPricingPolicy.calculateLine(
        cost: 10000,
        quantity: 10,
        discountType: 'none',
        discountValue: 5000,
      );
      expect(line.grossSubtotal, 100000);
      expect(line.discountAmount, 0);
      expect(line.netLineTotal, 100000);
    });

    test('descuento porcentual', () {
      final line = PurchaseEntryPricingPolicy.calculateLine(
        cost: 10000,
        quantity: 10,
        discountType: 'percentage',
        discountValue: 10,
      );
      expect(line.grossSubtotal, 100000);
      expect(line.discountAmount, 10000);
      expect(line.netLineTotal, 90000);
    });

    test('descuento por monto', () {
      final line = PurchaseEntryPricingPolicy.calculateLine(
        cost: 10000,
        quantity: 10,
        discountType: 'amount',
        discountValue: 15000,
      );
      expect(line.grossSubtotal, 100000);
      expect(line.discountAmount, 15000);
      expect(line.netLineTotal, 85000);
    });

    test('descuento por monto no supera el bruto', () {
      final line = PurchaseEntryPricingPolicy.calculateLine(
        cost: 10000,
        quantity: 10,
        discountType: 'amount',
        discountValue: 999999,
      );
      expect(line.discountAmount, 100000);
      expect(line.netLineTotal, 0);
    });

    test('descuento porcentual se clampea a 100', () {
      final line = PurchaseEntryPricingPolicy.calculateLine(
        cost: 10000,
        quantity: 10,
        discountType: 'percentage',
        discountValue: 150,
      );
      expect(line.discountAmount, 100000);
      expect(line.netLineTotal, 0);
    });
  });

  group('calculateLine - descuentos globales en cascada', () {
    test('descuentos de factura y pronto pago reducen el costo de inventario', () {
      final line = PurchaseEntryPricingPolicy.calculateLine(
        cost: 9000,
        quantity: 300,
        bonusQuantity: 60,
        priceUnitFactor: 30,
        invoiceBasisPoints: 1000,
        additionalBasisPoints: 500,
      );

      expect(line.netLineTotal, 90000);
      expect(line.finalLineTotal, 76950);
      expect(line.effectiveBaseUnitCost, 214);
      expect(line.effectivePriceUnitCost, 6413);
    });

    test('applyGlobalDiscountsToCost=false mantiene el costo de inventario', () {
      final line = PurchaseEntryPricingPolicy.calculateLine(
        cost: 300,
        quantity: 300,
        bonusQuantity: 60,
        priceUnitFactor: 1,
        invoiceBasisPoints: 0,
        additionalBasisPoints: 0,
      );
      expect(line.effectiveBaseUnitCost, 250);
      expect(line.effectivePriceUnitCost, 250);
    });

    test('resuelve basis points financieros y de costo', () {
      final resolved = PurchaseEntryPricingPolicy.resolveDiscountBasisPoints(
        invoiceDiscountPercent: 10,
        additionalDiscountPercent: 5,
        allowsInvoiceDiscount: true,
        allowsAdditionalDiscount: true,
        appliesGlobalDiscountsToCost: false,
      );

      expect(resolved.invoiceBasisPoints, 1000);
      expect(resolved.additionalBasisPoints, 500);
      expect(resolved.costInvoiceBasisPoints, 0);
      expect(resolved.costAdditionalBasisPoints, 0);
    });

    test('toggles apagados llevan sus basis points a cero', () {
      final resolved = PurchaseEntryPricingPolicy.resolveDiscountBasisPoints(
        invoiceDiscountPercent: 10,
        additionalDiscountPercent: 5,
        allowsInvoiceDiscount: false,
        allowsAdditionalDiscount: false,
        appliesGlobalDiscountsToCost: true,
      );

      expect(resolved.invoiceBasisPoints, 0);
      expect(resolved.additionalBasisPoints, 0);
      expect(resolved.costInvoiceBasisPoints, 0);
      expect(resolved.costAdditionalBasisPoints, 0);
    });
  });

  group('calculateTotals', () {
    test('usa netLineTotal y aplica descuentos en cascada', () {
      final totals = PurchaseEntryPricingPolicy.calculateTotals(
        [90000],
        invoiceBasisPoints: 1000,
        additionalBasisPoints: 500,
      );

      expect(totals.itemsSubtotal, 90000);
      expect(totals.invoiceDiscountAmount, 9000);
      expect(totals.additionalDiscountAmount, 4050);
      expect(totals.total, 76950);
    });

    test('suma varias lineas y clampea negativos', () {
      final totals = PurchaseEntryPricingPolicy.calculateTotals(
        [10000, -500, 2500],
      );
      expect(totals.itemsSubtotal, 12500);
      expect(totals.total, 12500);
    });

    test('descuentos fuera de rango se clampean', () {
      final totals = PurchaseEntryPricingPolicy.calculateTotals(
        [10000],
        invoiceBasisPoints: 20000,
        additionalBasisPoints: -500,
      );
      expect(totals.invoiceDiscountAmount, 10000);
      expect(totals.additionalDiscountAmount, 0);
      expect(totals.total, 0);
    });
  });

  group('redondeo half-up', () {
    test('463.5 redondea a 463 segun el vector del backend', () {
      // 1850 * 25 / 100 = 462.5. El vector del backend espera 463.
      final line = PurchaseEntryPricingPolicy.calculateLine(
        cost: 1850,
        quantity: 25,
        priceUnitFactor: 100,
      );
      expect(line.grossSubtotal, 463);
    });

    test('cantidad cero devuelve costos cero', () {
      final line = PurchaseEntryPricingPolicy.calculateLine(
        cost: 1000,
        quantity: 0,
      );
      expect(line.totalQuantity, 0);
      expect(line.effectiveBaseUnitCost, 0);
      expect(line.effectivePriceUnitCost, 0);
    });
  });

  group('impuesto global en compras', () {
    test('calculateLine suma impuesto al costo efectivo', () {
      final line = PurchaseEntryPricingPolicy.calculateLine(
        cost: 10000,
        quantity: 2,
        taxBasisPoints: 1500,
      );
      expect(line.netLineTotal, 20000);
      expect(line.taxAmount, 3000);
      expect(line.finalLineTotal, 23000);
      expect(line.effectiveBaseUnitCost, 11500);
      expect(line.effectivePriceUnitCost, 11500);
    });

    test('calculateLine aplica descuento global antes del impuesto', () {
      final line = PurchaseEntryPricingPolicy.calculateLine(
        cost: 10000,
        quantity: 10,
        invoiceBasisPoints: 1000,
        taxBasisPoints: 1500,
      );
      expect(line.netLineTotal, 100000);
      expect(line.taxAmount, 13500);
      expect(line.finalLineTotal, 103500);
      expect(line.effectiveBaseUnitCost, 10350);
    });

    test('calculateTotals calcula impuesto solo sobre lineas gravadas', () {
      final totals = PurchaseEntryPricingPolicy.calculateTotals(
        [20000, 10000],
        invoiceBasisPoints: 1000,
        applyTaxFlags: [true, false],
        taxBasisPoints: 1500,
      );
      expect(totals.itemsSubtotal, 30000);
      expect(totals.invoiceDiscountAmount, 3000);
      expect(totals.taxAmount, 2700);
      expect(totals.total, 29700);
    });

    test('AppSettingModel y AppSettingsPolicy usan IVA 15% por defecto', () {
      const settings = AppSettingModel.defaults;
      const policy = AppSettingsPolicy(settings);

      expect(settings.taxName, 'IVA');
      expect(settings.taxRate, 15.0);
      expect(policy.taxName, 'IVA');
      expect(policy.taxRate, 15.0);
      expect(policy.formattedTaxLabel, 'IVA (15%)');
    });
  });

  group('costDecimal de alta precision', () {
    test('caja x 30 a 100.00 calcula storedUnitCostDecimal, centavos y subtotal exacto', () {
      final storedDecimal = PurchaseEntryPricingPolicy.toStoredCostDecimal(
        10000.0,
        30,
      );
      final storedCents =
          PurchaseEntryPricingPolicy.costDecimalToCents(storedDecimal);

      expect(storedDecimal, 333.3333);
      expect(storedCents, 333);

      final oneBox = PurchaseEntryPricingPolicy.calculateLine(
        cost: storedCents,
        costDecimal: storedDecimal,
        quantity: 30,
      );
      expect(oneBox.grossSubtotal, 10000);
      expect(oneBox.effectiveBaseUnitCost, 333);

      final tenBoxes = PurchaseEntryPricingPolicy.calculateLine(
        cost: storedCents,
        costDecimal: storedDecimal,
        quantity: 300,
      );
      expect(tenBoxes.grossSubtotal, 100000);
    });

    test('costDecimal null mantiene comportamiento historico con cost en centavos', () {
      final line = PurchaseEntryPricingPolicy.calculateLine(
        cost: 333,
        costDecimal: null,
        quantity: 30,
      );
      expect(line.grossSubtotal, 9990);
      expect(line.effectiveBaseUnitCost, 333);
    });

    test('costDecimal no finito (NaN / Infinity) se sanitiza a cero sin lanzar error', () {
      for (final invalid in [double.infinity, double.negativeInfinity, double.nan]) {
        final line = PurchaseEntryPricingPolicy.calculateLine(
          cost: 0,
          costDecimal: invalid,
          quantity: 10,
        );
        expect(line.grossSubtotal, 0);
        expect(line.finalLineTotal, 0);
      }
    });
  });
}
