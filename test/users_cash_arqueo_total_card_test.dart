import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/widgets/users_cash_arqueo_total_card.dart';
import 'package:kardex_app_front/widgets/design_system/app_theme_tokens.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

const _summary = UserCashArqueoSummary(
  cashInvoicesTotal: 10_000,
  cashInvoicesCount: 2,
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

Future<void> _noop() async {}

void main() {
  testWidgets('muestra totales, errores y expande el desglose', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const UsersCashArqueoTotalCard(
          summary: _summary,
          successCount: 3,
          errorCount: 2,
        ),
      ),
    );

    expect(find.text('Total de 3 usuarios'), findsOneWidget);
    expect(find.text('2 con error'), findsOneWidget);
    expect(find.text('Dinero en Efectivo'), findsOneWidget);
    expect(find.text('Entradas de Caja'), findsOneWidget);
    expect(find.text('Salidas de Caja'), findsOneWidget);
    expect(find.byIcon(Icons.print_rounded), findsNothing);
    expect(find.text('Facturas de contado'), findsNothing);

    await tester.tap(find.text('Dinero en Efectivo'));
    await tester.pumpAndSettle();

    expect(find.text('Facturas de contado'), findsOneWidget);
    expect(find.text('Abonos de contado'), findsOneWidget);
    expect(find.text('Entradas de caja'), findsOneWidget);
    expect(find.text('Salidas de caja'), findsOneWidget);
    expect(find.text('Devoluciones confirmadas'), findsOneWidget);
    expect(find.text('Notas de crédito (informativo)'), findsOneWidget);
    expect(find.text('-${NumberFormatter.convertToMoneyLike(300)}'), findsNothing);
  });

  testWidgets('no desborda a 360 px de ancho', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _wrap(
        const UsersCashArqueoTotalCard(
          summary: _summary,
          successCount: 1,
          errorCount: 1,
          loadingCount: 1,
          onPrintTicket: _noop,
          onPrintPdf: _noop,
        ),
      ),
    );

    await tester.tap(find.text('Dinero en Efectivo'));
    await tester.pumpAndSettle();

    expect(find.text('Facturas de contado'), findsOneWidget);
    expect(find.text('1 con error'), findsOneWidget);
    expect(find.text('1 recalculando'), findsOneWidget);
    expect(find.byIcon(Icons.print_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('usa singular cuando hay un solo usuario exitoso', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const UsersCashArqueoTotalCard(
          summary: _summary,
          successCount: 1,
        ),
      ),
    );

    expect(find.text('Total de 1 usuario'), findsOneWidget);
    expect(find.text('Total de 1 usuarios'), findsNothing);
  });

  testWidgets('usa plural cuando hay dos usuarios exitosos', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const UsersCashArqueoTotalCard(
          summary: _summary,
          successCount: 2,
        ),
      ),
    );

    expect(find.text('Total de 2 usuarios'), findsOneWidget);
  });

  testWidgets('muestra error y recalculando junto al total', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const UsersCashArqueoTotalCard(
          summary: _summary,
          successCount: 1,
          errorCount: 1,
          loadingCount: 1,
        ),
      ),
    );

    expect(find.text('Total de 1 usuario'), findsOneWidget);
    expect(find.text('1 con error'), findsOneWidget);
    expect(find.text('1 recalculando'), findsOneWidget);
  });

  testWidgets('el encabezado usa color sólido sin degradado', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const UsersCashArqueoTotalCard(
          summary: _summary,
          successCount: 1,
        ),
      ),
    );

    final header = tester.widget<Container>(
      find.byKey(const Key('users_cash_arqueo_total_header')),
    );
    final decoration = header.decoration! as BoxDecoration;

    expect(decoration.gradient, isNull);
    expect(
      decoration.color,
      AppThemeTokens.info.withValues(alpha: 0.08),
    );
  });

  testWidgets('el menú de impresión del total invoca ticket y PDF', (
    tester,
  ) async {
    var ticketCalls = 0;
    var pdfCalls = 0;

    await tester.pumpWidget(
      _wrap(
        UsersCashArqueoTotalCard(
          summary: _summary,
          successCount: 2,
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
}
