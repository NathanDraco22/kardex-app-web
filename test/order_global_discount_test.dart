import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_business/kardex_business.dart';

void main() {
  SaleItem buildItem({int price = 1000, int quantity = 2}) {
    return SaleItem(
      product: ProductItem(
        id: 'prod-1',
        name: 'Producto Prueba',
        code: 'P1',
        unitName: 'Unidad',
        productType: ProductType.item,
      ),
      selectedPrice: 1,
      cost: 500,
      price: price,
      quantity: quantity,
      subTotal: price * quantity,
      total: price * quantity,
    );
  }

  group('Order global discount serialization & projection', () {
    test('CreateOrder and OrderInDb serialize and deserialize global discount', () {
      final createOrder = CreateOrder(
        branchId: 'br-1',
        clientId: 'cl-1',
        clientInfo: ClientInfo(name: 'Cliente', group: 'General', phone: '99999999'),
        saleItems: [buildItem()],
        status: OrderStatus.draft,
        paymentType: PaymentType.cash,
        discountType: DiscountType.percentage,
        discountValue: 10,
        invoiceDiscount: 200,
        totalCost: 1000,
        total: 1800,
        createdBy: const UserInfo(id: 'u-1', name: 'Admin'),
      );

      final json = createOrder.toJson();
      expect(json['discountType'], 'percentage');
      expect(json['discountValue'], 10);
      expect(json['invoiceDiscount'], 200);

      final parsed = CreateOrder.fromJson(json);
      expect(parsed.discountType, DiscountType.percentage);
      expect(parsed.discountValue, 10);
      expect(parsed.invoiceDiscount, 200);
      expect(parsed.itemsNetTotal, 2000);

      final inDb = OrderInDb.fromJson({
        ...json,
        'id': 'ord-1',
        'createdAt': 1700000000000,
      });
      expect(inDb.discountType, DiscountType.percentage);
      expect(inDb.invoiceDiscount, 200);

      final clearedCopy = inDb.copyWith(
        clearDiscountType: true,
        discountValue: 0,
        invoiceDiscount: 0,
        total: 2000,
      );
      expect(clearedCopy.discountType, isNull);
      expect(clearedCopy.discountValue, 0);
      expect(clearedCopy.invoiceDiscount, 0);
      expect(clearedCopy.total, 2000);
    });

    test('UpdateOrder encodes discount changes and explicit clearDiscount', () {
      final applyUpdate = UpdateOrder(
        discountType: DiscountType.amount,
        discountValue: 350,
      );
      final applyJson = applyUpdate.toJson();
      expect(applyJson['discountType'], 'amount');
      expect(applyJson['discountValue'], 350);

      final clearUpdate = UpdateOrder(clearDiscount: true);
      final clearJson = clearUpdate.toJson();
      expect(clearJson.containsKey('discountType'), isTrue);
      expect(clearJson['discountType'], isNull);
      expect(clearJson['discountValue'], 0);
    });

    test('InvoiceRounding.projectedInvoiceTotal applies global discount when enabled', () {
      InvoiceRounding.configureEnabledResolver(() => true);
      final total = InvoiceRounding.projectedInvoiceTotal(
        fallbackTotal: 1800,
        items: [buildItem(price: 1000, quantity: 2)],
        discountType: DiscountType.percentage,
        discountValue: 10,
      );
      expect(total, 1800);
      InvoiceRounding.configureEnabledResolver(null);
    });

    test('DiscountType.calculateDiscountAmount uses HALF_UP rounding on 1005 * 50%', () {
      final discount = DiscountType.calculateDiscountAmount(
        type: DiscountType.percentage,
        discountValue: 50,
        baseAmount: 1005,
      );
      expect(discount, 503);
    });
  });
}
