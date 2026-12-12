import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/anon_invoices/mobile/invoice_anon_menu_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/anon_invoices/view_controller.dart';
import 'package:kardex_app_front/src/modules/commercial/client_invoices/view_controller.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/view_controller.dart';
import 'package:kardex_app_front/widgets/dialogs/models/commercial_product_result.dart';
import 'package:kardex_business/kardex_business.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBranchesRepository implements BranchesRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeServinRepository implements ServinRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ProductInDbInBranch _product({
  required String id,
  int salePrice = 100,
  int priceUnitFactor = 1,
}) {
  final now = DateTime(2026, 12, 11);
  return ProductInDbInBranch(
    id: id,
    name: 'Producto $id',
    unitName: 'UND',
    categoryName: 'General',
    tags: const [],
    hasIva: false,
    extraUnits: const [],
    defaultUnitIndex: 0,
    wholesaleUnitIndex: 0,
    priceUnitFactor: priceUnitFactor,
    createdAt: now,
    account: ProductAccountInDb(
      branchId: 'b1',
      productId: id,
      currentStock: 100,
      averageCost: 50,
      lastCost: 50,
      maximumCost: 50,
      createdAt: now,
    ),
    saleProfile: ProductSaleProfileInDb(
      branchId: 'b1',
      productId: id,
      salePrice: salePrice,
      salePrice2: salePrice,
      salePrice3: salePrice,
      salePrice4: salePrice,
    ),
  );
}

CommercialProductResult _item(
  ProductInDbInBranch product, {
  double quantity = 1,
}) {
  final item = CommercialProductResult(product: product);
  item.quantity = quantity;
  return item;
}

AuthCubit _registerAuthenticatedCubit() {
  final cubit = AuthCubit(
    authRepository: _FakeAuthRepository(),
    branchesRepository: _FakeBranchesRepository(),
    servinRepository: _FakeServinRepository(),
  );
  final now = DateTime(2026, 12, 11);
  final branch = BranchInDb(
    id: 'b1',
    name: 'Sucursal',
    idCard: '',
    address: '',
    email: '',
    phone: '',
    createdAt: now,
  );
  final user = UserInDbWithRole(
    id: 'u1',
    username: 'usuario',
    password: '',
    role: 'admin',
    branches: const ['b1'],
    createdAt: now,
    userRole: UserRole(name: 'Admin', access: const ['all']),
  );
  cubit.emit(
    Authenticated(
      LoginResponse(user: user, accessToken: 'token'),
      branch,
      [branch],
      Servin(name: 'Servin', nickname: 'servin', url: '', isActive: true),
    ),
  );
  getIt.registerSingleton<AuthCubit>(cubit);
  addTearDown(() async {
    await cubit.close();
    await getIt.reset();
  });
  return cubit;
}

void main() {
  tearDown(() {
    InvoiceRounding.configureEnabledResolver(null);
  });

  group('AnonInvoiceViewController con InvoiceTotalsPolicy', () {
    test('recalcula al agregar y reparte 100 en 3 líneas con factor 3', () {
      final controller = AnonInvoiceViewController();
      addTearDown(controller.dispose);

      controller.addItem(_item(_product(id: 'p1', priceUnitFactor: 3)));
      controller.addItem(_item(_product(id: 'p2', priceUnitFactor: 3)));
      controller.addItem(_item(_product(id: 'p3', priceUnitFactor: 3)));

      expect(controller.itemsSubTotal, 100);
      expect(controller.itemDiscounts, 0);
      expect(controller.itemsNetTotal, 100);
      expect(controller.totalAmount, 100);
      expect(
        controller.items.map((item) => item.subTotal),
        [34, 33, 33],
      );
      expect(controller.createSaleItemFromCommercial().map((item) => item.total), [
        34,
        33,
        33,
      ]);
    });

    test('recalcula al modificar cantidad y al quitar una línea', () {
      final controller = AnonInvoiceViewController();
      addTearDown(controller.dispose);

      controller.addItem(_item(_product(id: 'p1', priceUnitFactor: 3)));
      controller.addItem(_item(_product(id: 'p2', priceUnitFactor: 3)));
      controller.addItem(_item(_product(id: 'p3', priceUnitFactor: 3)));

      controller.items.first.quantity = 2;
      controller.refresh();

      expect(controller.itemsSubTotal, 133);
      expect(controller.totalAmount, 133);
      expect(
        controller.items.map((item) => item.subTotal),
        [67, 33, 33],
      );

      controller.removeItem(controller.items[1]);

      expect(controller.itemsSubTotal, 100);
      expect(controller.totalAmount, 100);
      expect(
        controller.items.map((item) => item.subTotal),
        [67, 33],
      );
    });

    test('descuento de línea 50% usa el reparto de la policy', () {
      final controller = AnonInvoiceViewController();
      addTearDown(controller.dispose);

      for (var index = 0; index < 3; index++) {
        final item = _item(_product(id: 'p$index', salePrice: 1));
        item.applyManualDiscount(DiscountType.percentage, 50);
        controller.addItem(item);
      }

      expect(
        controller.items.map((item) => item.subTotal),
        [1, 1, 1],
      );
      expect(
        controller.items.map((item) => item.totalDiscount),
        [1, 1, 0],
      );
      expect(
        controller.items.map((item) => item.total),
        [0, 0, 1],
      );
      expect(controller.itemDiscounts, 2);
      expect(controller.itemsNetTotal, 1);
      expect(controller.totalAmount, 1);
    });

    test('descuento global usa la policy y no la aritmética duplicada', () {
      final controller = AnonInvoiceViewController();
      addTearDown(controller.dispose);

      for (var index = 0; index < 3; index++) {
        controller.addItem(_item(_product(id: 'p$index', salePrice: 1)));
      }

      controller.setInvoiceDiscount(DiscountType.amount, 1);

      expect(controller.itemDiscounts, 0);
      expect(controller.invoiceDiscountAmount, 1);
      expect(controller.totalAmount, 2);
    });
  });

  group('ClientInvoiceViewController con InvoiceTotalsPolicy', () {
    test('recalcula totales de línea y cabecera al agregar y quitar', () {
      final controller = ClientInvoiceViewController();
      addTearDown(controller.dispose);

      for (var index = 0; index < 3; index++) {
        final item = _item(_product(id: 'p$index', salePrice: 1));
        item.applyManualDiscount(DiscountType.percentage, 50);
        controller.addItem(item);
      }

      expect(
        controller.items.map((item) => item.totalDiscount),
        [1, 1, 0],
      );
      expect(controller.itemDiscounts, 2);
      expect(controller.totalAmount, 1);

      controller.removeItem(controller.items.last);

      expect(controller.itemDiscounts, 1);
      expect(controller.itemsNetTotal, 1);
      expect(controller.totalAmount, 1);
    });

    test('modo legado roundUp se refleja en el subtotal del ítem', () {
      InvoiceRounding.configureEnabledResolver(() => true);
      final controller = ClientInvoiceViewController(applyInvoiceRounding: true);
      addTearDown(controller.dispose);

      controller.addItem(_item(_product(id: 'p1', salePrice: 100, priceUnitFactor: 3)));

      expect(controller.invoiceRoundingEnabled, isTrue);
      expect(controller.items.single.subTotal, 100);
      expect(controller.itemsSubTotal, 100);
      expect(controller.totalAmount, 100);

      controller.setInvoiceDiscount(DiscountType.percentage, 15);

      // Legado: 15% de 100 = 15 -> roundDownToWholeUnit = 0.
      expect(controller.invoiceDiscountAmount, 0);
      expect(controller.totalAmount, 100);
    });
  });

  group('CommercialProductResult overlays de policy', () {
    test('expone overlays y los limpia al mutar precio, descuento o unidad', () {
      final item = _item(_product(id: 'p1', salePrice: 1000));

      item.applyInvoiceTotals(
        subTotal: 900,
        totalDiscount: 100,
        total: 800,
        iva: 120,
      );

      expect(item.subTotal, 900);
      expect(item.totalDiscount, 100);
      expect(item.total, 800);
      expect(item.policyIva, 120);

      item.applyManualDiscount(DiscountType.percentage, 10);

      expect(item.subTotal, 1000);
      expect(item.totalDiscount, 100);
      expect(item.total, 900);

      item.applyInvoiceTotals(
        subTotal: 900,
        totalDiscount: 100,
        total: 800,
      );
      item.newPrice = 2000;

      expect(item.subTotal, 2000);
      expect(item.policyIva, isNull);

      item.applyInvoiceTotals(
        subTotal: 2000,
        totalDiscount: 0,
        total: 2000,
      );
      item.conversionFactor = 2;

      expect(item.subTotal, 4000);
      expect(item.total, 4000);
    });

    test('copyWith no arrastra overlays y expone el descuento solicitado', () {
      final item = _item(_product(id: 'p1', salePrice: 1000));
      item.applyManualDiscount(DiscountType.amount, 125);
      item.applyInvoiceTotals(
        subTotal: 1000,
        totalDiscount: 125,
        total: 875,
      );

      expect(item.requestedDiscountType, DiscountType.amount);
      expect(item.requestedDiscountValue, 125);

      final copy = item.copyWith();

      expect(copy.subTotal, 1000);
      expect(copy.totalDiscount, 125);
      expect(copy.total, 875);
      expect(copy.policyIva, isNull);
    });
  });

  group('Menú móvil de facturas anónimas', () {
    test('saleItemsWithTotals aplica las líneas ajustadas por la policy', () {
      final saleItems = [
        for (var index = 0; index < 3; index++)
          SaleItem(
            product: ProductItem(
              id: 'p$index',
              name: 'Producto $index',
              unitName: 'UND',
            ),
            selectedPrice: 1,
            quantity: 1,
            cost: 50,
            price: 100,
            priceUnitFactor: 3,
            subTotal: 999,
            total: 999,
          ),
      ];
      final controller = ViewController(saleItems: saleItems);
      addTearDown(controller.dispose);

      expect(controller.totalAmount, 100);
      expect(controller.itemDiscounts, 0);
      expect(controller.invoiceDiscountAmount, 0);

      final payload = controller.saleItemsWithTotals;

      expect(payload.map((item) => item.subTotal), [34, 33, 33]);
      expect(payload.map((item) => item.total), [34, 33, 33]);
      expect(
        payload.fold<int>(0, (sum, item) => sum + item.subTotal),
        100,
      );
      expect(
        payload.fold<int>(0, (sum, item) => sum + item.total),
        100,
      );
      expect(payload.every((item) => item.subTotal != 999), isTrue);
      expect(payload.every((item) => item.total != 999), isTrue);
      expect(payload.every((item) => item.price == 100), isTrue);
      expect(payload.every((item) => item.quantity == 1), isTrue);
      expect(payload.every((item) => item.priceUnitFactor == 3), isTrue);

      // La lista original no se muta.
      expect(saleItems.every((item) => item.subTotal == 999), isTrue);
    });
  });

  group('SaleTerminalViewController.generateCreateInvoice', () {
    test('usa los totales del mixin y no recalcula con la aritmética vieja', () {
      _registerAuthenticatedCubit();
      final controller = SaleTerminalViewController();
      addTearDown(controller.dispose);

      for (var index = 0; index < 3; index++) {
        controller.addItem(
          _item(_product(id: 'p$index', priceUnitFactor: 3)),
        );
      }

      final fullInvoice = controller.generateCreateInvoice();
      expect(fullInvoice, isNotNull);
      expect(fullInvoice!.total, controller.totalAmount);
      expect(fullInvoice.itemDiscounts, controller.itemDiscounts);
      expect(fullInvoice.invoiceDiscount, controller.invoiceDiscountAmount);
      expect(
        fullInvoice.saleItems.fold<int>(0, (sum, item) => sum + item.total),
        controller.itemsNetTotal,
      );
      expect(
        fullInvoice.saleItems.fold<int>(0, (sum, item) => sum + item.subTotal),
        controller.itemsSubTotal,
      );

      controller.setInvoiceDiscount(DiscountType.amount, 1);

      final discountedInvoice = controller.generateCreateInvoice();
      expect(discountedInvoice, isNotNull);
      expect(discountedInvoice!.invoiceDiscount, 1);
      expect(discountedInvoice.itemDiscounts, 0);
      expect(discountedInvoice.total, 99);
      expect(discountedInvoice.total, controller.totalAmount);
    });
  });
}
