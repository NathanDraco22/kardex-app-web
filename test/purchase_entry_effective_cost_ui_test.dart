import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/purchase_entry_mediator.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/view_controller.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/mobile/purchase_entry_detail_mobile_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/mobile/purchase_entry_form_mobile_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/models/purchase_product_result.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/widgets/purchase_product_form.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

ProductInDbInBranch _pharmacyProduct() {
  return ProductInDbInBranch(
    id: 'p1',
    name: 'Acetaminofen',
    code: 'ACE-01',
    unitName: 'Tableta',
    tags: const [],
    hasIva: false,
    createdAt: DateTime.fromMillisecondsSinceEpoch(0),
    extraUnits: const [ExtraUnit(name: 'Caja x30', conversionFactor: 30)],
    defaultUnitIndex: 1,
    priceUnitFactor: 30,
    account: ProductAccountInDb(
      productId: 'p1',
      branchId: 'b1',
      currentStock: 360,
      averageCost: 300,
      lastCost: 300,
      maximumCost: 1000,
      createdAt: DateTime.fromMillisecondsSinceEpoch(0),
    ),
    saleProfile: ProductSaleProfileInDb(
      branchId: 'b1',
      productId: 'p1',
      salePrice: 15000,
      salePrice2: 16000,
      salePrice3: 17000,
      salePrice4: 18000,
    ),
  );
}

ProductInDbInBranch _intermediateUnitProduct() {
  return ProductInDbInBranch(
    id: 'p1',
    name: 'Acetaminofen',
    code: 'ACE-01',
    unitName: 'Tableta',
    tags: const [],
    hasIva: false,
    createdAt: DateTime.fromMillisecondsSinceEpoch(0),
    extraUnits: const [
      ExtraUnit(name: 'Caja x30', conversionFactor: 30),
      ExtraUnit(name: 'Media caja', conversionFactor: 15),
    ],
    defaultUnitIndex: 2,
    priceUnitFactor: 30,
    account: ProductAccountInDb(
      productId: 'p1',
      branchId: 'b1',
      currentStock: 360,
      averageCost: 300,
      lastCost: 300,
      maximumCost: 1000,
      createdAt: DateTime.fromMillisecondsSinceEpoch(0),
    ),
    saleProfile: ProductSaleProfileInDb(
      branchId: 'b1',
      productId: 'p1',
      salePrice: 15000,
      salePrice2: 16000,
      salePrice3: 17000,
      salePrice4: 18000,
    ),
  );
}

PurchaseEntryInDb _mobileEntry() {
  return PurchaseEntryInDb.fromJson({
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
    'status': 'approved',
    'items': [
      {
        'productId': 'p1',
        'productName': 'Acetaminofen',
        'code': 'ACE-01',
        'brandName': 'Marca',
        'unitName': 'Caja x30',
        'baseUnitName': 'Tableta',
        'priceUnitName': 'Caja x30',
        'conversionFactor': 30,
        'priceUnitFactor': 30,
        'quantity': 300,
        'bonusQuantity': 60,
        'totalQuantity': 360,
        'cost': 9000,
        'grossSubtotal': 90000,
        'netLineTotal': 90000,
        'finalLineTotal': 76950,
        'effectiveBaseUnitCost': 214,
        'effectivePriceUnitCost': 6413,
        'selectedPriceLevel': 2,
        'previousSalePrice': 10000,
      },
    ],
    'createdBy': {'id': 'u1', 'name': 'Usuario'},
    'createdAt': 1700000000000,
  });
}

Future<void> _pumpProductForm(
  WidgetTester tester,
  PurchaseProductResult result,
) async {
  tester.view.physicalSize = const Size(1000, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SizedBox(
          height: 1000,
          child: PurchaseProductForm(
            result: result,
            onAccept: (_) {},
            onCancel: () {},
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('resumen de producto muestra el caso farmacia por tableta y caja',
      (tester) async {
    final result = PurchaseProductResult(
      product: _pharmacyProduct(),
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

    await _pumpProductForm(tester, result);

    expect(result.displayEffectiveCost, 6413);
    expect(find.text('Costo final / Tableta'), findsOneWidget);
    expect(
      find.text(NumberFormatter.convertToMoneyLike(214)),
      findsOneWidget,
    );
    expect(find.text('Costo final / Caja x30'), findsOneWidget);
    expect(
      find.text(NumberFormatter.convertToMoneyLike(6413)),
      findsOneWidget,
    );
  });

  testWidgets('resumen de producto muestra la unidad seleccionada intermedia',
      (tester) async {
    final result = PurchaseProductResult(
      product: _intermediateUnitProduct(),
      settings: const PurchaseEntrySettings(enabled: true),
      quantity: 10,
      displayUnitCost: 4500,
    );

    await _pumpProductForm(tester, result);

    expect(result.conversionFactor, 15);
    expect(result.displayEffectiveCost, 4500);
    expect(find.text('Costo final / Tableta'), findsOneWidget);
    expect(
      find.text(NumberFormatter.convertToMoneyLike(300)),
      findsOneWidget,
    );
    expect(find.text('Costo final / Caja x30'), findsOneWidget);
    expect(
      find.text(NumberFormatter.convertToMoneyLike(9000)),
      findsOneWidget,
    );
    expect(find.text('Costo final / Media caja'), findsOneWidget);
    expect(
      find.text(NumberFormatter.convertToMoneyLike(4500)),
      findsOneWidget,
    );
  });

  testWidgets('detalle movil muestra el costo secundario por caja',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: PurchaseEntryDetailMobileScreen(entry: _mobileEntry())),
    );

    expect(find.text('Costo final / Tableta'), findsOneWidget);
    expect(
      find.text(NumberFormatter.convertToMoneyLike(214)),
      findsOneWidget,
    );
    expect(find.text('Costo final / Caja x30'), findsOneWidget);
    expect(
      find.text(NumberFormatter.convertToMoneyLike(6413)),
      findsOneWidget,
    );
  });

  testWidgets('formulario movil muestra costo secundario y de unidad seleccionada',
      (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = PurchaseEntryViewController(
      settings: const PurchaseEntrySettings(enabled: true),
    );
    addTearDown(controller.dispose);

    final result = PurchaseProductResult(
      product: _intermediateUnitProduct(),
      settings: controller.settings,
      quantity: 10,
      displayUnitCost: 4500,
    );
    controller.addOrReplaceRow(result);

    await tester.pumpWidget(
      PurchaseEntryMediator(
        viewController: controller,
        child: const MaterialApp(
          home: PurchaseEntryFormMobileScreen(
            editingEntry: null,
            isEditing: false,
          ),
        ),
      ),
    );

    expect(find.text('Costo final / Tableta'), findsOneWidget);
    expect(find.text('Costo final / Caja x30'), findsOneWidget);
    expect(find.text('Costo final / Media caja'), findsOneWidget);

    await tester.pumpAndSettle();
  });
}
