import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/models/purchase_product_result.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/widgets/purchase_product_form.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

ProductInDbInBranch _product() {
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
    priceUnitFactor: 1,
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
      salePrice: 500,
      salePrice2: 600,
      salePrice3: 700,
      salePrice4: 800,
    ),
  );
}

void main() {
  testWidgets('PurchaseProductForm acepta una linea valida', (tester) async {
    final result = PurchaseProductResult(
      product: _product(),
      settings: const PurchaseEntrySettings(
        enabled: true,
        useBonus: true,
        useInvoiceDiscount: true,
        useAdditionalDiscount: true,
      ),
      quantity: 10,
      bonusQuantity: 2,
      displayUnitCost: 9000,
    );

    PurchaseProductResult? accepted;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 860,
            child: PurchaseProductForm(
              result: result,
              onAccept: (value) => accepted = value,
              onCancel: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Acetaminofen'), findsWidgets);
    expect(find.text('Cantidad (Caja x30)'), findsOneWidget);
    expect(find.text('Bonificación (Caja x30)'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Aceptar'));
    await tester.pump();

    expect(accepted, isNotNull);
    expect(accepted!.baseQuantity, 300);
    expect(accepted!.baseBonusQuantity, 60);
    expect(accepted!.effectiveBaseUnitCost, 250);
  });

  testWidgets('PurchaseProductForm aplica precio sugerido por margen', (
    tester,
  ) async {
    final result = PurchaseProductResult(
      product: _product(),
      settings: const PurchaseEntrySettings(
        enabled: true,
        useBonus: true,
        useSalePriceUpdate: true,
      ),
      quantity: 10,
      bonusQuantity: 2,
      displayUnitCost: 9000,
    );

    final policy = AppSettingsPolicy(
      const AppSettingModel(
        id: 'Default',
        createdAt: 0,
        useDefaultProfitMargin: true,
        defaultProfitMargin: 20,
      ),
    );

    PurchaseProductResult? accepted;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 860,
            child: PurchaseProductForm(
              result: result,
              appSettingsPolicy: policy,
              onAccept: (value) => accepted = value,
              onCancel: () {},
            ),
          ),
        ),
      ),
    );

    // Costo efectivo por tableta = 250 centavos -> +20% = 300 centavos/tableta -> Caja x30 = 9000 centavos (90.00).
    final applyFinder = find.text('Usar Precio Sugerido');
    expect(applyFinder, findsOneWidget);
    await tester.ensureVisible(applyFinder);
    await tester.pumpAndSettle();

    await tester.tap(applyFinder);
    await tester.pump();

    expect(find.text('Precio modificado'), findsOneWidget);

    final acceptFinder = find.widgetWithText(FilledButton, 'Aceptar');
    await tester.ensureVisible(acceptFinder);
    await tester.pumpAndSettle();
    await tester.tap(acceptFinder);
    await tester.pump();

    expect(accepted, isNotNull);
    expect(accepted!.salePriceEdited, isTrue);
    expect(accepted!.displaySalePrice, 9000);
    expect(accepted!.updatedSalePrice, 300);
  });
}
