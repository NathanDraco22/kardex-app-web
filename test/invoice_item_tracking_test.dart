import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_business/kardex_business.dart';

ProductInDb _makeProduct({
  ProductType productType = ProductType.item,
  bool trackExpirationAndBatchInInvoice = false,
  bool trackUniqueIdInSale = false,
}) {
  return ProductInDb(
    id: 'prod-1',
    name: 'Producto Prueba',
    unitName: 'UND',
    categoryName: null,
    tags: const [],
    hasIva: false,
    productType: productType,
    createdAt: DateTime(2026),
    trackExpirationAndBatchInInvoice: trackExpirationAndBatchInInvoice,
    trackUniqueIdInSale: trackUniqueIdInSale,
  );
}

SaleItem _makeSaleItem({
  int quantity = 1,
  int bonQuantity = 0,
  int conversionFactor = 1,
  String uniqueId = '',
  String batchCode = '',
  String expirationDate = '',
  String productId = 'p1',
}) {
  return SaleItem(
    product: ProductItem(id: productId, name: 'Prod', unitName: 'UND'),
    selectedPrice: 1,
    quantity: quantity,
    bonQuantity: bonQuantity,
    conversionFactor: conversionFactor,
    cost: 100,
    price: 200,
    subTotal: 200,
    total: 200,
    expirationDate: expirationDate,
    batchCode: batchCode,
    uniqueId: uniqueId,
  );
}

void main() {
  group('AppSettingsPolicy - Vencimiento/Lote y UID', () {
    test('defaults to none and UID label', () {
      const policy = AppSettingsPolicy();
      final product = _makeProduct(
        trackExpirationAndBatchInInvoice: true,
        trackUniqueIdInSale: true,
      );

      expect(policy.invoiceExpirationAndBatchMode, ProductFeatureScope.none);
      expect(policy.saleUniqueIdMode, ProductFeatureScope.none);
      expect(policy.saleUniqueIdLabel, 'UID');
      expect(policy.showProductExpirationAndBatchToggle, isFalse);
      expect(policy.showProductUniqueIdToggle, isFalse);
      expect(policy.shouldCaptureExpirationAndBatch(product), isFalse);
      expect(policy.shouldCaptureUniqueId(product), isFalse);
      expect(policy.canUseSaleTerminal, isTrue);
    });

    test('mode all applies to inventory products regardless of product flags', () {
      const policy = AppSettingsPolicy(
        AppSettingModel(
          id: 'Default',
          createdAt: 0,
          invoiceExpirationAndBatchMode: ProductFeatureScope.all,
          saleUniqueIdMode: ProductFeatureScope.all,
          saleUniqueIdLabel: 'IMEI',
        ),
      );
      final product = _makeProduct(
        trackExpirationAndBatchInInvoice: false,
        trackUniqueIdInSale: false,
      );

      expect(policy.showProductExpirationAndBatchToggle, isFalse);
      expect(policy.showProductUniqueIdToggle, isFalse);
      expect(policy.shouldCaptureExpirationAndBatch(product), isTrue);
      expect(policy.shouldCaptureUniqueId(product), isTrue);
      expect(policy.invoiceDisplayConfig.showExpirationAndBatch, isTrue);
      expect(policy.invoiceDisplayConfig.showUniqueId, isTrue);
      expect(policy.invoiceDisplayConfig.saleUniqueIdLabel, 'IMEI');
      expect(policy.canUseSaleTerminal, isFalse);
    });

    test('mode all excludes services and non-inventory products', () {
      const policy = AppSettingsPolicy(
        AppSettingModel(
          id: 'Default',
          createdAt: 0,
          invoiceExpirationAndBatchMode: ProductFeatureScope.all,
          saleUniqueIdMode: ProductFeatureScope.all,
        ),
      );

      final service = _makeProduct(
        productType: ProductType.service,
        trackExpirationAndBatchInInvoice: true,
        trackUniqueIdInSale: true,
      );
      final nonInventory = _makeProduct(
        productType: ProductType.nonInventory,
        trackExpirationAndBatchInInvoice: true,
        trackUniqueIdInSale: true,
      );

      expect(policy.shouldCaptureExpirationAndBatch(service), isFalse);
      expect(policy.shouldCaptureUniqueId(service), isFalse);
      expect(policy.shouldCaptureExpirationAndBatch(nonInventory), isFalse);
      expect(policy.shouldCaptureUniqueId(nonInventory), isFalse);
    });

    test('mode some shows toggles and respects product flags', () {
      const policy = AppSettingsPolicy(
        AppSettingModel(
          id: 'Default',
          createdAt: 0,
          invoiceExpirationAndBatchMode: ProductFeatureScope.some,
          saleUniqueIdMode: ProductFeatureScope.some,
          saleUniqueIdLabel: 'Serie',
        ),
      );
      final enabledProduct = _makeProduct(
        trackExpirationAndBatchInInvoice: true,
        trackUniqueIdInSale: true,
      );
      final disabledProduct = _makeProduct();
      final service = _makeProduct(
        productType: ProductType.service,
        trackExpirationAndBatchInInvoice: true,
        trackUniqueIdInSale: true,
      );

      expect(policy.showProductExpirationAndBatchToggle, isTrue);
      expect(policy.showProductUniqueIdToggle, isTrue);
      expect(policy.shouldCaptureExpirationAndBatch(enabledProduct), isTrue);
      expect(policy.shouldCaptureUniqueId(enabledProduct), isTrue);
      expect(policy.shouldCaptureExpirationAndBatch(disabledProduct), isFalse);
      expect(policy.shouldCaptureUniqueId(disabledProduct), isFalse);
      expect(policy.shouldCaptureExpirationAndBatch(service), isFalse);
      expect(policy.shouldCaptureUniqueId(service), isFalse);
      expect(policy.canUseSaleTerminal, isFalse);
    });
  });

  group('SaleItem - Vencimiento, Lote y UID', () {
    test('defaults to empty strings and serializes cleanly', () {
      final item = _makeSaleItem();

      expect(item.expirationDate, '');
      expect(item.batchCode, '');
      expect(item.uniqueId, '');
      expect(item.trackingDetailLines(), isEmpty);

      final roundTrip = SaleItem.fromJson(item.toJson());
      expect(roundTrip.expirationDate, '');
      expect(roundTrip.batchCode, '');
      expect(roundTrip.uniqueId, '');
    });

    test('formats trackingDetailLines with custom UID label', () {
      final item = _makeSaleItem(
        expirationDate: '12/27',
        batchCode: 'L-42',
        uniqueId: 'IMEI-12345',
      );

      expect(
        item.trackingDetailLines(uniqueIdLabel: 'IMEI'),
        ['Lote: L-42 · Venc: 12/27', 'IMEI: IMEI-12345'],
      );
    });

    test('hides disabled or empty tracking values', () {
      final item = _makeSaleItem(
        expirationDate: '12/27',
        batchCode: 'L-42',
        uniqueId: 'IMEI-12345',
      );

      expect(
        item.trackingDetailLines(
          showExpirationAndBatch: false,
          showUniqueId: false,
        ),
        isEmpty,
      );
      expect(
        item.trackingDetailLines(showExpirationAndBatch: false),
        ['UID: IMEI-12345'],
      );
      expect(
        item.trackingDetailLines(showUniqueId: false),
        ['Lote: L-42 · Venc: 12/27'],
      );
    });
  });

  group('SaleTrackingPolicy - reglas de UID', () {
    test('empty UID allows normal quantity', () {
      final item = _makeSaleItem(quantity: 5);

      expect(SaleTrackingPolicy.validateDocument([item]), isNull);
    });

    test('UID requires exactly one paid base unit and no bonus', () {
      final valid = _makeSaleItem(uniqueId: 'IMEI-1');
      final invalidQuantity = _makeSaleItem(uniqueId: 'IMEI-2', quantity: 2);
      final invalidBonus = _makeSaleItem(
        uniqueId: 'IMEI-3',
        bonQuantity: 1,
      );
      final bonusOnly = _makeSaleItem(
        uniqueId: 'IMEI-4',
        quantity: 0,
        bonQuantity: 1,
      );
      final negativeBonus = _makeSaleItem(
        uniqueId: 'IMEI-5',
        quantity: 2,
        bonQuantity: -1,
      );
      final invalidUnit = _makeSaleItem(
        uniqueId: 'IMEI-6',
        conversionFactor: 6,
      );

      expect(SaleTrackingPolicy.validateDocument([valid]), isNull);
      for (final invalid in [
        invalidQuantity,
        invalidBonus,
        bonusOnly,
        negativeBonus,
        invalidUnit,
      ]) {
        expect(
          SaleTrackingPolicy.validateDocument([invalid]),
          contains('1 unidad base'),
        );
      }
    });

    test('same product with different UID is allowed', () {
      final items = [
        _makeSaleItem(uniqueId: 'IMEI-1'),
        _makeSaleItem(uniqueId: 'IMEI-2'),
      ];

      expect(SaleTrackingPolicy.validateDocument(items), isNull);
    });

    test('same UID repeated in a document is rejected', () {
      final items = [
        _makeSaleItem(uniqueId: 'IMEI-1'),
        _makeSaleItem(uniqueId: 'IMEI-1'),
      ];

      expect(
        SaleTrackingPolicy.validateDocument(items),
        contains('repetido'),
      );
    });
  });
}
