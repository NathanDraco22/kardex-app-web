import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/product_catalog/product_list/dialogs/variant_builder_section.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget buildTestApp({
    required ValueChanged<VariantBuilderResult> onChanged,
    List<VariantAttributeDefinition> availableAttributes = const [
      VariantAttributeDefinition(name: 'Talla', values: ['S', 'M', 'L']),
      VariantAttributeDefinition(name: 'Color', values: ['Rojo', 'Azul']),
    ],
  }) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: VariantBuilderSection(
            availableAttributes: availableAttributes,
            parentName: 'Camisa',
            parentCode: 'CAM',
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }

  group('VariantBuilderSection', () {
    testWidgets('construye 1 eje con valores y sugerencias', (tester) async {
      VariantBuilderResult? latest;
      await tester.pumpWidget(buildTestApp(onChanged: (r) => latest = r));
      await tester.pumpAndSettle();

      expect(latest?.isValid, isFalse);

      await tester.enterText(
        find.byKey(const ValueKey('variant_axis_1_input')),
        'Talla',
      );
      await tester.pump();

      // Deben aparecer sugerencias de Talla (S, M, L)
      expect(find.text('+ S'), findsOneWidget);
      await tester.tap(find.text('+ S'));
      await tester.pump();

      // Agregar segundo valor manualmente
      await tester.enterText(
        find.byKey(const ValueKey('variant_axis_1_value_input')),
        'XL',
      );
      await tester.tap(find.byKey(const ValueKey('variant_axis_1_add_value_btn')));
      await tester.pump();

      expect(latest, isNotNull);
      expect(latest!.isValid, isTrue);
      expect(latest!.axes, ['Talla']);
      expect(latest!.variants.length, 2);
      expect(latest!.variants[0].variantAttributes, {'Talla': 'S'});
      expect(latest!.variants[1].variantAttributes, {'Talla': 'XL'});
    });

    testWidgets('construye 2 ejes y genera producto cartesiano', (tester) async {
      VariantBuilderResult? latest;
      await tester.pumpWidget(buildTestApp(onChanged: (r) => latest = r));
      await tester.pumpAndSettle();

      // Eje 1: Talla -> S, M
      await tester.enterText(
        find.byKey(const ValueKey('variant_axis_1_input')),
        'Talla',
      );
      await tester.pump();
      await tester.tap(find.text('+ S'));
      await tester.pump();
      await tester.tap(find.text('+ M'));
      await tester.pump();

      // Habilitar Eje 2
      await tester.tap(find.byKey(const ValueKey('variant_add_second_axis_btn')));
      await tester.pump();

      await tester.enterText(
        find.byKey(const ValueKey('variant_axis_2_input')),
        'Color',
      );
      await tester.pump();
      await tester.ensureVisible(find.text('+ Rojo'));
      await tester.tap(find.text('+ Rojo'));
      await tester.pump();
      await tester.ensureVisible(find.text('+ Azul'));
      await tester.tap(find.text('+ Azul'));
      await tester.pump();

      expect(latest, isNotNull);
      expect(latest!.isValid, isTrue);
      expect(latest!.axes, ['Talla', 'Color']);
      expect(latest!.variants.length, 4);
      expect(latest!.variants.map((v) => v.variantAttributes).toList(), [
        {'Talla': 'S', 'Color': 'Rojo'},
        {'Talla': 'S', 'Color': 'Azul'},
        {'Talla': 'M', 'Color': 'Rojo'},
        {'Talla': 'M', 'Color': 'Azul'},
      ]);

      // Quitar Eje 2 vuelve a 1 eje con 2 combinaciones
      final removeAxisBtn =
          find.byKey(const ValueKey('variant_remove_second_axis_btn'));
      await tester.ensureVisible(removeAxisBtn);
      await tester.tap(removeAxisBtn);
      await tester.pump();

      expect(latest!.axes, ['Talla']);
      expect(latest!.variants.length, 2);
    });

    testWidgets('aplica mismo costo y precio a todas las variantes por defecto', (
      tester,
    ) async {
      VariantBuilderResult? latest;
      await tester.pumpWidget(buildTestApp(onChanged: (r) => latest = r));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('variant_preset_Tamaño')));
      await tester.pump();

      await tester.enterText(
        find.byKey(const ValueKey('variant_default_cost_input')),
        '8.50',
      );
      await tester.enterText(
        find.byKey(const ValueKey('variant_default_sale_price_input')),
        '19.99',
      );
      await tester.pump();

      expect(find.byKey(const ValueKey('variant_code_0')), findsNothing);
      expect(find.byKey(const ValueKey('variant_cost_0')), findsNothing);
      expect(find.byKey(const ValueKey('variant_price_0')), findsNothing);
      expect(latest, isNotNull);
      expect(latest!.isValid, isTrue);
      expect(latest!.defaultSalePrice1, 1999);
      expect(latest!.variants.length, 3);
      for (final v in latest!.variants) {
        expect(v.code, isEmpty);
        expect(v.initialCost, 850);
        expect(v.initialPrice, 1999);
      }
    });

    testWidgets('edita precio comun y valores por variante en tabla', (
      tester,
    ) async {
      VariantBuilderResult? latest;
      await tester.pumpWidget(buildTestApp(onChanged: (r) => latest = r));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('variant_axis_1_input')),
        'Talla',
      );
      await tester.pump();
      await tester.tap(find.text('+ S'));
      await tester.pump();

      // Activar código distinto y desactivar el modo unificado
      await tester.tap(
        find.byKey(const ValueKey('variant_custom_code_checkbox')),
      );
      await tester.tap(
        find.byKey(const ValueKey('variant_same_cost_price_switch')),
      );
      await tester.pump();

      await tester.enterText(
        find.byKey(const ValueKey('variant_default_sale_price_input')),
        '25.50',
      );
      await tester.enterText(
        find.byKey(const ValueKey('variant_code_0')),
        'CAM-S-01',
      );
      await tester.enterText(
        find.byKey(const ValueKey('variant_stock_0')),
        '12',
      );
      await tester.enterText(
        find.byKey(const ValueKey('variant_cost_0')),
        '10.25',
      );
      await tester.enterText(
        find.byKey(const ValueKey('variant_price_0')),
        '29.99',
      );
      await tester.pump();

      expect(latest, isNotNull);
      expect(latest!.isValid, isTrue);
      expect(latest!.defaultSalePrice1, 2550);
      final variant = latest!.variants.single;
      expect(variant.code, 'CAM-S-01');
      expect(variant.initialQuantity, 12);
      expect(variant.initialCost, 1025);
      expect(variant.initialPrice, 2999);
    });

    testWidgets('bloquea si las combinaciones superan el limite de 100', (
      tester,
    ) async {
      VariantBuilderResult? latest;
      await tester.pumpWidget(
        buildTestApp(
          availableAttributes: const [],
          onChanged: (r) => latest = r,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('variant_axis_1_input')),
        'Talla',
      );
      for (var i = 1; i <= 11; i++) {
        await tester.enterText(
          find.byKey(const ValueKey('variant_axis_1_value_input')),
          'T$i',
        );
        await tester.tap(
          find.byKey(const ValueKey('variant_axis_1_add_value_btn')),
        );
        await tester.pump();
      }

      await tester.tap(find.byKey(const ValueKey('variant_add_second_axis_btn')));
      await tester.pump();

      await tester.enterText(
        find.byKey(const ValueKey('variant_axis_2_input')),
        'Color',
      );
      for (var i = 1; i <= 10; i++) {
        await tester.enterText(
          find.byKey(const ValueKey('variant_axis_2_value_input')),
          'C$i',
        );
        await tester.tap(
          find.byKey(const ValueKey('variant_axis_2_add_value_btn')),
        );
        await tester.pump();
      }

      expect(latest, isNotNull);
      expect(latest!.isValid, isFalse);
      expect(latest!.validationError, contains('100'));
    });

    testWidgets('aplica presets rápidos en 1 clic (Sabores y Ropa)', (
      tester,
    ) async {
      VariantBuilderResult? latest;
      await tester.pumpWidget(buildTestApp(onChanged: (r) => latest = r));
      await tester.pumpAndSettle();

      // Aplicar preset de 1 eje: Sabores
      await tester.tap(find.byKey(const ValueKey('variant_preset_Sabores')));
      await tester.pump();

      expect(latest, isNotNull);
      expect(latest!.isValid, isTrue);
      expect(latest!.axes, ['Sabor']);
      expect(latest!.variants.length, 5);
      expect(latest!.variants.first.variantAttributes, {'Sabor': 'Fresa'});

      // Aplicar preset de 2 ejes: Ropa (Talla × Color)
      await tester.tap(
        find.byKey(const ValueKey('variant_preset_Ropa (Talla × Color)')),
      );
      await tester.pump();

      expect(latest!.isValid, isTrue);
      expect(latest!.axes, ['Talla', 'Color']);
      expect(latest!.variants.length, 20);
      expect(latest!.variants.first.variantAttributes, {
        'Talla': 'XS',
        'Color': 'Negro',
      });
    });

    testWidgets('restaura initialResult y permite navegar celdas con teclado', (
      tester,
    ) async {
      const initial = VariantBuilderResult(
        axes: ['Talla'],
        defaultSalePrice1: 1500,
        variants: [
          VariantChildInput(
            code: 'CAM-S',
            variantAttributes: {'Talla': 'S'},
            initialQuantity: 5,
            initialCost: 800,
            initialPrice: 1600,
          ),
          VariantChildInput(
            code: 'CAM-M',
            variantAttributes: {'Talla': 'M'},
            initialQuantity: 3,
            initialCost: 800,
            initialPrice: 1700,
          ),
        ],
      );

      VariantBuilderResult? latest;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: VariantBuilderSection(
                parentName: 'Camisa',
                parentCode: 'CAM',
                initialResult: initial,
                onChanged: (r) => latest = r,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(latest, isNotNull);
      expect(latest!.isValid, isTrue);
      expect(latest!.defaultSalePrice1, 1500);
      expect(latest!.variants.length, 2);
      expect(latest!.variants[0].code, 'CAM-S');
      expect(latest!.variants[0].initialQuantity, 5);
      expect(latest!.variants[0].initialCost, 800);
      expect(latest!.variants[0].initialPrice, 1600);

      // Enfocar código de fila 0 y mover con ArrowDown a código de fila 1
      final code0Finder = find.byKey(const ValueKey('variant_code_0'));
      await tester.ensureVisible(code0Finder);
      await tester.tap(code0Finder);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();

      final code1Field = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const ValueKey('variant_code_1')),
          matching: find.byType(TextField),
        ),
      );
      expect(code1Field.focusNode?.hasFocus, isTrue);

      // Mover con ArrowUp de vuelta a código de fila 0
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();

      final code0Field = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const ValueKey('variant_code_0')),
          matching: find.byType(TextField),
        ),
      );
      expect(code0Field.focusNode?.hasFocus, isTrue);
    });

    testWidgets(
      'showVariantBuilderDialog configura variantes y retorna VariantBuilderResult válido',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        VariantBuilderResult? dialogResult;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () async {
                    dialogResult = await showVariantBuilderDialog(
                      context,
                      parentName: 'Helado',
                      parentCode: 'HEL',
                      suggestedAttributes: const [],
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

        // Confirmar inicialmente deshabilitado
        final confirmBtn = tester.widget<FilledButton>(
          find.byKey(const ValueKey('variant_dialog_confirm_btn')),
        );
        expect(confirmBtn.onPressed, isNull);

        // Aplicar preset Sabores
        await tester.tap(find.byKey(const ValueKey('variant_preset_Sabores')));
        await tester.pumpAndSettle();

        // Confirmar ahora habilitado
        await tester.tap(
          find.byKey(const ValueKey('variant_dialog_confirm_btn')),
        );
        await tester.pumpAndSettle();

        expect(dialogResult, isNotNull);
        expect(dialogResult!.isValid, isTrue);
        expect(dialogResult!.axes, ['Sabor']);
        expect(dialogResult!.variants.length, 5);
      },
    );
  });
}
