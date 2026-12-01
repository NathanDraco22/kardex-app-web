import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/cubit/read_users_arqueo_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/widgets/user_cash_arqueo_card.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

UserInDb _user() {
  return UserInDb(
    id: 'user-1',
    username: 'Ana Cajera',
    password: 'secret',
    role: 'Vendedor',
    branches: const ['branch-1'],
    createdAt: DateTime(2026, 1, 1),
  );
}

const _summary = UserCashArqueoSummary(
  cashInvoicesTotal: 10_000,
  cashInvoicesCount: 2,
  cardInvoicesTotal: 4_500,
  cardInvoicesCount: 3,
  transferInvoicesTotal: 2_500,
  transferInvoicesCount: 2,
  creditInvoicesTotal: 6_200,
  creditInvoicesCount: 1,
  cashReceiptsTotal: 3_000,
  cashReceiptsCount: 1,
  cashInMovementsTotal: 2_000,
  cashInMovementsCount: 2,
  cashOutMovementsTotal: 400,
  cashOutMovementsCount: 1,
  devolutionTotal: 800,
  devolutionCount: 1,
  creditNoteTotal: 300,
  creditNoteCount: 1,
);

Widget _wrap(Widget child) {
  return MaterialApp(
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  testWidgets('tocar Dinero en Efectivo muestra el desglose completo', (
    tester,
  ) async {
    final entry = UsersArqueoEntry.success(
      user: _user(),
      result: TotalsResult(
        branchId: 'branch-1',
        receipts: const [],
        detailReceipts: const [],
        invoices: const [],
        detailInvoices: const [],
      ),
      summary: _summary,
    );

    await tester.pumpWidget(_wrap(UserCashArqueoCard(entry: entry)));

    expect(find.text('Dinero en Efectivo'), findsOneWidget);
    expect(find.text('Entradas de Caja'), findsOneWidget);
    expect(find.text('Salidas de Caja'), findsOneWidget);
    expect(find.byIcon(Icons.print_rounded), findsNothing);
    expect(find.text('Facturas de contado'), findsNothing);
    expect(find.text('Abonos de contado'), findsNothing);

    await tester.tap(find.text('Dinero en Efectivo'));
    await tester.pumpAndSettle();

    expect(find.text('Facturas de contado'), findsOneWidget);
    expect(find.text('Abonos de contado'), findsOneWidget);
    expect(find.text('Entradas de caja'), findsOneWidget);
    expect(find.text('Salidas de caja'), findsOneWidget);
    expect(find.text('Devoluciones confirmadas'), findsOneWidget);
    expect(find.text('Facturas con tarjeta'), findsOneWidget);
    expect(find.text('Facturas por transferencia'), findsOneWidget);
    expect(find.text('Total (efectivo + tarjetas + transferencias)'), findsOneWidget);
    expect(find.text('Facturas a crédito'), findsOneWidget);
    expect(find.text('Notas de crédito'), findsOneWidget);
    expect(
      find.text(NumberFormatter.convertToMoneyLike(_summary.creditNoteTotal)),
      findsOneWidget,
    );
    expect(
      find.text(
        '-${NumberFormatter.convertToMoneyLike(_summary.creditNoteTotal)}',
      ),
      findsNothing,
    );
    expect(_summary.netCash, 13_800);
  });

  testWidgets('el menú de impresión invoca ticket y PDF', (tester) async {
    var ticketCalls = 0;
    var pdfCalls = 0;
    final entry = UsersArqueoEntry.success(
      user: _user(),
      result: TotalsResult(
        branchId: 'branch-1',
        receipts: const [],
        detailReceipts: const [],
        invoices: const [],
        detailInvoices: const [],
      ),
      summary: _summary,
    );

    await tester.pumpWidget(
      _wrap(
        UserCashArqueoCard(
          entry: entry,
          onPrintTicket: () async {
            ticketCalls++;
          },
          onPrintPdf: () async {
            pdfCalls++;
          },
        ),
      ),
    );

    expect(find.byIcon(Icons.print_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.print_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Ticket térmico'), findsOneWidget);
    expect(find.text('PDF A4'), findsOneWidget);

    await tester.tap(find.text('Ticket térmico'));
    await tester.pumpAndSettle();

    expect(ticketCalls, 1);
    expect(pdfCalls, 0);

    await tester.tap(find.byIcon(Icons.print_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PDF A4'));
    await tester.pumpAndSettle();

    expect(pdfCalls, 1);
  });

  testWidgets('la tarjeta de error permite reintentar', (tester) async {
    var retried = false;
    final entry = UsersArqueoEntry.failure(
      user: _user(),
      error: 'fallo de red',
    );

    await tester.pumpWidget(
      _wrap(
        UserCashArqueoCard(
          entry: entry,
          onRetry: () {
            retried = true;
          },
        ),
      ),
    );

    expect(find.textContaining('fallo de red'), findsOneWidget);

    await tester.tap(find.text('Reintentar'));
    await tester.pump();

    expect(retried, isTrue);
  });

  testWidgets('no desborda a 360 px de ancho', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final entry = UsersArqueoEntry.success(
      user: _user(),
      result: TotalsResult(
        branchId: 'branch-1',
        receipts: const [],
        detailReceipts: const [],
        invoices: const [],
        detailInvoices: const [],
      ),
      summary: _summary,
    );

    await tester.pumpWidget(
      _wrap(
        UserCashArqueoCard(
          entry: entry,
          onPrintTicket: () async {},
          onPrintPdf: () async {},
        ),
      ),
    );
    await tester.tap(find.text('Dinero en Efectivo'));
    await tester.pumpAndSettle();

    expect(find.text('Facturas de contado'), findsOneWidget);
    expect(find.byIcon(Icons.print_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
