import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/inventory/adjustment_request/view_controller.dart';
import 'package:kardex_app_front/src/modules/inventory/adjustment_request/widgets/adjustment_request_editor_table.dart';
import 'package:kardex_app_front/src/modules/inventory/adjustment_request/widgets/adjustment_request_item_table.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

ProductInDbInBranch _buildProduct({
  required String id,
  int averageCost = 500,
}) {
  final now = DateTime(2026, 12, 1);
  return ProductInDbInBranch(
    id: id,
    name: 'Producto $id',
    unitName: 'UND',
    categoryName: 'General',
    tags: const [],
    hasIva: false,
    extraUnits: const [],
    defaultUnitIndex: 0,
    wholesaleUnitIndex: 0,
    priceUnitFactor: 1,
    createdAt: now,
    account: ProductAccountInDb(
      branchId: 'b1',
      productId: id,
      currentStock: 0,
      averageCost: averageCost,
      lastCost: averageCost,
      maximumCost: averageCost,
      promiseStock: 0,
      createdAt: now,
    ),
    saleProfile: ProductSaleProfileInDb(
      branchId: 'b1',
      productId: id,
      salePrice: 1000,
      salePrice2: 0,
      salePrice3: 0,
      salePrice4: 0,
      discounts: const [],
    ),
  );
}

AdjustmentRequestRow _buildRow(String id, {int cost = 500}) {
  return AdjustmentRequestRow(
    product: _buildProduct(id: id, averageCost: cost),
    systemStock: 0,
    countedQuantity: 0,
    selectedUnitIndex: 0,
    conversionFactor: 1,
    selectedUnitName: 'UND',
    unitaryCost: cost,
  );
}

void main() {
  group('AdjustmentRequestViewController foco pendiente', () {
    test('consumePendingFocus solo retorna true una vez para la fila recién agregada', () {
      final controller = AdjustmentRequestViewController();
      controller.addRow(_buildRow('p1'));

      expect(controller.consumePendingFocus('p1'), isTrue);
      expect(controller.consumePendingFocus('p1'), isFalse);
      expect(controller.consumePendingFocus('p2'), isFalse);

      controller.addRow(_buildRow('p2'));
      controller.clear();
      expect(controller.consumePendingFocus('p2'), isFalse);
    });
  });

  group('AdjustmentRequestEditorTable foco, scroll y costo en cero', () {
    testWidgets('recorrer filas con Enter avanza secuencialmente sin saltar y marca costos en 0 en rojo', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final controller = AdjustmentRequestViewController();
      for (var i = 0; i < 20; i++) {
        controller.addRow(_buildRow('p$i', cost: i == 0 ? 0 : 500));
      }
      controller.consumePendingFocus('p19');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 1200,
              height: 500,
              child: AdjustmentRequestEditorTable(
                viewController: controller,
                onAddProduct: () async {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final zeroCostFormatted = NumberFormatter.convertToMoneyLike(0);
      final fiveCostFormatted = NumberFormatter.convertToMoneyLike(500);

      final zeroCostText = tester.widget<Text>(find.text(zeroCostFormatted).first);
      expect(zeroCostText.style?.color, Colors.red.shade700);

      final nonZeroCostText = tester.widget<Text>(find.text(fiveCostFormatted).first);
      expect(nonZeroCostText.style?.color, isNot(Colors.red.shade700));

      final textFields = find.byType(TextField);
      await tester.tap(textFields.at(0));
      await tester.pump();

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      final secondField = tester.widget<TextField>(textFields.at(1));
      expect(secondField.focusNode?.hasFocus, isTrue);
    });
  });

  group('AdjustmentRequestItemTable costo en cero', () {
    testWidgets('muestra en rojo el costo unitario cuando es 0 en el detalle', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final items = [
        AdjustmentRequestItem(
          productId: 'p0',
          productName: 'Producto sin costo',
          unitName: 'UND',
          conversionFactor: 1,
          priceUnitFactor: 1,
          systemStock: 0,
          countedQuantity: 5,
          difference: 5,
          cost: 0,
          subtotal: 0,
        ),
        AdjustmentRequestItem(
          productId: 'p1',
          productName: 'Producto con costo',
          unitName: 'UND',
          conversionFactor: 1,
          priceUnitFactor: 1,
          systemStock: 0,
          countedQuantity: 5,
          difference: 5,
          cost: 500,
          subtotal: 2500,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 1200,
              height: 500,
              child: AdjustmentRequestItemTable(
                items: items,
                entryTotal: 2500,
                exitTotal: 0,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final zeroCostFormatted = NumberFormatter.convertToMoneyLike(0);
      final fiveCostFormatted = NumberFormatter.convertToMoneyLike(500);

      final zeroCostText = tester.widget<Text>(find.text(zeroCostFormatted).first);
      expect(zeroCostText.style?.color, Colors.red.shade700);

      final nonZeroCostText = tester.widget<Text>(find.text(fiveCostFormatted).first);
      expect(nonZeroCostText.style?.color, isNot(Colors.red.shade700));
    });
  });
}
