import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_business/kardex_business.dart';

InvoiceLineInput _line({
  int index = 0,
  int price = 100,
  int quantity = 1,
  int priceUnitFactor = 1,
  DiscountType? discountType,
  int discountValue = 0,
}) {
  return InvoiceLineInput(
    index: index,
    price: price,
    quantity: quantity,
    priceUnitFactor: priceUnitFactor,
    discountType: discountType,
    discountValue: discountValue,
  );
}

InvoiceTotalsInput _input({
  required List<InvoiceLineInput> lines,
  DiscountType? discountType,
  int discountValue = 0,
  bool roundUp = false,
}) {
  return InvoiceTotalsInput(
    lines: lines,
    discountType: discountType,
    discountValue: discountValue,
    roundUp: roundUp,
  );
}

void _expectInvariants(InvoiceTotalsResult result) {
  expect(
    result.lines.fold<int>(0, (sum, line) => sum + line.subTotal),
    result.subTotal,
  );
  expect(
    result.lines.fold<int>(0, (sum, line) => sum + line.totalDiscount),
    result.itemDiscounts,
  );
  expect(
    result.lines.fold<int>(0, (sum, line) => sum + line.total),
    result.itemsNetTotal,
  );
  expect(result.total, result.itemsNetTotal - result.invoiceDiscount);
  for (final line in result.lines) {
    expect(line.total, line.subTotal - line.totalDiscount);
    expect(line.totalDiscount, greaterThanOrEqualTo(0));
    expect(line.totalDiscount, lessThanOrEqualTo(line.subTotal));
    expect(line.subTotal, greaterThanOrEqualTo(0));
    expect(line.total, greaterThanOrEqualTo(0));
  }
}

void main() {
  group('InvoiceTotalsPolicy - casos compartidos', () {
    test('reparte 100 en 3 líneas con factor 3: 34, 33, 33', () {
      final result = InvoiceTotalsPolicy.calculate(
        _input(
          lines: [
            _line(index: 0, price: 100, priceUnitFactor: 3),
            _line(index: 1, price: 100, priceUnitFactor: 3),
            _line(index: 2, price: 100, priceUnitFactor: 3),
          ],
        ),
      );

      expect(result.lines.map((line) => line.subTotal), [34, 33, 33]);
      expect(result.subTotal, 100);
      expect(result.itemDiscounts, 0);
      expect(result.itemsNetTotal, 100);
      expect(result.invoiceDiscount, 0);
      expect(result.total, 100);
      _expectInvariants(result);
    });

    test('descuento de línea 50% en 3 centavos: descuentos 1,1,0', () {
      final result = InvoiceTotalsPolicy.calculate(
        _input(
          lines: [
            _line(
              index: 0,
              price: 1,
              discountType: DiscountType.percentage,
              discountValue: 50,
            ),
            _line(
              index: 1,
              price: 1,
              discountType: DiscountType.percentage,
              discountValue: 50,
            ),
            _line(
              index: 2,
              price: 1,
              discountType: DiscountType.percentage,
              discountValue: 50,
            ),
          ],
        ),
      );

      expect(result.lines.map((line) => line.subTotal), [1, 1, 1]);
      expect(result.lines.map((line) => line.totalDiscount), [1, 1, 0]);
      expect(result.lines.map((line) => line.total), [0, 0, 1]);
      expect(result.itemDiscounts, 2);
      expect(result.total, 1);
      _expectInvariants(result);
    });

    test('descuento global amount=1 sobre 3 centavos: total 2', () {
      final result = InvoiceTotalsPolicy.calculate(
        _input(
          lines: [
            _line(index: 0, price: 1),
            _line(index: 1, price: 1),
            _line(index: 2, price: 1),
          ],
          discountType: DiscountType.amount,
          discountValue: 1,
        ),
      );

      expect(result.subTotal, 3);
      expect(result.itemDiscounts, 0);
      expect(result.itemsNetTotal, 3);
      expect(result.invoiceDiscount, 1);
      expect(result.total, 2);
      _expectInvariants(result);
    });

    test('descuento global 50% sobre 3 centavos: total 1', () {
      final result = InvoiceTotalsPolicy.calculate(
        _input(
          lines: [
            _line(index: 0, price: 1),
            _line(index: 1, price: 1),
            _line(index: 2, price: 1),
          ],
          discountType: DiscountType.percentage,
          discountValue: 50,
        ),
      );

      expect(result.invoiceDiscount, 2);
      expect(result.total, 1);
      _expectInvariants(result);
    });

    test('descuento amount mayor al bruto se limita al bruto', () {
      final result = InvoiceTotalsPolicy.calculate(
        _input(
          lines: [
            _line(
              index: 0,
              price: 100,
              discountType: DiscountType.amount,
              discountValue: 200,
            ),
          ],
        ),
      );

      expect(result.lines.single.subTotal, 100);
      expect(result.lines.single.totalDiscount, 100);
      expect(result.lines.single.total, 0);
      expect(result.itemDiscounts, 100);
      expect(result.total, 0);
      _expectInvariants(result);
    });

    test('quantity=0 y factor=0 se normalizan sin negativos', () {
      final result = InvoiceTotalsPolicy.calculate(
        _input(
          lines: [
            _line(index: 0, price: 100, quantity: 0),
            _line(index: 1, price: 100, quantity: 1, priceUnitFactor: 0),
          ],
        ),
      );

      expect(result.lines.map((line) => line.subTotal), [0, 100]);
      expect(result.subTotal, 100);
      expect(result.total, 100);
      _expectInvariants(result);
    });

    test('round_up reproduce el subtotal legado de 33 a 100', () {
      final result = InvoiceTotalsPolicy.calculate(
        _input(
          lines: [
            _line(index: 0, price: 100, priceUnitFactor: 3),
          ],
          roundUp: true,
        ),
      );

      expect(result.lines.single.subTotal, 100);
      expect(result.lines.single.total, 100);
      expect(result.subTotal, 100);
      expect(result.total, 100);
      _expectInvariants(result);
    });
  });

  group('InvoiceTotalsPolicy - invariantes adicionales', () {
    test('mantiene invariantes con mezcla de descuentos y redondeos', () {
      final result = InvoiceTotalsPolicy.calculate(
        _input(
          lines: [
            _line(
              index: 0,
              price: 101,
              quantity: 2,
              priceUnitFactor: 3,
              discountType: DiscountType.percentage,
              discountValue: 33,
            ),
            _line(
              index: 1,
              price: 7,
              quantity: 5,
              priceUnitFactor: 7,
              discountType: DiscountType.amount,
              discountValue: 3,
            ),
            _line(index: 2, price: 999, quantity: 1),
            _line(index: 3, price: 1, quantity: 0),
          ],
          discountType: DiscountType.percentage,
          discountValue: 17,
        ),
      );

      _expectInvariants(result);
      expect(result.total, greaterThanOrEqualTo(0));
      expect(result.invoiceDiscount, lessThanOrEqualTo(result.itemsNetTotal));
    });

    test('round_up también respeta invariantes con descuento global', () {
      final result = InvoiceTotalsPolicy.calculate(
        _input(
          lines: [
            _line(
              index: 0,
              price: 1012,
              discountType: DiscountType.percentage,
              discountValue: 15,
            ),
            _line(index: 1, price: 250, quantity: 3),
          ],
          discountType: DiscountType.percentage,
          discountValue: 10,
          roundUp: true,
        ),
      );

      _expectInvariants(result);
      expect(result.total, greaterThanOrEqualTo(0));
    });

    test('caso mixto de paridad cross-stack mantiene cabecera y líneas', () {
      final result = InvoiceTotalsPolicy.calculate(
        _input(
          lines: [
            _line(
              index: 0,
              price: 100,
              quantity: 2,
              priceUnitFactor: 3,
              discountType: DiscountType.percentage,
              discountValue: 10,
            ),
            _line(
              index: 1,
              price: 33,
              quantity: 1,
              discountType: DiscountType.amount,
              discountValue: 7,
            ),
            _line(index: 2, price: 199, quantity: 1),
          ],
          discountType: DiscountType.percentage,
          discountValue: 5,
        ),
      );

      _expectInvariants(result);
      expect(result.subTotal, 299);
      expect(result.itemDiscounts, 14);
      expect(result.itemsNetTotal, 285);
      expect(result.invoiceDiscount, 14);
      expect(result.total, 271);
    });

    test('entrada vacía retorna todos los totales en cero', () {
      final result = InvoiceTotalsPolicy.calculate(
        _input(
          lines: [],
          discountType: DiscountType.percentage,
          discountValue: 10,
        ),
      );

      _expectInvariants(result);
      expect(result.lines, isEmpty);
      expect(result.subTotal, 0);
      expect(result.itemDiscounts, 0);
      expect(result.itemsNetTotal, 0);
      expect(result.invoiceDiscount, 0);
      expect(result.total, 0);
    });

    test('fromSaleItems reconstruye el tipo y valor solicitado', () {
      final items = [
        SaleItem(
          product: ProductItem(id: 'p1', name: 'Producto', unitName: 'UND'),
          selectedPrice: 1,
          quantity: 2,
          cost: 50,
          price: 100,
          subTotal: 200,
          discountType: DiscountType.amount,
          totalDiscount: 25,
          total: 175,
        ),
        SaleItem(
          product: ProductItem(id: 'p2', name: 'Producto 2', unitName: 'UND'),
          selectedPrice: 1,
          quantity: 1,
          cost: 50,
          price: 300,
          subTotal: 300,
          discountType: DiscountType.percentage,
          discountPercentage: 10,
          totalDiscount: 30,
          total: 270,
        ),
      ];

      final input = InvoiceTotalsInput.fromSaleItems(saleItems: items);

      expect(input.lines[0].discountType, DiscountType.amount);
      expect(input.lines[0].discountValue, 25);
      expect(input.lines[1].discountType, DiscountType.percentage);
      expect(input.lines[1].discountValue, 10);

      final result = InvoiceTotalsPolicy.calculate(input);
      expect(result.subTotal, 500);
      expect(result.itemDiscounts, 55);
      expect(result.total, 445);
      _expectInvariants(result);
    });
    test('fromSaleItems reproduce el fallback histórico de price/quantity', () {
      SaleItem buildItem({
        required int price,
        required int quantity,
        required int subTotal,
      }) {
        return SaleItem(
          product: ProductItem(id: 'p1', name: 'Producto', unitName: 'UND'),
          selectedPrice: 1,
          quantity: quantity,
          cost: 50,
          price: price,
          subTotal: subTotal,
          total: subTotal,
        );
      }

      final zeroPriceInput = InvoiceTotalsInput.fromSaleItems(
        saleItems: [
          buildItem(price: 0, quantity: 1, subTotal: 1000),
        ],
      );
      expect(zeroPriceInput.lines.single.price, 1000);
      expect(zeroPriceInput.lines.single.quantity, 1);
      expect(zeroPriceInput.lines.single.priceUnitFactor, 1);
      final zeroPriceResult = InvoiceTotalsPolicy.calculate(zeroPriceInput);
      expect(zeroPriceResult.subTotal, 1000);
      expect(zeroPriceResult.total, 1000);

      final zeroQuantityInput = InvoiceTotalsInput.fromSaleItems(
        saleItems: [
          buildItem(price: 100, quantity: 0, subTotal: 1000),
        ],
      );
      expect(zeroQuantityInput.lines.single.price, 1000);
      expect(zeroQuantityInput.lines.single.quantity, 1);
      expect(zeroQuantityInput.lines.single.priceUnitFactor, 1);
      final zeroQuantityResult = InvoiceTotalsPolicy.calculate(
        zeroQuantityInput,
      );
      expect(zeroQuantityResult.subTotal, 1000);
      expect(zeroQuantityResult.total, 1000);

      final zeroSubTotalInput = InvoiceTotalsInput.fromSaleItems(
        saleItems: [
          buildItem(price: 0, quantity: 1, subTotal: 0),
        ],
      );
      expect(zeroSubTotalInput.lines.single.price, 0);
      expect(zeroSubTotalInput.lines.single.quantity, 1);
      expect(zeroSubTotalInput.lines.single.priceUnitFactor, 1);
      final zeroSubTotalResult = InvoiceTotalsPolicy.calculate(
        zeroSubTotalInput,
      );
      expect(zeroSubTotalResult.subTotal, 0);
      expect(zeroSubTotalResult.total, 0);
    });
  });
}
