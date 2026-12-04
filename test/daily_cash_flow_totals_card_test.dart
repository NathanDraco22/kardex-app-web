import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/finance/daily_operations_results/widgets/daily_cash_flow_arqueo_view.dart';
import 'package:kardex_app_front/src/modules/finance/daily_operations_results/widgets/daily_cash_flow_totals_card.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

TotalsResult _buildResult({
  int devolutionTotal = 0,
  int devolutionCount = 0,
}) {
  return TotalsResult(
    branchId: 'branch-1',
    receipts: const [],
    detailReceipts: const [],
    invoices: const [],
    detailInvoices: const [],
    shiftCashMovements: [
      ShiftCashMovementInDb(
        id: 'in-1',
        branchId: 'branch-1',
        docNumber: 'MC-1',
        type: CashMovementType.inMovement,
        amount: 50000, // 500.00
        reason: 'Fondo',
        createdBy: const UserInfo(id: 'user-1', name: 'Carlos'),
        isDeleted: false,
        createdAt: DateTime(2026, 12, 4, 8),
      ),
      ShiftCashMovementInDb(
        id: 'out-1',
        branchId: 'branch-1',
        docNumber: 'MC-2',
        type: CashMovementType.outMovement,
        amount: 10000, // 100.00
        reason: 'Gasto menor',
        createdBy: const UserInfo(id: 'user-1', name: 'Carlos'),
        isDeleted: false,
        createdAt: DateTime(2026, 12, 4, 10),
      ),
    ],
    devolutionTotal: devolutionTotal,
    devolutionCount: devolutionCount,
  );
}

void main() {
  group('DailyCashFlowTotalsCard', () {
    testWidgets('muestra título Flujo de Caja, fila Devoluciones y resta del total', (tester) async {
      final result = _buildResult(
        devolutionTotal: 15000, // 150.00
        devolutionCount: 2,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: DailyCashFlowTotalsCard(result: result),
            ),
          ),
        ),
      );

      expect(find.text('Flujo de Caja'), findsOneWidget);
      expect(find.text('Ingresos (Flujo de Caja)'), findsNothing);
      expect(find.text('Devoluciones'), findsOneWidget);
      expect(find.text('2 devoluciones'), findsOneWidget);
      expect(find.text('Total neto de caja'), findsOneWidget);
      // 500.00 - 100.00 - 150.00 = 250.00
      expect(find.textContaining('250.00'), findsOneWidget);
      expect(find.textContaining('-'), findsWidgets);
    });
  });

  group('DailyCashFlowArqueoView', () {
    testWidgets('descuenta devoluciones del Total Neto de Caja y las muestra en header', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final result = _buildResult(
        devolutionTotal: 15000, // 150.00
        devolutionCount: 2,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DailyCashFlowArqueoView(result: result),
          ),
        ),
      );

      expect(find.text('Devoluciones'), findsOneWidget);
      expect(find.text('Total Neto de Caja'), findsOneWidget);
      // 500.00 - 100.00 - 150.00 = 250.00
      expect(find.textContaining('250.00'), findsOneWidget);
    });
  });
}
