import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/widgets/variants/variant_cell_input.dart';
import 'package:kardex_app_front/widgets/variants/variant_quantity_matrix_dialog.dart';
import 'package:kardex_app_front/widgets/variants/variant_quantity_selection.dart';
import 'package:kardex_business/kardex_business.dart';

ProductInDbInBranch _makeProduct({
  required String id,
  required String name,
  String code = '',
  bool isVariantParent = false,
  String? parentId,
  List<String> variantAxes = const [],
  Map<String, String> variantAttributes = const {},
  int currentStock = 0,
  int salePrice = 10000,
  List<ProductInDbInBranch> children = const [],
}) {
  final now = DateTime.fromMillisecondsSinceEpoch(1700000000000);
  return ProductInDbInBranch(
    id: id,
    name: name,
    code: code,
    unitName: 'Unidad',
    categoryName: 'Ropa',
    tags: const [],
    hasIva: true,
    isVariantParent: isVariantParent,
    parentId: parentId,
    variantAxes: variantAxes,
    variantAttributes: variantAttributes,
    createdAt: now,
    account: ProductAccountInDb(
      productId: id,
      branchId: 'b1',
      currentStock: currentStock,
      promiseStock: 0,
      averageCost: 5000,
      lastCost: 5000,
      maximumCost: 5000,
      createdAt: now,
    ),
    saleProfile: ProductSaleProfileInDb(
      branchId: 'b1',
      productId: id,
      salePrice: salePrice,
      salePrice2: salePrice,
      salePrice3: salePrice,
      salePrice4: salePrice,
      discounts: const [],
      updatedAt: now,
    ),
    children: children,
  );
}

void main() {
  testWidgets(
    'matriz 2 ejes retorna solo variantes con cantidad > 0 y respeta stock',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final childSM = _makeProduct(
        id: 'c1',
        name: 'Camisa - S / Azul',
        parentId: 'p1',
        variantAttributes: const {'Talla': 'S', 'Color': 'Azul'},
        currentStock: 5,
        salePrice: 20000,
      );
      final childMA = _makeProduct(
        id: 'c2',
        name: 'Camisa - M / Azul',
        parentId: 'p1',
        variantAttributes: const {'Talla': 'M', 'Color': 'Azul'},
        currentStock: 3,
        salePrice: 22000,
      );
      final childMR = _makeProduct(
        id: 'c3',
        name: 'Camisa - M / Rojo',
        parentId: 'p1',
        variantAttributes: const {'Talla': 'M', 'Color': 'Rojo'},
        currentStock: 0,
        salePrice: 22000,
      );

      final parent = _makeProduct(
        id: 'p1',
        name: 'Camisa Polo',
        code: 'POLO',
        isVariantParent: true,
        variantAxes: const ['Talla', 'Color'],
        children: [childSM, childMA, childMR],
      );

      List<VariantQuantitySelection>? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    result = await showVariantQuantityMatrixDialog(
                      context,
                      parentProduct: parent,
                      restrictStock: true,
                      allowNegativeStock: false,
                    );
                  },
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      // Verifica encabezado, celda inexistente (S / Rojo) y hint de sin stock (M / Rojo)
      expect(find.text('Camisa Polo'), findsOneWidget);
      expect(find.text('Sin stock'), findsOneWidget);
      expect(find.text('—'), findsNWidgets(2));

      // Ingresa 2 en c1 y 10 en c2 (debe recortarse a 3 por stock disponible)
      final c1Field = find.descendant(
        of: find.byKey(const ValueKey('variant_cell_c1')),
        matching: find.byType(TextField),
      );
      final c2Field = find.descendant(
        of: find.byKey(const ValueKey('variant_cell_c2')),
        matching: find.byType(TextField),
      );

      await tester.enterText(c1Field, '2');
      await tester.enterText(c2Field, '10');
      await tester.pumpAndSettle();

      expect(find.text('Agregar (5)'), findsOneWidget);

      await tester.tap(find.text('Agregar (5)'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result, hasLength(2));
      expect(result![0].product.id, 'c1');
      expect(result![0].quantity, 2);
      expect(result![1].product.id, 'c2');
      expect(result![1].quantity, 3);
    },
  );

  testWidgets('tabla 1 eje permite seleccionar cantidades y confirmar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final c1 = _makeProduct(
      id: 'c1',
      name: 'Gorra - M',
      code: 'GOR-M',
      parentId: 'p1',
      variantAttributes: const {'Talla': 'M'},
      currentStock: 8,
      salePrice: 15000,
    );
    final parent = _makeProduct(
      id: 'p1',
      name: 'Gorra',
      isVariantParent: true,
      variantAxes: const ['Talla'],
      children: [c1],
    );

    List<VariantQuantitySelection>? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                result = await showVariantQuantityMatrixDialog(
                  context,
                  parentProduct: parent,
                );
              },
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    final c1Field = find.descendant(
      of: find.byKey(const ValueKey('variant_cell_c1')),
      matching: find.byType(TextField),
    );
    await tester.enterText(c1Field, '4');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Agregar (4)'));
    await tester.pumpAndSettle();

    expect(result, hasLength(1));
    expect(result!.first.quantity, 4);
    expect(result!.first.subtotal, 60000);
  });

  testWidgets(
    'VariantCellInput repinta resaltado ambar inmediatamente al recibir y perder foco y al cambiar focusNode',
    (tester) async {
      final focusA = FocusNode();
      final focusB = FocusNode();
      addTearDown(focusA.dispose);
      addTearDown(focusB.dispose);

      Widget buildCell(FocusNode node) {
        return MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 100,
                child: VariantCellInput(
                  quantity: 0,
                  availableStock: 10,
                  enabled: true,
                  focusNode: node,
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        );
      }

      BoxDecoration cellDecoration() {
        final container = tester.widget<Container>(
          find.descendant(
            of: find.byType(VariantCellInput),
            matching: find.byType(Container),
          ),
        );
        return container.decoration! as BoxDecoration;
      }

      await tester.pumpWidget(buildCell(focusA));
      await tester.pumpAndSettle();

      expect(
        (cellDecoration().border! as Border).top.color,
        isNot(Colors.amber.shade700),
      );

      // Al enfocar focusA debe repintar el borde ambar de inmediato
      focusA.requestFocus();
      await tester.pumpAndSettle();
      expect(
        (cellDecoration().border! as Border).top.color,
        Colors.amber.shade700,
      );
      expect(
        cellDecoration().color,
        Colors.amber.shade200.withValues(alpha: 0.55),
      );

      // Cambiar focusNode en didUpdateWidget debe remover listener anterior y escuchar el nuevo
      await tester.pumpWidget(buildCell(focusB));
      await tester.pumpAndSettle();

      focusB.requestFocus();
      await tester.pumpAndSettle();
      expect(
        (cellDecoration().border! as Border).top.color,
        Colors.amber.shade700,
      );

      focusB.unfocus();
      await tester.pumpAndSettle();
      expect(
        (cellDecoration().border! as Border).top.color,
        isNot(Colors.amber.shade700),
      );
    },
  );
}
