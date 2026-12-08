import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/admin_panel/admin_modules/admin_reports/range_sales_flow_report/admin_range_sales_flow_report_screen.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakeReportsRepository extends Fake implements ReportsRepository {
  TotalsQueryParams? lastParams;

  @override
  Future<TotalsResult> getTotalResultsByDateRange(
    TotalsQueryParams params,
  ) async {
    lastParams = params;
    return TotalsResult(
      branchId: null,
      receipts: [],
      detailReceipts: [],
      invoices: [],
      detailInvoices: [],
      expenses: const ExpenseTotals(
        total: 5000,
        paid: 5000,
        pending: 0,
        count: 1,
      ),
      branchBreakdown: const [
        BranchTotalsSummary(
          branchId: 'b1',
          branchName: 'Sucursal Norte',
          cashSalesTotal: 15000,
          creditSalesTotal: 5000,
          salesTotal: 20000,
          invoiceCount: 3,
          receiptTotal: 2000,
          receiptCount: 1,
          expensesTotal: 3000,
          netCashFlow: 17000,
        ),
        BranchTotalsSummary(
          branchId: 'b2',
          branchName: 'Sucursal Sur',
          cashSalesTotal: 8000,
          creditSalesTotal: 0,
          salesTotal: 8000,
          invoiceCount: 1,
          receiptTotal: 0,
          receiptCount: 0,
          expensesTotal: 2000,
          netCashFlow: 8000,
        ),
      ],
    );
  }
}

class _FakeBranchesRepository extends Fake implements BranchesRepository {
  @override
  List<BranchInDb> get branches => [];

  @override
  Future<List<BranchInDb>> getAllBranches() async => [];
}

void main() {
  testWidgets(
    'AdminRangeSalesFlowReportScreen carga con includeBranchBreakdown y muestra desglose multisucursal',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final reportsRepo = _FakeReportsRepository();
      final branchesRepo = _FakeBranchesRepository();

      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<ReportsRepository>.value(value: reportsRepo),
            RepositoryProvider<BranchesRepository>.value(value: branchesRepo),
          ],
          child: const MaterialApp(
            home: AdminRangeSalesFlowReportScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(reportsRepo.lastParams, isNotNull);
      expect(reportsRepo.lastParams!.includeBranchBreakdown, isTrue);
      expect(find.text('Reporte de Ventas y Flujos'), findsOneWidget);
      expect(find.text('Desglose por Sucursal (2)'), findsOneWidget);
      expect(find.text('Sucursal Norte'), findsOneWidget);
      expect(find.text('Sucursal Sur'), findsOneWidget);
    },
  );
}
