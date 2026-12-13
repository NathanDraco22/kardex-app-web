import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/widgets/variants/variant_entry_matrix_dialog.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

ProductInDbInBranch _makeProduct({
  required String id,
  required String name,
  String code = '',
  bool isVariantParent = false,
  String? parentId,
  List<String> variantAxes = const [],
  Map<String, String> variantAttributes = const {},
  int currentStock = 0,
  int lastCost = 5000,
  int averageCost = 4000,
  bool isActive = true,
  bool isDeleted = false,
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
    isActive: isActive,
    isDeleted: isDeleted,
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
      averageCost: averageCost,
      lastCost: lastCost,
      maximumCost: lastCost,
      createdAt: now,
    ),
    saleProfile: ProductSaleProfileInDb(
      branchId: 'b1',
      productId: id,
      salePrice: 10000,
      salePrice2: 10000,
      salePrice3: 10000,
      salePrice4: 10000,
      discounts: const [],
      updatedAt: now,
    ),
    children: children,
  );
}

Widget _buildHost({
  required ProductInDbInBranch parent,
  required void Function(List<VariantEntrySelection>? value) onResult,
}) {
  return MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () async {
              final res = await showVariantEntryMatrixDialog(
                context,
                parentProduct: parent,
              );
              onResult(res);
            },
            child: const Text('Abrir'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'modo costo unico oculta costos por fila y aplica el costo comun a todas las variantes seleccionadas',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final v1 = _makeProduct(
        id: 'v1',
        name: 'Camisa - S',
        parentId: 'p1',
        variantAttributes: const {'Talla': 'S'},
        lastCost: 3500,
        averageCost: 3000,
      );
      final v2 = _makeProduct(
        id: 'v2',
        name: 'Camisa - M',
        parentId: 'p1',
        variantAttributes: const {'Talla': 'M'},
        lastCost: 4200,
        averageCost: 4000,
      );
      final vInactive = _makeProduct(
        id: 'v3',
        name: 'Camisa - L',
        parentId: 'p1',
        variantAttributes: const {'Talla': 'L'},
        isActive: false,
      );

      final parent = _makeProduct(
        id: 'p1',
        name: 'Camisa Polo',
        code: 'POLO',
        isVariantParent: true,
        variantAxes: const ['Talla'],
        children: [v1, v2, vInactive],
      );

      List<VariantEntrySelection>? result;
      await tester.pumpWidget(
        _buildHost(parent: parent, onResult: (res) => result = res),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      // Checkbox marcado por defecto y costos por fila ocultos
      final checkbox = tester.widget<Checkbox>(
        find.byKey(const ValueKey('variant_entry_same_cost_checkbox')),
      );
      expect(checkbox.value, isTrue);
      expect(find.byKey(const ValueKey('variant_entry_cost_0')), findsNothing);
      expect(find.byKey(const ValueKey('variant_entry_cost_1')), findsNothing);
      // Variante inactiva filtrada
      expect(find.byKey(const ValueKey('variant_entry_qty_2')), findsNothing);

      // Precarga del costo comun con el primer lastCost > 0 (35.00)
      final sharedField = tester.widget<TextField>(
        find.byKey(const ValueKey('variant_entry_shared_cost_input')),
      );
      expect(sharedField.controller?.text, '35.00');

      // Modifica costo comun y asigna cantidades
      await tester.enterText(
        find.byKey(const ValueKey('variant_entry_shared_cost_input')),
        '45.50',
      );
      await tester.enterText(
        find.byKey(const ValueKey('variant_entry_qty_0')),
        '3',
      );
      await tester.enterText(
        find.byKey(const ValueKey('variant_entry_qty_1')),
        '2',
      );
      await tester.pumpAndSettle();

      expect(find.text('Agregar (5)'), findsOneWidget);
      await tester.tap(find.text('Agregar (5)'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result, hasLength(2));
      expect(result![0].product.id, 'v1');
      expect(result![0].quantity, 3);
      expect(result![0].unitCost, 4550);
      expect(result![1].product.id, 'v2');
      expect(result![1].quantity, 2);
      expect(result![1].unitCost, 4550);
    },
  );

  testWidgets(
    'modo costo individual permite ingresar costos distintos por variante',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final v1 = _makeProduct(
        id: 'v1',
        name: 'Gorra - Roja',
        parentId: 'p1',
        variantAttributes: const {'Color': 'Roja'},
        lastCost: 0,
        averageCost: 2500,
      );
      final v2 = _makeProduct(
        id: 'v2',
        name: 'Gorra - Azul',
        parentId: 'p1',
        variantAttributes: const {'Color': 'Azul'},
        lastCost: 3000,
        averageCost: 2800,
      );

      final parent = _makeProduct(
        id: 'p1',
        name: 'Gorra',
        isVariantParent: true,
        variantAxes: const ['Color'],
        children: [v1, v2],
      );

      List<VariantEntrySelection>? result;
      await tester.pumpWidget(
        _buildHost(parent: parent, onResult: (res) => result = res),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      // Desmarcar checkbox para pasar a modo individual
      await tester.tap(
        find.byKey(const ValueKey('variant_entry_same_cost_checkbox')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('variant_entry_shared_cost_input')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('variant_entry_cost_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('variant_entry_cost_1')), findsOneWidget);

      // Precarga individual: v1 usa averageCost (25.00) porque lastCost == 0; v2 usa lastCost (30.00)
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('variant_entry_cost_0')),
            )
            .controller
            ?.text,
        '25.00',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('variant_entry_cost_1')),
            )
            .controller
            ?.text,
        '30.00',
      );

      await tester.enterText(
        find.byKey(const ValueKey('variant_entry_qty_0')),
        '4',
      );
      final cost0Finder = find.byKey(const ValueKey('variant_entry_cost_0'));
      await tester.ensureVisible(cost0Finder);
      await tester.enterText(cost0Finder, '22.75');
      await tester.enterText(
        find.byKey(const ValueKey('variant_entry_qty_1')),
        '1',
      );
      final cost1Finder = find.byKey(const ValueKey('variant_entry_cost_1'));
      await tester.ensureVisible(cost1Finder);
      await tester.enterText(cost1Finder, '31.25');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Agregar (5)'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result, hasLength(2));
      expect(result![0].product.id, 'v1');
      expect(result![0].quantity, 4);
      expect(result![0].unitCost, 2275);
      expect(result![1].product.id, 'v2');
      expect(result![1].quantity, 1);
      expect(result![1].unitCost, 3125);
    },
  );

  testWidgets(
    'navegacion con flechas arriba y abajo mueve el foco entre filas de cantidad',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final v1 = _makeProduct(
        id: 'v1',
        name: 'Taza - Blanca',
        parentId: 'p1',
        variantAttributes: const {'Color': 'Blanca'},
      );
      final v2 = _makeProduct(
        id: 'v2',
        name: 'Taza - Negra',
        parentId: 'p1',
        variantAttributes: const {'Color': 'Negra'},
      );
      final v3 = _makeProduct(
        id: 'v3',
        name: 'Taza - Verde',
        parentId: 'p1',
        variantAttributes: const {'Color': 'Verde'},
      );

      final parent = _makeProduct(
        id: 'p1',
        name: 'Taza',
        isVariantParent: true,
        variantAxes: const ['Color'],
        children: [v1, v2, v3],
      );

      await tester.pumpWidget(
        _buildHost(parent: parent, onResult: (_) {}),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      final qty0Finder = find.byKey(const ValueKey('variant_entry_qty_0'));
      final qty1Finder = find.byKey(const ValueKey('variant_entry_qty_1'));
      final qty2Finder = find.byKey(const ValueKey('variant_entry_qty_2'));

      await tester.tap(qty0Finder);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(qty0Finder).focusNode?.hasFocus, isTrue);

      // Flecha abajo -> fila 1
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(qty1Finder).focusNode?.hasFocus, isTrue);

      // Flecha abajo -> fila 2
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(qty2Finder).focusNode?.hasFocus, isTrue);

      // Flecha arriba -> fila 1
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(qty1Finder).focusNode?.hasFocus, isTrue);
    },
  );

  testWidgets(
    'en pantalla movil con costo individual renderiza fila en 2 niveles sin overflow',
    (tester) async {
      tester.view.physicalSize = const Size(440, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final v1 = _makeProduct(
        id: 'v1',
        name: 'Camisa - S / Azul',
        code: 'CAM-S-AZ',
        parentId: 'p1',
        variantAttributes: const {'Talla': 'S', 'Color': 'Azul'},
        currentStock: 12,
        lastCost: 3500,
      );

      final parent = _makeProduct(
        id: 'p1',
        name: 'Camisa Polo',
        code: 'POLO',
        isVariantParent: true,
        variantAxes: const ['Talla', 'Color'],
        children: [v1],
      );

      List<VariantEntrySelection>? result;
      await tester.pumpWidget(
        _buildHost(parent: parent, onResult: (res) => result = res),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      // Desmarcar checkbox para pasar a modo costo individual
      await tester.tap(
        find.byKey(const ValueKey('variant_entry_same_cost_checkbox')),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Cantidad'), findsOneWidget);
      expect(find.text('Costo unitario'), findsOneWidget);

      final qtyFinder = find.byKey(const ValueKey('variant_entry_qty_0'));
      final costFinder = find.byKey(const ValueKey('variant_entry_cost_0'));
      expect(qtyFinder, findsOneWidget);
      expect(costFinder, findsOneWidget);

      await tester.enterText(qtyFinder, '3');
      await tester.enterText(costFinder, '40.00');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Agregar (3)'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result, hasLength(1));
      expect(result!.first.quantity, 3);
      expect(result!.first.unitCost, 4000);
    },
  );
}
