import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/purchase_entry_mediator.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/view_controller.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/mobile/purchase_entry_form_mobile_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/models/purchase_product_result.dart';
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

void main() {
  testWidgets('formulario movil muestra el precio de venta en la unidad seleccionada',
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
      product: _product(),
      settings: controller.settings,
      quantity: 10,
      displayUnitCost: 4500,
    );
    controller.addOrReplaceRow(result);

    // El perfil guarda 150.00 por caja; la unidad seleccionada es media caja.
    expect(result.storedSalePriceForSelectedLevel, 15000);
    expect(result.displaySalePrice, 7500);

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

    expect(find.text('Precio venta / Media caja'), findsOneWidget);
    expect(find.text(NumberFormatter.convertToMoneyLike(7500)), findsOneWidget);
    expect(find.text('Precio venta'), findsNothing);
    expect(
      find.text(NumberFormatter.convertToMoneyLike(15000)),
      findsNothing,
    );

    await tester.pumpAndSettle();
  });
}
