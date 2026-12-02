import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/models/purchase_product_result.dart';
import 'package:kardex_business/kardex_business.dart';

ProductInDbInBranch _product({
  String unitName = 'Tableta',
  String extraUnitName = 'Caja x30',
  int extraUnitFactor = 30,
  int priceUnitFactor = 1,
  int lastCost = 300,
  int averageCost = 300,
  int salePrice = 500,
  bool showBasicUnit = true,
}) {
  return ProductInDbInBranch(
    id: 'p1',
    name: 'Acetaminofen',
    code: 'ACE-01',
    unitName: unitName,
    tags: const [],
    hasIva: false,
    createdAt: DateTime.fromMillisecondsSinceEpoch(0),
    extraUnits: [ExtraUnit(name: extraUnitName, conversionFactor: extraUnitFactor)],
    defaultUnitIndex: 1,
    priceUnitFactor: priceUnitFactor,
    showBasicUnit: showBasicUnit,
    account: ProductAccountInDb(
      productId: 'p1',
      branchId: 'b1',
      currentStock: 360,
      averageCost: averageCost,
      lastCost: lastCost,
      maximumCost: 1000,
      createdAt: DateTime.fromMillisecondsSinceEpoch(0),
    ),
    saleProfile: ProductSaleProfileInDb(
      branchId: 'b1',
      productId: 'p1',
      salePrice: salePrice,
      salePrice2: salePrice + 100,
      salePrice3: salePrice + 200,
      salePrice4: salePrice + 300,
    ),
  );
}

void main() {
  group('PurchaseProductResult', () {
    test('inicia costo en factura en 0 para nueva línea en la unidad por defecto', () {
      final result = PurchaseProductResult(
        product: _product(),
        settings: const PurchaseEntrySettings(enabled: true),
      );

      expect(result.selectedUnitIndex, 1);
      expect(result.conversionFactor, 30);
      expect(result.selectedUnitName, 'Caja x30');
      expect(result.displayUnitCost, 0);
      expect(result.storedUnitCost, 0);
    });

    test('convierte cantidad, bonificación, costo y precio al cambiar de unidad', () {
      final result = PurchaseProductResult(
        product: _product(),
        settings: const PurchaseEntrySettings(enabled: true, useBonus: true),
        quantity: 10,
        bonusQuantity: 2,
        displayUnitCost: 9000,
      );
      expect(result.baseQuantity, 300);
      expect(result.baseBonusQuantity, 60);
      // El precio del perfil es por tableta (500). Mostrado en caja: 500*30.
      expect(result.displaySalePrice, 15000);

      result.setSelectedUnit(
        unitIndex: 0,
        newConversionFactor: 1,
        unitName: 'Tableta',
      );

      expect(result.conversionFactor, 1);
      expect(result.quantity, 300);
      expect(result.bonusQuantity, 60);
      expect(result.baseQuantity, 300);
      expect(result.baseBonusQuantity, 60);
      // El costo por tableta no cambia: 9000/30 = 300
      expect(result.displayUnitCost, 300);
      expect(result.storedUnitCost, 300);
      // Al pasar a tableta, el precio vuelve a 500.
      expect(result.displaySalePrice, 500);
    });

    test('calcula costos efectivos del caso farmacia', () {
      final result = PurchaseProductResult(
        product: _product(priceUnitFactor: 30, lastCost: 9000),
        settings: const PurchaseEntrySettings(
          enabled: true,
          useBonus: true,
          useInvoiceDiscount: true,
          useAdditionalDiscount: true,
          applyGlobalDiscountsToCost: true,
        ),
        invoiceDiscountPercent: 10,
        additionalDiscountPercent: 5,
        quantity: 10,
        bonusQuantity: 2,
        displayUnitCost: 9000,
      );

      expect(result.storedUnitCost, 9000);
      expect(result.effectiveBaseUnitCost, 214);
      expect(result.effectivePriceUnitCost, 6413);
      expect(result.displayEffectiveCost, 6413);
      expect(result.finalLineTotal, 76950);
      expect(result.netLineTotal, 90000);
      expect(result.totalQuantity, 360);
    });

    test('applyGlobalDiscountsToCost=false no reduce el costo de inventario', () {
      final result = PurchaseProductResult(
        product: _product(priceUnitFactor: 30, lastCost: 9000),
        settings: const PurchaseEntrySettings(
          enabled: true,
          useBonus: true,
          useInvoiceDiscount: true,
          useAdditionalDiscount: true,
          applyGlobalDiscountsToCost: false,
        ),
        invoiceDiscountPercent: 10,
        additionalDiscountPercent: 5,
        quantity: 10,
        bonusQuantity: 2,
        displayUnitCost: 9000,
      );

      expect(result.effectiveBaseUnitCost, 250);
      expect(result.effectivePriceUnitCost, 7500);
      // El descuento financiero se calcula aparte en los totales.
      expect(
        PurchaseEntryPricingPolicy.calculateTotals(
          [result.netLineTotal],
          invoiceBasisPoints: 1000,
          additionalBasisPoints: 500,
        ).total,
        76950,
      );
    });

    test('la bonificación no cuenta cuando la bandera está apagada', () {
      final result = PurchaseProductResult(
        product: _product(),
        settings: const PurchaseEntrySettings(enabled: true),
        quantity: 10,
        bonusQuantity: 2,
      );

      expect(result.allowsBonus, isFalse);
      expect(result.baseBonusQuantity, 0);
      expect(result.totalQuantity, 300);
    });

    test('precio de venta editado se convierte a la unidad de precio', () {
      final result = PurchaseProductResult(
        product: _product(),
        settings: const PurchaseEntrySettings(enabled: true),
      );

      expect(result.updatedSalePrice, isNull);
      result.markSalePriceEdited(12000);
      expect(result.salePriceEdited, isTrue);
      // 120.00 por caja / 30 = 4.00 por tableta.
      expect(result.updatedSalePrice, 400);
    });

    test('fromPersisted reconstruye cantidades y costos', () {
      const item = PurchaseEntryItem(
        productId: 'p1',
        productName: 'Acetaminofen',
        unitName: 'Caja x30',
        conversionFactor: 30,
        priceUnitFactor: 1,
        quantity: 300,
        bonusQuantity: 60,
        cost: 300,
        selectedPriceLevel: 2,
        updatedSalePrice: 600,
        expirationDate: 1700000000000,
        effectiveBaseUnitCost: 100,
        effectivePriceUnitCost: 100,
        netLineTotal: 30000,
      );

      final result = PurchaseProductResult.fromPersisted(
        product: _product(),
        item: item,
        settings: const PurchaseEntrySettings(enabled: true, useBonus: true),
      );

      expect(result.selectedUnitIndex, 1);
      expect(result.quantity, 10);
      expect(result.bonusQuantity, 2);
      expect(result.storedUnitCost, 300);
      expect(result.selectedPriceLevel, 2);
      expect(result.updatedSalePrice, 600);
      expect(result.expirationDate?.millisecondsSinceEpoch, 1700000000000);
    });

    test('identifica escala decimal continua solo con base 0.xx', () {
      final decimal = PurchaseProductResult(
        product: _product(
          unitName: '0.01 Libra',
          extraUnitName: 'Libra',
          extraUnitFactor: 100,
          priceUnitFactor: 100,
          lastCost: 2500,
        ),
        settings: const PurchaseEntrySettings(enabled: true),
      );

      expect(decimal.isContinuousDecimalScale, isTrue);
      expect(decimal.primaryEffectiveCostLabel, 'Libra');

      final discrete = PurchaseProductResult(
        product: _product(priceUnitFactor: 30),
        settings: const PurchaseEntrySettings(enabled: true),
      );
      expect(discrete.isContinuousDecimalScale, isFalse);
      expect(discrete.primaryEffectiveCostLabel, 'Tableta');
    });

    test('presenta el precio como principal en escala decimal continua', () {
      final result = PurchaseProductResult(
        product: _product(
          unitName: '0.01 Libra',
          extraUnitName: 'Libra',
          extraUnitFactor: 100,
          priceUnitFactor: 100,
          lastCost: 2500,
        ),
        settings: const PurchaseEntrySettings(enabled: true),
        quantity: 2.5,
        displayUnitCost: 2500,
      );

      final costs = result.effectiveCostPresentations;

      expect(costs, hasLength(1));
      expect(costs.single.label, 'Libra');
      expect(costs.single.value, 2500);
      expect(costs.single.isPrimary, isTrue);
      expect(costs.single.isSelected, isTrue);
    });

    test('presenta la unidad base como principal en empaque discreto', () {
      final result = PurchaseProductResult(
        product: _product(priceUnitFactor: 30),
        settings: const PurchaseEntrySettings(enabled: true),
        quantity: 10,
        displayUnitCost: 300,
      );

      final costs = result.effectiveCostPresentations;

      expect(costs, hasLength(2));
      expect(costs.first.label, 'Tableta');
      expect(costs.first.value, 10);
      expect(costs.first.isPrimary, isTrue);
      expect(costs.last.label, 'Caja x30');
      expect(costs.last.value, 300);
      expect(costs.last.isSelected, isTrue);
      expect(costs.last.isPrimary, isFalse);
    });
  });

  group('isContinuousDecimalScale (policy)', () {
    test('detecta 0.01 Libra con priceUnitFactor=100', () {
      expect(
        PurchaseEntryPricingPolicy.isContinuousDecimalScale(
          baseUnitName: '0.01 Libra',
          priceUnitFactor: 100,
        ),
        isTrue,
      );
    });

    test('no confunde un empaque discreto con una escala decimal', () {
      expect(
        PurchaseEntryPricingPolicy.isContinuousDecimalScale(
          baseUnitName: '1/4 Libra',
          priceUnitFactor: 4,
        ),
        isFalse,
      );
      expect(
        PurchaseEntryPricingPolicy.isContinuousDecimalScale(
          baseUnitName: 'Unidad',
          priceUnitFactor: 30,
        ),
        isFalse,
      );
    });
  });
}
