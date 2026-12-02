import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/mobile/purchase_entry_detail_mobile_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/web/purchase_entry_detail_web_screen.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

PurchaseEntryInDb _entry({PurchaseEntryStatus status = PurchaseEntryStatus.approved}) {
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
    'expenseId': 'exp1',
    'status': status.name,
    'observations': 'Compra de prueba',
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
    'approvedBy': {'id': 'u2', 'name': 'Supervisor'},
    'approvedAt': 1700000001000,
    'createdAt': 1700000000000,
  });
}

void main() {
  testWidgets('detalle web muestra cabecera, estado e items', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: PurchaseEntryDetailWebScreen(entry: _entry())),
    );

    expect(find.text('Compra C-0001'), findsWidgets);
    expect(find.text('Aprobado por: Supervisor'), findsOneWidget);
    expect(find.text('Proveedor Uno'), findsOneWidget);
    expect(find.text('Acetaminofen'), findsOneWidget);
    expect(find.text('Total: '), findsOneWidget);
  });

  testWidgets('detalle movil muestra tarjetas y estado pendiente', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PurchaseEntryDetailMobileScreen(
          entry: _entry(status: PurchaseEntryStatus.pending),
        ),
      ),
    );

    expect(find.text('Compra C-0001'), findsWidgets);
    expect(find.text('Pendiente'), findsOneWidget);
    expect(find.text('Acetaminofen'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Aprobar'), 300);
    expect(find.text('Aprobar'), findsOneWidget);
  });
}
