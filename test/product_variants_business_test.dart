import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_business/kardex_business.dart';

ProductInDbInBranch _buildBranchProduct({
  required String id,
  required String name,
  bool isVariantParent = false,
  String? parentId,
  List<String> variantAxes = const [],
  Map<String, String> variantAttributes = const {},
  bool isActive = true,
  bool isDeleted = false,
  int currentStock = 0,
  int promiseStock = 0,
  int salePrice = 0,
  int salePrice2 = 0,
  List<ProductInDbInBranch> children = const [],
}) {
  final now = DateTime.fromMillisecondsSinceEpoch(1700000000000);
  return ProductInDbInBranch(
    id: id,
    name: name,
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
      promiseStock: promiseStock,
      averageCost: 1000,
      lastCost: 1000,
      maximumCost: 1000,
      createdAt: now,
    ),
    saleProfile: ProductSaleProfileInDb(
      branchId: 'b1',
      productId: id,
      salePrice: salePrice,
      salePrice2: salePrice2,
      salePrice3: 0,
      salePrice4: 0,
      discounts: const [],
      updatedAt: now,
    ),
    children: children,
  );
}

void main() {
  group('AppSettingModel & AppSettingsPolicy — variantes', () {
    test('defaults seguros en JSON legacy sin campos de variantes', () {
      final settings = AppSettingModel.fromJson({
        'id': 'Default',
        'createdAt': 1700000000000,
      });

      expect(settings.useProductVariants, isFalse);
      expect(settings.variantAttributes, isEmpty);

      final policy = AppSettingsPolicy(settings);
      expect(policy.useProductVariants, isFalse);
      expect(policy.variantAttributes, isEmpty);
    });

    test('serializa y deserializa useProductVariants y variantAttributes', () {
      final settings = AppSettingModel.fromJson({
        'id': 'Default',
        'createdAt': 1700000000000,
        'useProductVariants': true,
        'variantAttributes': [
          {
            'name': ' Talla ',
            'values': [' S ', 'M', ''],
          },
          {
            'name': 'Color',
            'values': ['Azul', 'Rojo'],
          },
        ],
      });

      expect(settings.useProductVariants, isTrue);
      expect(settings.variantAttributes, hasLength(2));
      expect(settings.variantAttributes[0].name, 'Talla');
      expect(settings.variantAttributes[0].values, ['S', 'M']);

      final update = UpdateAppSetting(
        useProductVariants: true,
        variantAttributes: settings.variantAttributes,
      );
      final json = update.toJson();
      expect(json['useProductVariants'], isTrue);
      expect(json['variantAttributes'], hasLength(2));
    });
  });

  group('Product models & DTOs — variantes y retrocompatibilidad', () {
    test('deserializa JSON legacy sin campos de variantes ni children', () {
      final product = ProductInDbInBranch.fromJson({
        'id': 'p1',
        'name': 'Camisa',
        'unitName': 'Unidad',
        'tags': <String>[],
        'hasIva': false,
        'createdAt': 1700000000000,
        'account': {
          'productId': 'p1',
          'branchId': 'b1',
          'currentStock': 10,
          'promiseStock': 2,
          'averageCost': 500,
          'lastCost': 500,
          'maximumCost': 500,
          'createdAt': 1700000000000,
        },
        'saleProfile': {
          'branchId': 'b1',
          'productId': 'p1',
          'salePrice': 1500,
          'discounts': <Map<String, dynamic>>[],
          'updatedAt': 1700000000000,
        },
      });

      expect(product.isVariantParent, isFalse);
      expect(product.isVariantChild, isFalse);
      expect(product.isSimpleProduct, isTrue);
      expect(product.variantAxes, isEmpty);
      expect(product.variantAttributes, isEmpty);
      expect(product.children, isEmpty);
    });

    test('serializa ProductQueryParams solo con flags activos', () {
      final defaultParams = ProductQueryParams(offset: 0, limit: 20);
      expect(defaultParams.toQueryParameters(), {
        'offset': '0',
        'limit': '20',
      });

      final variantParams = ProductQueryParams(
        offset: 0,
        limit: 20,
        onlyRootProducts: true,
        excludeVariantParents: false,
        includeChildren: true,
      );
      expect(variantParams.toQueryParameters(), {
        'offset': '0',
        'limit': '20',
        'onlyRootProducts': 'true',
        'includeChildren': 'true',
      });
    });

    test('serializa DTOs de creación, alta y precios masivos', () {
      final createReq = CreateProductWithVariantsRequest(
        parent: CreateProduct(
          name: 'Camisa Polo',
          code: 'POLO',
          unitName: 'Unidad',
          categoryName: 'Ropa',
          tags: const [],
          hasIva: true,
          isVariantParent: true,
          variantAxes: const ['Talla', 'Color'],
        ),
        variants: const [
          VariantChildInput(
            variantAttributes: {'Talla': 'M', 'Color': 'Azul'},
            initialQuantity: 5,
            initialCost: 10000,
            initialPrice: 20000,
          ),
        ],
        branchId: 'b1',
        defaultSalePrice1: 20000,
      );
      final createJson = createReq.toJson();
      expect(createJson['branchId'], 'b1');
      expect(createJson['defaultSalePrice1'], 20000);
      expect((createJson['variants'] as List), hasLength(1));

      const bulkReq = BulkUpdateVariantPricesRequest(
        branchId: 'b1',
        salePrice1: 25000,
        salePrice4: 22000,
        onlyVariantIds: ['c1'],
      );
      expect(bulkReq.toJson(), {
        'branchId': 'b1',
        'salePrice1': 25000,
        'salePrice4': 22000,
        'onlyVariantIds': ['c1'],
      });
    });
  });

  group('ProductVariantPolicy', () {
    test('normaliza ejes y rechaza vacíos, duplicados o más de 2', () {
      expect(
        ProductVariantPolicy.normalizeVariantAxes([' Talla ', 'Color']),
        ['Talla', 'Color'],
      );
      expect(
        () => ProductVariantPolicy.normalizeVariantAxes([]),
        throwsArgumentError,
      );
      expect(
        () => ProductVariantPolicy.normalizeVariantAxes(['Talla', 'talla']),
        throwsArgumentError,
      );
      expect(
        () => ProductVariantPolicy.normalizeVariantAxes(['A', 'B', 'C']),
        throwsArgumentError,
      );
    });

    test('valida atributos del hijo y rechaza combinaciones duplicadas', () {
      final normalized = ProductVariantPolicy.validateVariantChild(
        ['Talla', 'Color'],
        {'color': ' Azul ', 'talla': ' M '},
      );
      expect(normalized, {'Talla': 'M', 'Color': 'Azul'});

      expect(
        () => ProductVariantPolicy.validateNoDuplicateCombinations([
          {'Talla': 'M', 'Color': 'Azul'},
          {'talla': 'm', 'color': 'azul'},
        ]),
        throwsArgumentError,
      );
    });

    test('genera nombre y código determinista con resolución de colisiones', () {
      final name = ProductVariantPolicy.buildVariantName(
        'Camisa Polo',
        ['Talla', 'Color'],
        {'Color': 'Azul', 'Talla': 'M'},
      );
      expect(name, 'Camisa Polo - M / Azul');

      final code1 = ProductVariantPolicy.buildVariantCode(
        parentCode: 'POLO01',
        axes: ['Talla', 'Color'],
        attributes: {'Talla': 'M', 'Color': 'Azul'},
      );
      expect(code1, 'POLO01-M-AZU');

      final code2 = ProductVariantPolicy.buildVariantCode(
        parentCode: 'POLO01',
        axes: ['Talla', 'Color'],
        attributes: {'Talla': 'M', 'Color': 'Azul'},
        existingCodes: {'POLO01-M-AZU'},
      );
      expect(code2, 'POLO01-M-AZU-2');
    });

    test('calcula stock total y rango de precios solo con hijos activos', () {
      final children = [
        _buildBranchProduct(
          id: 'c1',
          name: 'Camisa - S',
          parentId: 'p1',
          currentStock: 10,
          promiseStock: 2,
          salePrice: 20000,
        ),
        _buildBranchProduct(
          id: 'c2',
          name: 'Camisa - M',
          parentId: 'p1',
          currentStock: 5,
          promiseStock: 0,
          salePrice: 25000,
        ),
        _buildBranchProduct(
          id: 'c3',
          name: 'Camisa - L (inactiva)',
          parentId: 'p1',
          isActive: false,
          currentStock: 99,
          salePrice: 50000,
        ),
      ];

      expect(ProductVariantPolicy.computeParentTotalStock(children), 13);
      expect(
        ProductVariantPolicy.computeParentPriceRange(children),
        const VariantPriceRange(minPrice: 20000, maxPrice: 25000),
      );
      expect(
        ProductVariantPolicy.isSelectableForTransaction(children.first),
        isTrue,
      );
      expect(
        ProductVariantPolicy.isSelectableForTransaction(
          _buildBranchProduct(
            id: 'p1',
            name: 'Camisa',
            isVariantParent: true,
          ),
        ),
        isFalse,
      );
    });
  });
}
