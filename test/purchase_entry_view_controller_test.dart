import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/models/purchase_product_result.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/view_controller.dart';
import 'package:kardex_business/kardex_business.dart';

ProductInDbInBranch _product({String? id}) {
  return ProductInDbInBranch(
    id: id ?? 'p1',
    name: 'Acetaminofen',
    code: 'ACE-01',
    unitName: 'Tableta',
    tags: const [],
    hasIva: false,
    createdAt: DateTime.fromMillisecondsSinceEpoch(0),
    extraUnits: const [ExtraUnit(name: 'Caja x30', conversionFactor: 30)],
    defaultUnitIndex: 1,
    priceUnitFactor: 1,
    account: ProductAccountInDb(
      productId: id ?? 'p1',
      branchId: 'b1',
      currentStock: 360,
      averageCost: 300,
      lastCost: 300,
      maximumCost: 1000,
      createdAt: DateTime.fromMillisecondsSinceEpoch(0),
    ),
    saleProfile: ProductSaleProfileInDb(
      branchId: 'b1',
      productId: id ?? 'p1',
      salePrice: 500,
      salePrice2: 600,
      salePrice3: 700,
      salePrice4: 800,
    ),
  );
}

SupplierInDb _supplier() {
  return SupplierInDb.fromJson({
    'id': 's1',
    'name': 'Proveedor Uno',
    'creditDays': 30,
    'isActive': true,
    'createdAt': 0,
  });
}

PurchaseProductResult _row({
  PurchaseEntrySettings settings = const PurchaseEntrySettings(
    enabled: true,
    useBonus: true,
    useInvoiceDiscount: true,
    useAdditionalDiscount: true,
  ),
  int quantity = 10,
  int bonus = 2,
  int unitCost = 9000,
}) {
  return PurchaseProductResult(
    product: _product(),
    settings: settings,
    quantity: quantity.toDouble(),
    bonusQuantity: bonus.toDouble(),
    displayUnitCost: unitCost,
  );
}

void main() {
  group('header y lineas', () {
    test('agrega y reemplaza lineas por producto', () {
      final controller = PurchaseEntryViewController(
        settings: const PurchaseEntrySettings(enabled: true),
      );
      addTearDown(controller.dispose);

      final row = _row();
      controller.addOrReplaceRow(row);
      expect(controller.productCount, 1);
      expect(controller.containsProduct('p1'), isTrue);

      final replacement = _row(quantity: 5);
      controller.addOrReplaceRow(replacement);
      expect(controller.productCount, 1);
      expect(controller.rows.first.quantity, 5);
    });

    test('cambiar descuentos del header recalcula los costos de las lineas', () {
      final controller = PurchaseEntryViewController(
        settings: const PurchaseEntrySettings(
          enabled: true,
          useBonus: true,
          useInvoiceDiscount: true,
          useAdditionalDiscount: true,
          applyGlobalDiscountsToCost: true,
        ),
      );
      addTearDown(controller.dispose);
      controller.addOrReplaceRow(_row());

      expect(controller.rows.first.effectiveBaseUnitCost, 250);
      expect(controller.rows.first.effectivePriceUnitCost, 250);

      controller.invoiceDiscountPercent = 10;
      controller.additionalDiscountPercent = 5;

      expect(controller.rows.first.finalLineTotal, 76950);
      expect(controller.rows.first.effectiveBaseUnitCost, 214);

      controller.invoiceDiscountPercent = 0;
      controller.additionalDiscountPercent = 0;
      expect(controller.rows.first.effectiveBaseUnitCost, 250);
    });

    test('un descuento deshabilitado se fuerza a cero', () {
      final controller = PurchaseEntryViewController(
        settings: const PurchaseEntrySettings(enabled: true),
      );
      addTearDown(controller.dispose);

      controller.invoiceDiscountPercent = 10;
      controller.additionalDiscountPercent = 5;

      expect(controller.invoiceDiscountPercent, 0);
      expect(controller.additionalDiscountPercent, 0);
    });

    test('totales usan netLineTotal y descuentos financieros', () {
      final controller = PurchaseEntryViewController(
        settings: const PurchaseEntrySettings(
          enabled: true,
          useBonus: true,
          useInvoiceDiscount: true,
          useAdditionalDiscount: true,
          applyGlobalDiscountsToCost: false,
        ),
      );
      addTearDown(controller.dispose);
      controller.addOrReplaceRow(
        _row(
          settings: const PurchaseEntrySettings(
            enabled: true,
            useBonus: true,
            useInvoiceDiscount: true,
            useAdditionalDiscount: true,
            applyGlobalDiscountsToCost: false,
          ),
        ),
      );
      controller.invoiceDiscountPercent = 10;
      controller.additionalDiscountPercent = 5;

      expect(controller.itemsSubtotal, 90000);
      expect(controller.invoiceDiscountAmount, 9000);
      expect(controller.additionalDiscountAmount, 4050);
      expect(controller.total, 76950);
      // El costo no se reduce porque applyGlobalDiscountsToCost=false.
      expect(controller.rows.first.effectiveBaseUnitCost, 250);
    });
  });

  group('validaciones', () {
    test('exige proveedor, fecha e items', () {
      final controller = PurchaseEntryViewController(
        settings: const PurchaseEntrySettings(enabled: true),
      );
      addTearDown(controller.dispose);

      expect(controller.validationMessage, 'Selecciona el proveedor de la compra.');

      controller.selectedSupplier = _supplier();
      expect(controller.validationMessage, 'Agrega al menos un producto a la compra.');

      controller.addOrReplaceRow(_row());
      expect(controller.validationMessage, isNull);
      expect(controller.canSave, isTrue);
    });

    test('rechaza cantidad o costo cero', () {
      final controller = PurchaseEntryViewController(
        settings: const PurchaseEntrySettings(enabled: true),
      );
      addTearDown(controller.dispose);
      controller.selectedSupplier = _supplier();
      controller.addOrReplaceRow(_row(quantity: 0));

      expect(
        controller.validationMessage,
        'Cada línea debe tener cantidad y costo mayores a 0.',
      );
    });

    test('rechaza gasto con total cero', () {
      final controller = PurchaseEntryViewController(
        settings: const PurchaseEntrySettings(enabled: true),
      );
      addTearDown(controller.dispose);
      controller.selectedSupplier = _supplier();
      controller.addOrReplaceRow(_row(unitCost: 0));

      expect(
        controller.validationMessage,
        'Cada línea debe tener cantidad y costo mayores a 0.',
      );
    });
  });

  group('DTOs', () {
    test('genera CreatePurchaseEntry con cantidades base y costo por unidad de precio', () {
      final controller = PurchaseEntryViewController(
        settings: const PurchaseEntrySettings(enabled: true, useBonus: true),
      );
      addTearDown(controller.dispose);
      controller.selectedSupplier = _supplier();
      controller.docDate = DateTime.fromMillisecondsSinceEpoch(1700000000000);
      controller.supplierDocNumber = ' F-001 ';
      controller.addOrReplaceRow(_row());

      final dto = controller.generateCreate();
      expect(dto, isNotNull);
      final json = dto!.toJson();

      expect(json['supplierId'], 's1');
      expect(json['supplierDocNumber'], 'F-001');
      expect(json['docDate'], 1700000000000);
      expect(json['items'][0]['quantity'], 300);
      expect(json['items'][0]['bonusQuantity'], 60);
      expect(json['items'][0]['cost'], 300);
      expect(json['items'][0]['conversionFactor'], 30);
    });

    test('genera UpdatePurchaseEntry con la misma semantica', () {
      final controller = PurchaseEntryViewController(
        settings: const PurchaseEntrySettings(enabled: true, useBonus: true),
      );
      addTearDown(controller.dispose);
      controller.selectedSupplier = _supplier();
      controller.addOrReplaceRow(_row());

      final dto = controller.generateUpdate();
      expect(dto, isNotNull);
      expect(dto!.toJson()['items'][0]['quantity'], 300);
    });
  });

  group('prefill', () {
    PurchaseEntryInDb entry({
      PurchaseEntryStatus status = PurchaseEntryStatus.pending,
      double invoiceDiscountPercent = 10,
    }) {
      return PurchaseEntryInDb.fromJson({
        'id': 'pe1',
        'supplierId': 's1',
        'supplierName': 'Proveedor Uno',
        'docNumber': 'C-0001',
        'supplierDocNumber': 'F-001',
        'docDate': 1700000000000,
        'branchId': 'b1',
        'paymentType': 'credit',
        'invoiceDiscountPercent': invoiceDiscountPercent,
        'additionalDiscountPercent': 5.0,
        'status': status.name,
        'observations': 'Nota',
        'items': [
          {
            'productId': 'p1',
            'productName': 'Acetaminofen',
            'unitName': 'Caja x30',
            'conversionFactor': 30,
            'priceUnitFactor': 1,
            'quantity': 300,
            'bonusQuantity': 60,
            'cost': 300,
            'selectedPriceLevel': 2,
            'updatedSalePrice': 600,
          },
        ],
        'createdBy': {'id': 'u1', 'name': 'Usuario'},
        'createdAt': 1700000000000,
      });
    }

    test('carga el header y las lineas', () {
      final controller = PurchaseEntryViewController(
        settings: const PurchaseEntrySettings(
          enabled: true,
          useBonus: true,
          useInvoiceDiscount: true,
          useAdditionalDiscount: true,
        ),
      );
      addTearDown(controller.dispose);

      final loaded = controller.prefill(
        entry: entry(),
        products: [_product()],
        supplier: _supplier(),
      );

      expect(loaded, isTrue);
      expect(controller.docNumber, 'C-0001');
      expect(controller.docDate?.millisecondsSinceEpoch, 1700000000000);
      expect(controller.paymentType, PurchasePaymentType.credit);
      expect(controller.invoiceDiscountPercent, 10);
      expect(controller.additionalDiscountPercent, 5);
      expect(controller.rows, hasLength(1));
      expect(controller.rows.first.quantity, 10);
      expect(controller.rows.first.bonusQuantity, 2);
      expect(controller.rows.first.displayUnitCost, 9000);
    });

    test('devuelve false si falta un producto', () {
      final controller = PurchaseEntryViewController(
        settings: const PurchaseEntrySettings(enabled: true),
      );
      addTearDown(controller.dispose);

      final loaded = controller.prefill(
        entry: entry(),
        products: const [],
        supplier: _supplier(),
      );

      expect(loaded, isFalse);
      expect(controller.rows, isEmpty);
    });

    test('ignora descuentos guardados si la bandera esta apagada', () {
      final controller = PurchaseEntryViewController(
        settings: const PurchaseEntrySettings(enabled: true),
      );
      addTearDown(controller.dispose);

      controller.prefill(
        entry: entry(),
        products: [_product()],
        supplier: _supplier(),
      );

      expect(controller.invoiceDiscountPercent, 0);
      expect(controller.additionalDiscountPercent, 0);
    });
  });
}
