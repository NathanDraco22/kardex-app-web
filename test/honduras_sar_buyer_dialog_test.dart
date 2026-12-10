import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/widgets/dialogs/fiscal/honduras_sar_buyer_dialog.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> openDialog(
    WidgetTester tester, {
    required int totalCents,
    required ClientInfo initialClientInfo,
    required ValueChanged<HondurasBuyerCaptureResult?> onResult,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  final result = await showHondurasSarBuyerDialog(
                    context,
                    totalCents: totalCents,
                    initialClientInfo: initialClientInfo,
                  );
                  onResult(result);
                },
                child: const Text('Abrir diálogo'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir diálogo'));
    await tester.pumpAndSettle();
  }

  Finder textFieldByLabel(String label) => find.ancestor(
        of: find.text(label),
        matching: find.byType(TextField),
      );

  group('showHondurasSarBuyerDialog', () {
    testWidgets(
      'Consumidor Final > L 10,000.00 muestra aviso, valida nombre/documento y retorna resultado',
      (tester) async {
        HondurasBuyerCaptureResult? captured;

        await openDialog(
          tester,
          totalCents: 1500000,
          initialClientInfo: ClientInfo(
            name: 'CONSUMIDOR FINAL',
            group: 'General',
          ),
          onResult: (value) => captured = value,
        );

        expect(find.text('Datos Fiscales del Comprador (SAR)'), findsOneWidget);
        expect(
          find.textContaining('Acuerdo 609-2017: Para ventas mayores a L 10,000.00'),
          findsOneWidget,
        );

        // Sin nombre real: bloquea confirmación y no cierra el diálogo
        await tester.tap(find.text('Confirmar'));
        await tester.pump();

        expect(find.text('Datos Fiscales del Comprador (SAR)'), findsOneWidget);
        expect(
          find.textContaining('se requiere el nombre real del comprador'),
          findsOneWidget,
        );
        expect(captured, isNull);

        // Con nombre completo pero sin número de documento: bloquea confirmación
        await tester.enterText(
          textFieldByLabel('Nombre completo *'),
          'Juan Carlos Pérez',
        );
        await tester.tap(find.text('Confirmar'));
        await tester.pump();

        expect(find.text('Datos Fiscales del Comprador (SAR)'), findsOneWidget);
        expect(
          find.textContaining('se requiere el número de identificación'),
          findsOneWidget,
        );
        expect(captured, isNull);

        // Con nombre completo y documento: confirma y cierra el diálogo
        await tester.enterText(
          textFieldByLabel('Número de documento *'),
          '0801199012345',
        );
        await tester.tap(find.text('Confirmar'));
        await tester.pumpAndSettle();

        expect(find.text('Datos Fiscales del Comprador (SAR)'), findsNothing);
        expect(captured, isNotNull);

        final sarProps = HondurasSarProps.fromMap(captured!.fiscalData.props);
        expect(sarProps.buyerType, HondurasBuyerType.finalConsumer);
        expect(sarProps.buyerIdType, HondurasBuyerIdType.dni);
        expect(sarProps.buyerIdNumber, '0801199012345');
        expect(captured!.updatedClientInfo.name, 'Juan Carlos Pérez');
        expect(captured!.updatedClientInfo.cardId, '0801199012345');
      },
    );

    testWidgets(
      'Exonerado exige al menos un respaldo documental y retorna orden de compra exenta',
      (tester) async {
        HondurasBuyerCaptureResult? captured;

        await openDialog(
          tester,
          totalCents: 500000,
          initialClientInfo: ClientInfo(
            name: 'Fundación Demo',
            group: 'General',
          ),
          onResult: (value) => captured = value,
        );

        await tester.tap(find.text('Exonerado'));
        await tester.pumpAndSettle();

        // Sin RTN / Identificación: muestra error sin cerrar el diálogo
        await tester.tap(find.text('Confirmar'));
        await tester.pump();

        expect(find.text('Datos Fiscales del Comprador (SAR)'), findsOneWidget);
        expect(
          find.textContaining('se requiere el RTN o número de identificación'),
          findsOneWidget,
        );
        expect(captured, isNull);

        // Llenar RTN / Identificación pero sin respaldos: muestra error de respaldo
        await tester.enterText(
          textFieldByLabel('RTN / Identificación *'),
          '08019999000011',
        );
        await tester.tap(find.text('Confirmar'));
        await tester.pump();

        expect(find.text('Datos Fiscales del Comprador (SAR)'), findsOneWidget);
        expect(
          find.textContaining('orden de compra exenta, registro de exonerado o registro SAG'),
          findsOneWidget,
        );
        expect(captured, isNull);

        // Llenar N.º Orden de Compra Exenta y confirmar
        await tester.enterText(
          textFieldByLabel('N.º Orden de Compra Exenta'),
          'OC-EX-2026-001',
        );
        await tester.tap(find.text('Confirmar'));
        await tester.pumpAndSettle();

        expect(find.text('Datos Fiscales del Comprador (SAR)'), findsNothing);
        expect(captured, isNotNull);

        final sarProps = HondurasSarProps.fromMap(captured!.fiscalData.props);
        expect(sarProps.buyerType, HondurasBuyerType.exonerated);
        expect(sarProps.buyerIdNumber, '08019999000011');
        expect(sarProps.exemptPurchaseOrderNumber, 'OC-EX-2026-001');
      },
    );

    testWidgets(
      'Inicializa "Sin Cliente" como "CONSUMIDOR FINAL" para Consumidor Final',
      (tester) async {
        HondurasBuyerCaptureResult? captured;

        await openDialog(
          tester,
          totalCents: 25000,
          initialClientInfo: ClientInfo(
            name: 'Sin Cliente',
            group: '',
          ),
          onResult: (value) => captured = value,
        );

        expect(find.text('CONSUMIDOR FINAL'), findsOneWidget);

        await tester.tap(find.text('Confirmar'));
        await tester.pumpAndSettle();

        expect(captured, isNotNull);
        expect(captured!.updatedClientInfo.name, 'CONSUMIDOR FINAL');
      },
    );
  });
}
