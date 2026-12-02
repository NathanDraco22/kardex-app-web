import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/widgets/dialogs/price_conditions_editor_dialog.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('oculta y conserva condiciones de niveles 5/6', (tester) async {
    List<PriceCondition>? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showPriceConditionsEditor(
                context,
                initialConditions: const [
                  PriceCondition(minQuantity: 10, priceLevel: 2),
                  PriceCondition(minQuantity: 20, priceLevel: 5),
                ],
                defaultUnitName: 'UND',
                defaultUnitFactor: 1,
              );
            },
            child: const Text('Abrir'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Desde 10 UND → Precio 2'), findsOneWidget);
    expect(find.text('Desde 20 UND → Precio 5'), findsNothing);

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(
      result!.map((condition) => condition.priceLevel).toList(),
      [2, 5],
    );
  });
}
