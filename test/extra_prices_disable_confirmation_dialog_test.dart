import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/settings/view/app_settings/extra_prices_disable_confirmation_dialog.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('exige reconocer el riesgo antes de desactivar', (tester) async {
    bool? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showExtraPricesDisableConfirmationDialog(context);
            },
            child: const Text('Abrir'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Desactivar Precios Extra'), findsOneWidget);
    expect(find.text('Desactivar de todos modos'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );

    await tester.tap(find.text('Desactivar de todos modos'));
    await tester.pumpAndSettle();

    expect(result, isTrue);
  });

  testWidgets('cancelar devuelve false', (tester) async {
    bool? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showExtraPricesDisableConfirmationDialog(context);
            },
            child: const Text('Abrir'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(result, isFalse);
  });
}
