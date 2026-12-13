import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/product_catalog/product_list/dialogs/manage_product_variants_dialog.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakeVariantsProductsRepository extends ProductsRepository {
  _FakeVariantsProductsRepository({required List<ProductInDbInBranch> initial})
      : _variants = List<ProductInDbInBranch>.from(initial),
        super(ProductsDataSource.instance);

  final List<ProductInDbInBranch> _variants;
  int getVariantsCalls = 0;
  String? lastBranchId;
  AddVariantsToParentRequest? lastAddRequest;
  BulkUpdateVariantPricesRequest? lastBulkRequest;

  @override
  Future<List<ProductInDbInBranch>> getProductVariants(
    String parentId, {
    String? branchId,
  }) async {
    getVariantsCalls++;
    lastBranchId = branchId;
    return List<ProductInDbInBranch>.unmodifiable(_variants);
  }

  @override
  Future<ProductInDbInBranch> addVariantsToParent(
    String parentId,
    AddVariantsToParentRequest request,
  ) async {
    lastAddRequest = request;
    for (var i = 0; i < request.variants.length; i++) {
      final input = request.variants[i];
      _variants.add(
        _makeVariant(
          id: 'var-new-$i',
          parentId: parentId,
          code: input.code.isEmpty ? 'NEW-$i' : input.code,
          attributes: input.variantAttributes,
          stock: input.initialQuantity,
          salePrice: input.initialPrice,
        ),
      );
    }
    return _variants.last;
  }

  @override
  Future<List<ProductInDbInBranch>> bulkUpdateVariantPrices(
    String parentId,
    BulkUpdateVariantPricesRequest request,
  ) async {
    lastBulkRequest = request;
    for (var i = 0; i < _variants.length; i++) {
      final v = _variants[i];
      if (request.onlyVariantIds != null &&
          !request.onlyVariantIds!.contains(v.id)) {
        continue;
      }
      if (request.salePrice1 != null) {
        v.saleProfile.salePrice = request.salePrice1!;
      }
      if (request.salePrice2 != null) {
        v.saleProfile.salePrice2 = request.salePrice2!;
      }
    }
    return List<ProductInDbInBranch>.unmodifiable(_variants);
  }
}

ProductInDb _makeParent() {
  return ProductInDb(
    id: 'parent-1',
    name: 'Camiseta Básica',
    code: 'CAM',
    unitName: 'Unidad',
    categoryName: 'Ropa',
    tags: const [],
    hasIva: true,
    isVariantParent: true,
    variantAxes: const ['Talla', 'Color'],
    createdAt: DateTime(2026, 12, 1),
  );
}

ProductInDbInBranch _makeVariant({
  required String id,
  required String parentId,
  required String code,
  required Map<String, String> attributes,
  required int stock,
  required int salePrice,
}) {
  final now = DateTime(2026, 12, 1);
  return ProductInDbInBranch(
    id: id,
    name: 'Camiseta Básica - ${attributes.values.join(' / ')}',
    code: code,
    unitName: 'Unidad',
    categoryName: 'Ropa',
    tags: const [],
    hasIva: true,
    parentId: parentId,
    variantAttributes: attributes,
    createdAt: now,
    account: ProductAccountInDb(
      productId: id,
      branchId: 'branch-1',
      currentStock: stock,
      averageCost: 500,
      lastCost: 500,
      maximumCost: 500,
      createdAt: now,
    ),
    saleProfile: ProductSaleProfileInDb(
      branchId: 'branch-1',
      productId: id,
      salePrice: salePrice,
      salePrice2: 0,
      salePrice3: 0,
      salePrice4: 0,
    ),
  );
}

Widget _wrapDialog(Widget child) {
  return MaterialApp(
    home: Scaffold(
      body: child,
    ),
  );
}

void main() {
  group('ManageProductVariantsDialog', () {
    testWidgets('carga y muestra variantes con atributos, código, stock y precio',
        (tester) async {
      final repo = _FakeVariantsProductsRepository(
        initial: [
          _makeVariant(
            id: 'v1',
            parentId: 'parent-1',
            code: 'CAM-M-ROJO',
            attributes: const {'Talla': 'M', 'Color': 'Rojo'},
            stock: 12,
            salePrice: 1500,
          ),
          _makeVariant(
            id: 'v2',
            parentId: 'parent-1',
            code: 'CAM-L-AZUL',
            attributes: const {'Talla': 'L', 'Color': 'Azul'},
            stock: 5,
            salePrice: 1800,
          ),
        ],
      );

      await tester.pumpWidget(
        _wrapDialog(
          ManageProductVariantsDialog(
            parent: _makeParent(),
            productsRepository: repo,
            branchId: 'branch-1',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(repo.getVariantsCalls, 1);
      expect(repo.lastBranchId, 'branch-1');
      expect(find.text('Variantes de Camiseta Básica'), findsOneWidget);
      expect(find.text('Talla: M • Color: Rojo'), findsOneWidget);
      expect(find.text('Talla: L • Color: Azul'), findsOneWidget);
      expect(find.text('CAM-M-ROJO'), findsOneWidget);
      expect(find.text('CAM-L-AZUL'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
    });

    testWidgets('abre Agregar variantes y envía nueva combinación respetando ejes',
        (tester) async {
      final repo = _FakeVariantsProductsRepository(
        initial: [
          _makeVariant(
            id: 'v1',
            parentId: 'parent-1',
            code: 'CAM-M-ROJO',
            attributes: const {'Talla': 'M', 'Color': 'Rojo'},
            stock: 12,
            salePrice: 1500,
          ),
        ],
      );

      await tester.pumpWidget(
        _wrapDialog(
          ManageProductVariantsDialog(
            parent: _makeParent(),
            productsRepository: repo,
            branchId: 'branch-1',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Agregar variantes'));
      await tester.pumpAndSettle();

      expect(find.text('Guardar variantes'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Talla'),
        'XL',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Color'),
        'Verde',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Código (opcional)'),
        'CAM-XL-VERDE',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Stock inicial'),
        '8',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Precio 1'),
        '20.00',
      );

      await tester.tap(find.text('Guardar variantes'));
      await tester.pumpAndSettle();

      expect(repo.lastAddRequest, isNotNull);
      expect(repo.lastAddRequest!.variants.length, 1);
      final added = repo.lastAddRequest!.variants.first;
      expect(added.variantAttributes, {'Talla': 'XL', 'Color': 'Verde'});
      expect(added.code, 'CAM-XL-VERDE');
      expect(added.initialQuantity, 8);
      expect(added.initialPrice, 2000);
      expect(find.text('Talla: XL • Color: Verde'), findsOneWidget);
    });

    testWidgets('actualiza precios en lote para variantes seleccionadas',
        (tester) async {
      final repo = _FakeVariantsProductsRepository(
        initial: [
          _makeVariant(
            id: 'v1',
            parentId: 'parent-1',
            code: 'CAM-M-ROJO',
            attributes: const {'Talla': 'M', 'Color': 'Rojo'},
            stock: 12,
            salePrice: 1500,
          ),
          _makeVariant(
            id: 'v2',
            parentId: 'parent-1',
            code: 'CAM-L-AZUL',
            attributes: const {'Talla': 'L', 'Color': 'Azul'},
            stock: 5,
            salePrice: 1800,
          ),
        ],
      );

      await tester.pumpWidget(
        _wrapDialog(
          ManageProductVariantsDialog(
            parent: _makeParent(),
            productsRepository: repo,
            branchId: 'branch-1',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Seleccionar únicamente la primera variante.
      await tester.tap(find.text('Talla: M • Color: Rojo'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Actualizar precios en lote (1)'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Precio 1'),
        '25.50',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Precio 2'),
        '22.00',
      );

      await tester.tap(find.text('Aplicar precios'));
      await tester.pumpAndSettle();

      expect(repo.lastBulkRequest, isNotNull);
      expect(repo.lastBulkRequest!.branchId, 'branch-1');
      expect(repo.lastBulkRequest!.salePrice1, 2550);
      expect(repo.lastBulkRequest!.salePrice2, 2200);
      expect(repo.lastBulkRequest!.salePrice3, isNull);
      expect(repo.lastBulkRequest!.onlyVariantIds, ['v1']);
    });
  });
}
