import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_business/kardex_business.dart';

Map<String, dynamic> _itemJson({int cost = 9000}) {
  return {
    'productId': 'p1',
    'productName': 'Acetaminofen',
    'code': 'ACE-01',
    'brandName': 'Marca',
    'imageUrl': 'https://example.com/p.png',
    'unitName': 'Caja x30',
    'baseUnitName': 'Tableta',
    'priceUnitName': 'Caja x30',
    'conversionFactor': 30,
    'priceUnitFactor': 30,
    'standardUnitName': 'Caja x30',
    'standardUnitFactor': 30,
    'quantity': 300,
    'bonusQuantity': 60,
    'totalQuantity': 360,
    'cost': cost,
    'discountType': 'percentage',
    'discountValue': 10,
    'grossSubtotal': 90000,
    'discountAmount': 9000,
    'netLineTotal': 81000,
    'finalLineTotal': 76950,
    'effectiveBaseUnitCost': 214,
    'effectivePriceUnitCost': 6413,
    'selectedPriceLevel': 2,
    'previousSalePrice': 10000,
    'updatedSalePrice': 12000,
    'expirationDate': 1700000000000,
  };
}

Map<String, dynamic> _purchaseJson() {
  return {
    'id': 'pe1',
    'supplierId': 's1',
    'supplierName': 'Proveedor Uno',
    'docNumber': 'C-0001',
    'supplierDocNumber': 'F-001',
    'docDate': 1700000000000,
    'branchId': 'b1',
    'paymentType': 'credit',
    'invoiceDiscountPercent': 10.0,
    'invoiceDiscountAmount': 9000,
    'additionalDiscountPercent': 5.0,
    'additionalDiscountAmount': 4050,
    'itemsSubtotal': 90000,
    'total': 76950,
    'useKardex': true,
    'registerAsExpense': true,
    'expenseId': 'exp1',
    'status': 'approved',
    'observations': 'Compra de prueba',
    'items': [_itemJson()],
    'createdBy': {'id': 'u1', 'name': 'Usuario'},
    'approvedBy': {'id': 'u2', 'name': 'Supervisor'},
    'approvedAt': 1700000001000,
    'cancelledBy': null,
    'cancelledAt': null,
    'cancelReason': null,
    'isDeleted': false,
    'deletedAt': null,
    'createdAt': 1700000000000,
    'updatedAt': null,
  };
}

void main() {
  group('PurchaseEntryInDb', () {
    test('mapea el contrato completo del backend', () {
      final entry = PurchaseEntryInDb.fromJson(_purchaseJson());

      expect(entry.id, 'pe1');
      expect(entry.docNumber, 'C-0001');
      expect(entry.supplierDocNumber, 'F-001');
      expect(entry.paymentType, PurchasePaymentType.credit);
      expect(entry.status, PurchaseEntryStatus.approved);
      expect(entry.useKardex, isTrue);
      expect(entry.registerAsExpense, isTrue);
      expect(entry.expenseId, 'exp1');
      expect(entry.approvedBy?.name, 'Supervisor');
      expect(entry.items, hasLength(1));
    });

    test('mapea la linea con costos efectivos y snapshot de unidades', () {
      final item = PurchaseEntryInDb.fromJson(_purchaseJson()).items.first;

      expect(item.productId, 'p1');
      expect(item.baseUnitName, 'Tableta');
      expect(item.priceUnitName, 'Caja x30');
      expect(item.conversionFactor, 30);
      expect(item.priceUnitFactor, 30);
      expect(item.quantity, 300);
      expect(item.bonusQuantity, 60);
      expect(item.totalQuantity, 360);
      expect(item.effectiveBaseUnitCost, 214);
      expect(item.effectivePriceUnitCost, 6413);
      expect(item.discountType, PurchaseDiscountType.percentage);
      expect(item.selectedPriceLevel, 2);
      expect(item.previousSalePrice, 10000);
      expect(item.updatedSalePrice, 12000);
      expect(item.expirationDate, 1700000000000);
    });

    test('toJson conserva el contrato camelCase', () {
      final json = PurchaseEntryInDb.fromJson(_purchaseJson()).toJson();

      expect(json['id'], 'pe1');
      expect(json['status'], 'approved');
      expect(json['paymentType'], 'credit');
      expect(json['items'][0]['effectivePriceUnitCost'], 6413);
    });

    test('valores faltantes usan defaults seguros', () {
      final entry = PurchaseEntryInDb.fromJson({
        'id': 'pe2',
        'supplierId': 's1',
        'docDate': 1,
        'branchId': 'b1',
        'items': [],
        'createdBy': {'id': 'u1', 'name': 'Usuario'},
        'createdAt': 1,
      });

      expect(entry.paymentType, PurchasePaymentType.cash);
      expect(entry.status, PurchaseEntryStatus.pending);
      expect(entry.useKardex, isTrue);
      expect(entry.registerAsExpense, isFalse);
      expect(entry.items, isEmpty);
    });
  });

  group('CreatePurchaseEntry', () {
    test('solo envia insumos y no totales ni status', () {
      const request = CreatePurchaseEntry(
        supplierId: 's1',
        supplierDocNumber: ' F-001 ',
        docDate: 1700000000000,
        paymentType: PurchasePaymentType.credit,
        invoiceDiscountPercent: 10,
        additionalDiscountPercent: 5,
        useKardex: false,
        registerAsExpense: true,
        observations: ' nota ',
        items: [
          CreatePurchaseEntryItem(
            productId: 'p1',
            unitName: 'Caja x30',
            conversionFactor: 30,
            quantity: 300,
            bonusQuantity: 60,
            cost: 9000,
            discountType: PurchaseDiscountType.percentage,
            discountValue: 10,
            selectedPriceLevel: 2,
            updatedSalePrice: 12000,
          ),
        ],
      );

      final json = request.toJson();

      expect(json['supplierDocNumber'], 'F-001');
      expect(json['observations'], 'nota');
      expect(json.containsKey('total'), isFalse);
      expect(json.containsKey('status'), isFalse);
      expect(json.containsKey('docNumber'), isFalse);
      expect(json.containsKey('expenseId'), isFalse);
      expect(json['items'][0]['quantity'], 300);
      expect(json['items'][0]['discountType'], 'percentage');
      expect(json['items'][0]['updatedSalePrice'], 12000);
    });
  });

  group('UpdatePurchaseEntry', () {
    test('serializa solo los campos enviados', () {
      const update = UpdatePurchaseEntry(
        supplierDocNumber: ' F-002 ',
        invoiceDiscountPercent: 0,
        items: [
          CreatePurchaseEntryItem(
            productId: 'p1',
            quantity: 10,
            cost: 500,
          ),
        ],
      );

      final json = update.toJson();

      expect(json['supplierDocNumber'], 'F-002');
      expect(json['invoiceDiscountPercent'], 0);
      expect(json.containsKey('supplierId'), isFalse);
      expect(json.containsKey('useKardex'), isFalse);
      expect(json['items'], hasLength(1));
    });
  });

  group('ApprovePurchaseEntry y CancelPurchaseEntry', () {
    test('aprobacion vacia envia un cuerpo vacio', () {
      const body = ApprovePurchaseEntry();
      expect(body.toJson(), isEmpty);
    });

    test('aprobacion incluye las banderas despachadas', () {
      const body = ApprovePurchaseEntry(
        useKardex: false,
        registerAsExpense: true,
      );
      expect(body.toJson(), {'useKardex': false, 'registerAsExpense': true});
    });

    test('cancelacion recorta el motivo', () {
      const body = CancelPurchaseEntry(reason: ' motivo ');
      expect(body.toJson(), {'reason': 'motivo'});
    });
  });

  group('PurchaseEntrySummaryInDb', () {
    test('mapea la fila del listado', () {
      final summary = PurchaseEntrySummaryInDb.fromJson({
        'id': 'pe1',
        'docNumber': 'C-0001',
        'supplierDocNumber': 'F-001',
        'supplierId': 's1',
        'supplierName': 'Proveedor Uno',
        'docDate': 1700000000000,
        'branchId': 'b1',
        'paymentType': 'cash',
        'status': 'pending',
        'useKardex': true,
        'itemsSubtotal': 100,
        'total': 90,
        'registerAsExpense': false,
        'expenseId': null,
        'itemsCount': 2,
        'createdAt': 1700000000000,
        'approvedAt': null,
        'cancelledAt': null,
      });

      expect(summary.docNumber, 'C-0001');
      expect(summary.status, PurchaseEntryStatus.pending);
      expect(summary.paymentType, PurchasePaymentType.cash);
      expect(summary.itemsCount, 2);
      expect(summary.total, 90);
    });

    test('fromPurchaseEntry adapta un documento completo', () {
      final entry = PurchaseEntryInDb.fromJson(_purchaseJson());
      final summary = PurchaseEntrySummaryInDb.fromPurchaseEntry(entry);

      expect(summary.id, entry.id);
      expect(summary.docNumber, entry.docNumber);
      expect(summary.supplierName, entry.supplierName);
      expect(summary.status, entry.status);
      expect(summary.itemsCount, 1);
      expect(summary.total, entry.total);
      expect(summary.expenseId, entry.expenseId);
    });
  });

  group('PurchaseEntryQueryParams', () {
    test('toMap omite nulos y conserva offset/limit', () {
      final params = PurchaseEntryQueryParams(
        offset: 10,
        limit: 25,
        branchId: 'b1',
        status: 'pending',
        paymentType: 'cash',
      );

      expect(params.toMap(), {
        'offset': '10',
        'limit': '25',
        'branchId': 'b1',
        'paymentType': 'cash',
        'status': 'pending',
      });
    });

    test('toMap incluye fechas y numeros de documento', () {
      final params = PurchaseEntryQueryParams(
        branchId: 'b1',
        supplierId: 's1',
        docNumber: 'C-0001',
        supplierDocNumber: 'F-001',
        startDate: 100,
        endDate: 200,
      );

      expect(params.toMap()['startDate'], '100');
      expect(params.toMap()['endDate'], '200');
      expect(params.toMap()['docNumber'], 'C-0001');
      expect(params.toMap()['supplierDocNumber'], 'F-001');
      expect(params.toMap()['supplierId'], 's1');
    });
  });

  group('costDecimal y NumberFormatter decimal', () {
    test('PurchaseEntryItem y CreatePurchaseEntryItem serializan costDecimal', () {
      final json = _itemJson(cost: 333)..['costDecimal'] = 333.3333;
      final item = PurchaseEntryItem.fromJson(json);

      expect(item.cost, 333);
      expect(item.costDecimal, 333.3333);
      expect(item.toJson()['costDecimal'], 333.3333);

      final copied = item.copyWith(costDecimal: 450.0);
      expect(copied.costDecimal, 450.0);

      final createItem = CreatePurchaseEntryItem.fromJson({
        'productId': 'p1',
        'conversionFactor': 30,
        'quantity': 30,
        'cost': 333,
        'costDecimal': 333.3333,
      });
      expect(createItem.costDecimal, 333.3333);
      expect(createItem.toJson()['costDecimal'], 333.3333);

      final legacyItem = PurchaseEntryItem.fromJson(_itemJson());
      expect(legacyItem.costDecimal, isNull);
    });

    test('NumberFormatter.convertDecimalToMoneyLike, convertCentsDecimalToMoneyLike y formatEditableCentsDecimal', () {
      final symbol = NumberFormatter.currencySymbol;

      expect(NumberFormatter.convertDecimalToMoneyLike(100.0), '${symbol}100.00');
      expect(NumberFormatter.convertDecimalToMoneyLike(3.3333), '${symbol}3.3333');
      expect(NumberFormatter.convertDecimalToMoneyLike(0.155), '${symbol}0.155');

      expect(NumberFormatter.formatEditableDecimal(100.0), '100.00');
      expect(NumberFormatter.formatEditableDecimal(3.3333), '3.3333');
      expect(NumberFormatter.formatEditableDecimal(0.155), '0.155');
      expect(NumberFormatter.formatEditableDecimal(3.333333), '3.3333');

      expect(NumberFormatter.convertCentsDecimalToMoneyLike(10000.0), '${symbol}100.00');
      expect(NumberFormatter.convertCentsDecimalToMoneyLike(333.3333), '${symbol}3.3333');
      expect(NumberFormatter.convertCentsDecimalToMoneyLike(125.55), '${symbol}1.2555');
      expect(NumberFormatter.convertCentsDecimalToMoneyLike(15.5), '${symbol}0.155');

      expect(NumberFormatter.formatEditableCentsDecimal(10000.0), '100.00');
      expect(NumberFormatter.formatEditableCentsDecimal(333.3333), '3.3333');
      expect(NumberFormatter.formatEditableCentsDecimal(125.55), '1.2555');
      expect(NumberFormatter.formatEditableCentsDecimal(15.5), '0.155');
    });
  });
}
