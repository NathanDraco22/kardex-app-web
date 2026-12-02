import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/cubit/read_purchase_entries_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/mobile/purchase_entry_list_mobile_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/web/purchase_entry_list_web_screen.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakePurchaseEntriesDataSource implements PurchaseEntriesDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

PurchaseEntriesRepository _repository() {
  return PurchaseEntriesRepository(_FakePurchaseEntriesDataSource());
}

PurchaseEntryInDb _summary({
  String id = 'pe1',
  PurchaseEntryStatus status = PurchaseEntryStatus.pending,
}) {
  return PurchaseEntryInDb.fromJson({
    'id': id,
    'docNumber': 'C-0001',
    'supplierDocNumber': 'F-001',
    'supplierId': 's1',
    'supplierName': 'Proveedor Uno',
    'docDate': 1700000000000,
    'branchId': 'b1',
    'paymentType': 'credit',
    'status': status.name,
    'useKardex': true,
    'itemsSubtotal': 90000,
    'total': 76950,
    'items': [
      {'productId': 'p1', 'productName': 'Producto 1'},
      {'productId': 'p2', 'productName': 'Producto 2'},
      {'productId': 'p3', 'productName': 'Producto 3'},
    ],
    'createdBy': {'id': 'u1', 'name': 'Admin'},
    'createdAt': 1700000000000,
  });
}

void main() {
  testWidgets('listado web construye con datos', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final cubit = ReadPurchaseEntriesCubit(
      repository: _repository(),
      branchId: 'b1',
    );
    addTearDown(cubit.close);
    cubit.emit(
      ReadPurchaseEntriesSuccess(
        items: [_summary(), _summary(id: 'pe2', status: PurchaseEntryStatus.approved)],
      ),
    );

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: const MaterialApp(home: PurchaseEntryListWebScreen()),
      ),
    );

    expect(find.text('Entradas por Compra'), findsOneWidget);
    expect(find.text('C-0001'), findsNWidgets(2));
    expect(find.text('Proveedor Uno'), findsNWidgets(2));
    expect(find.text('Nueva Compra'), findsOneWidget);
  });

  testWidgets('listado movil construye con datos', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final cubit = ReadPurchaseEntriesCubit(
      repository: _repository(),
      branchId: 'b1',
    );
    addTearDown(cubit.close);
    cubit.emit(
      ReadPurchaseEntriesSuccess(items: [_summary()]),
    );

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: const MaterialApp(home: PurchaseEntryListMobileScreen()),
      ),
    );

    expect(find.text('Entradas por Compra'), findsOneWidget);
    expect(find.text('C-0001'), findsOneWidget);
    expect(find.text('Nueva Compra'), findsOneWidget);
  });
}
