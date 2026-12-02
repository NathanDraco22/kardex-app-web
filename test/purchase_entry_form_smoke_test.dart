import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/purchase_entry_mediator.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/view_controller.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/mobile/purchase_entry_form_mobile_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/web/purchase_entry_form_web_screen.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('formulario web construye sin overflow', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = PurchaseEntryViewController(
      settings: const PurchaseEntrySettings(
        enabled: true,
        useBonus: true,
        useInvoiceDiscount: true,
        useAdditionalDiscount: true,
      ),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      PurchaseEntryMediator(
        viewController: controller,
        child: const MaterialApp(
          home: PurchaseEntryFormWebScreen(
            editingEntry: null,
            isEditing: false,
          ),
        ),
      ),
    );

    expect(find.text('Nueva Compra'), findsOneWidget);
    expect(find.text('Proveedor'), findsOneWidget);
    expect(find.text('N° Factura proveedor'), findsOneWidget);
    expect(find.text('Agregar Producto'), findsOneWidget);
    expect(find.text('Guardar Pendiente'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('formulario movil construye sin overflow', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = PurchaseEntryViewController(
      settings: const PurchaseEntrySettings(
        enabled: true,
        useBonus: true,
        useInvoiceDiscount: true,
        useAdditionalDiscount: true,
      ),
    );
    addTearDown(controller.dispose);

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

    expect(find.text('Nueva Compra'), findsOneWidget);
    expect(find.text('Proveedor'), findsOneWidget);
    expect(find.text('Agregar Producto'), findsOneWidget);
    expect(find.text('Guardar'), findsOneWidget);
    await tester.pumpAndSettle();
  });
}
