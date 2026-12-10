import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/finance/range_finance_report/widgets/summary_row_item.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('ProfitMarginPolicy.calculateOnCost', () {
    test('calcula porcentaje positivo correctamente sobre el costo', () {
      final result = ProfitMarginPolicy.calculateOnCost(
        cost: 10000,
        utility: 4250,
      );

      expect(result.isCalculable, isTrue);
      expect(result.isNonNegative, isTrue);
      expect(result.percentage, closeTo(42.5, 0.0001));
      expect(result.format(), '42.50%');
    });

    test('calcula porcentaje negativo cuando hay pérdida', () {
      final result = ProfitMarginPolicy.calculateOnCost(
        cost: 20000,
        utility: -2500,
      );

      expect(result.isCalculable, isTrue);
      expect(result.isNonNegative, isFalse);
      expect(result.percentage, closeTo(-12.5, 0.0001));
      expect(result.format(), '-12.50%');
    });

    test('retorna 0.00% cuando costo y ganancia son 0', () {
      final result = ProfitMarginPolicy.calculateOnCost(
        cost: 0,
        utility: 0,
      );

      expect(result.isCalculable, isTrue);
      expect(result.isNonNegative, isTrue);
      expect(result.percentage, 0.0);
      expect(result.format(), '0.00%');
    });

    test('retorna no calculable (—) cuando costo es 0 y ganancia es distinta de 0', () {
      final result = ProfitMarginPolicy.calculateOnCost(
        cost: 0,
        utility: 5000,
      );

      expect(result.isCalculable, isFalse);
      expect(result.isNonNegative, isTrue);
      expect(result.percentage, isNull);
      expect(result.format(), '—');
    });
  });

  group('SummaryRowItem', () {
    testWidgets('muestra el porcentaje sobre costo debajo de Ganancia', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SummaryRowItem(
              icon: Icons.point_of_sale_rounded,
              title: 'Total Ventas',
              subtitle: '2 documentos',
              total: 15000,
              cost: 10000,
              utility: 5000,
            ),
          ),
        ),
      );

      expect(find.textContaining('Costo:'), findsOneWidget);
      expect(find.textContaining('Ganancia:'), findsOneWidget);
      expect(find.text('Margen s/costo: 50.00%'), findsOneWidget);

      final gananciaTop = tester.getTopLeft(find.textContaining('Ganancia:')).dy;
      final margenTop = tester.getTopLeft(find.text('Margen s/costo: 50.00%')).dy;
      expect(margenTop, greaterThan(gananciaTop));
    });

    testWidgets('muestra porcentaje negativo en rojo cuando hay pérdida', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SummaryRowItem(
              icon: Icons.point_of_sale_rounded,
              title: 'Ventas Contado',
              subtitle: '1 documento',
              total: 8000,
              cost: 10000,
              utility: -2000,
            ),
          ),
        ),
      );

      final textFinder = find.text('Margen s/costo: -20.00%');
      expect(textFinder, findsOneWidget);
      final textWidget = tester.widget<Text>(textFinder);
      expect(textWidget.style?.color, Colors.red.shade700);
    });

    testWidgets('no muestra margen cuando no se proveen costo y utilidad', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SummaryRowItem(
              icon: Icons.payments_outlined,
              title: 'Efectivo',
              subtitle: '3 recibos',
              total: 10000,
            ),
          ),
        ),
      );

      expect(find.textContaining('Margen s/costo:'), findsNothing);
    });
  });
}
