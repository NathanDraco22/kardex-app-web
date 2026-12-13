import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/cubit/read_terminal_product_cubit.dart';
import 'package:kardex_business/kardex_business.dart';

ProductInDbInBranch _buildProduct(String id, {String name = 'Producto'}) {
  final now = DateTime(2026, 11, 29, 8, 0);
  return ProductInDbInBranch(
    id: id,
    name: '$name $id',
    code: 'COD-$id',
    unitName: 'Unidad',
    categoryName: 'General',
    brandName: 'Marca',
    tags: const [],
    extraUnits: const [],
    defaultUnitIndex: 0,
    wholesaleUnitIndex: 0,
    hasIva: false,
    productType: ProductType.item,
    createdAt: now,
    saleProfile: ProductSaleProfileInDb(
      productId: id,
      branchId: 'branch-1',
      salePrice: 10000,
      salePrice2: 9000,
      salePrice3: 8000,
      salePrice4: 7000,
    ),
    account: ProductAccountInDb(
      productId: id,
      branchId: 'branch-1',
      currentStock: 50,
      promiseStock: 0,
      averageCost: 5000,
      lastCost: 5000,
      maximumCost: 5000,
      createdAt: now,
    ),
  );
}

class _FakeProductsRepository extends ProductsRepository {
  _FakeProductsRepository() : super(ProductsDataSource());

  int getAllCalls = 0;
  int searchCalls = 0;
  final List<ProductQueryParams> capturedQueryParams = [];
  final List<({bool onlyRootProducts, bool includeChildren})>
      capturedSearchVariantFlags = [];

  Future<List<ProductInDbInBranch>> Function(
    ProductQueryParams queryParams,
    String branchId,
  )? onGetAll;

  Future<List<ProductInDbInBranch>> Function(
    String keyword,
    String branchId,
  )? onSearch;

  @override
  Future<List<ProductInDbInBranch>> getAllProductsInBranch(
    ProductQueryParams queryParams,
    String branchId,
  ) async {
    getAllCalls++;
    capturedQueryParams.add(queryParams);
    if (onGetAll != null) {
      return onGetAll!(queryParams, branchId);
    }
    return const [];
  }

  @override
  Future<List<ProductInDbInBranch>> searchProductInBranch(
    String keyword,
    String branchId, {
    ProductType? productType,
    bool? onlyInventory,
    bool onlyRootProducts = false,
    bool excludeVariantParents = false,
    String? parentId,
    bool includeChildren = false,
  }) async {
    searchCalls++;
    capturedSearchVariantFlags.add((
      onlyRootProducts: onlyRootProducts,
      includeChildren: includeChildren,
    ));
    if (onSearch != null) {
      return onSearch!(keyword, branchId);
    }
    return const [];
  }
}

void main() {
  group('ReadTerminalProductCubit', () {
    late _FakeProductsRepository repo;
    late ReadTerminalProductCubit cubit;

    setUp(() {
      repo = _FakeProductsRepository();
      cubit = ReadTerminalProductCubit(
        productsRepository: repo,
        branchId: 'branch-1',
      );
    });

    tearDown(() async {
      await cubit.close();
    });

    test('no pagina ni reinicia a cache inicial al hacer scroll tras buscar', () async {
      final initialPage = List.generate(
        paginationItems,
        (i) => _buildProduct('init-$i', name: 'Inicial'),
      );
      final searchResults = List.generate(
        21,
        (i) => _buildProduct('search-$i', name: 'Cafe'),
      );

      repo.onGetAll = (params, _) async {
        if (params.offset == 0) return initialPage;
        return [_buildProduct('page2-0', name: 'Pagina2')];
      };
      repo.onSearch = (keyword, _) async => searchResults;

      await cubit.loadProducts();
      expect(cubit.isLastPage, isFalse);
      expect(repo.getAllCalls, 1);

      await cubit.searchProducts('cafe');
      expect(cubit.state, isA<ReadTerminalProductSuccess>());
      expect((cubit.state as ReadTerminalProductSuccess).products, hasLength(21));
      expect((cubit.state as ReadTerminalProductSuccess).products.first.id, 'search-0');

      // Simula scroll al final de los resultados de búsqueda.
      await cubit.getNextPagedProducts();

      expect(repo.getAllCalls, 1);
      final current = (cubit.state as ReadTerminalProductSuccess).products;
      expect(current, hasLength(21));
      expect(current.first.id, 'search-0');
    });

    test('restaura el cache y reanuda paginacion al limpiar la busqueda', () async {
      final initialPage = List.generate(
        paginationItems,
        (i) => _buildProduct('init-$i'),
      );
      final secondPage = [_buildProduct('page2-0')];

      repo.onGetAll = (params, _) async {
        if (params.offset == 0) return initialPage;
        return secondPage;
      };
      repo.onSearch = (_, _) async => [_buildProduct('search-0')];

      await cubit.loadProducts();
      await cubit.searchProducts('arroz');
      await cubit.getNextPagedProducts();
      expect(repo.getAllCalls, 1);

      await cubit.searchProducts('');
      expect((cubit.state as ReadTerminalProductSuccess).products, hasLength(paginationItems));

      await cubit.getNextPagedProducts();
      expect(repo.getAllCalls, 2);
      expect(
        (cubit.state as ReadTerminalProductSuccess).products,
        hasLength(paginationItems + 1),
      );
    });

    test('evita llamadas concurrentes de paginacion y no pisa una busqueda iniciada mientras pagina', () async {
      final initialPage = List.generate(
        paginationItems,
        (i) => _buildProduct('init-$i'),
      );
      final page2Completer = Completer<List<ProductInDbInBranch>>();
      final searchResult = [_buildProduct('search-0', name: 'Azucar')];

      repo.onGetAll = (params, _) async {
        if (params.offset == 0) return initialPage;
        return page2Completer.future;
      };
      repo.onSearch = (_, _) async => searchResult;

      await cubit.loadProducts();

      final f1 = cubit.getNextPagedProducts();
      final f2 = cubit.getNextPagedProducts();
      expect(repo.getAllCalls, 2);

      // El usuario empieza a buscar antes de que responda la página 2.
      await cubit.searchProducts('azucar');
      expect((cubit.state as ReadTerminalProductSuccess).products.first.id, 'search-0');

      page2Completer.complete([_buildProduct('page2-0')]);
      await Future.wait([f1, f2]);

      // La respuesta tardía de paginación no debe sobrescribir la búsqueda activa.
      final products = (cubit.state as ReadTerminalProductSuccess).products;
      expect(products, hasLength(1));
      expect(products.first.id, 'search-0');
    });

    test('descarta resultados obsoletos de busquedas anteriores', () async {
      final initialPage = [_buildProduct('init-0')];
      final firstSearchCompleter = Completer<List<ProductInDbInBranch>>();

      repo.onGetAll = (_, _) async => initialPage;
      repo.onSearch = (keyword, _) {
        if (keyword == 'a') return firstSearchCompleter.future;
        return Future.value([_buildProduct('ab-0')]);
      };

      await cubit.loadProducts();

      final firstFuture = cubit.searchProducts('a');
      final secondFuture = cubit.searchProducts('ab');

      await secondFuture;
      firstSearchCompleter.complete([_buildProduct('a-0')]);
      await firstFuture;

      final products = (cubit.state as ReadTerminalProductSuccess).products;
      expect(products, hasLength(1));
      expect(products.first.id, 'ab-0');
    });

    test(
      'envia onlyRootProducts e includeChildren en true cuando useProductVariantsProvider es true',
      () async {
        final variantsCubit = ReadTerminalProductCubit(
          productsRepository: repo,
          branchId: 'branch-1',
          useProductVariantsProvider: () => true,
        );
        addTearDown(variantsCubit.close);

        final firstPage = List.generate(
          paginationItems,
          (i) => _buildProduct('var-$i'),
        );
        repo.onGetAll = (params, _) async {
          if (params.offset == 0) return firstPage;
          return [_buildProduct('var-next')];
        };
        repo.onSearch = (_, _) async => [_buildProduct('var-search')];

        await variantsCubit.loadProducts();
        await variantsCubit.getNextPagedProducts();
        await variantsCubit.searchProducts('camisa');

        expect(repo.capturedQueryParams, hasLength(2));
        for (final params in repo.capturedQueryParams) {
          expect(params.onlyRootProducts, isTrue);
          expect(params.includeChildren, isTrue);
        }

        expect(repo.capturedSearchVariantFlags, hasLength(1));
        expect(repo.capturedSearchVariantFlags.first.onlyRootProducts, isTrue);
        expect(repo.capturedSearchVariantFlags.first.includeChildren, isTrue);
      },
    );
  });
}
