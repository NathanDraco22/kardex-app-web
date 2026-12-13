import 'package:kardex_business/src/data/data.dart';
import 'package:kardex_business/src/domain/models/product/product_model.dart';
import 'package:kardex_business/src/domain/models/product/product_type.dart';
import 'package:kardex_business/src/domain/query_params/product_query_params.dart';
import 'package:kardex_business/src/domain/responses/list_responses.dart';

class ProductsRepository {
  final ProductsDataSource productsDataSource;

  ProductsRepository(this.productsDataSource);

  Future<ProductInDb> createProduct(CreateProduct createProduct) async {
    final result = await productsDataSource.createProduct(createProduct.toJson());
    final newProduct = ProductInDb.fromJson(result);
    return newProduct;
  }

  Future<ProductInDbInBranch> createProductWithData(CreateProductWithData data) async {
    final result = await productsDataSource.createProductWithData(data.toJson());
    return ProductInDbInBranch.fromJson(result);
  }

  Future<ProductInDbInBranch> createProductWithVariants(
    CreateProductWithVariantsRequest request,
  ) async {
    final result = await productsDataSource.createProductWithVariants(
      request.toJson(),
    );
    return ProductInDbInBranch.fromJson(result);
  }

  Future<List<ProductInDbInBranch>> getProductVariants(
    String parentId, {
    String? branchId,
  }) async {
    final results = await productsDataSource.getProductVariants(
      parentId,
      branchId: branchId,
    );
    final response = ListResponse<ProductInDbInBranch>.fromJson(
      results,
      ProductInDbInBranch.fromJson,
    );
    return response.data;
  }

  Future<ProductInDbInBranch> addVariantsToParent(
    String parentId,
    AddVariantsToParentRequest request,
  ) async {
    final result = await productsDataSource.addVariantsToParent(
      parentId,
      request.toJson(),
    );
    return ProductInDbInBranch.fromJson(result);
  }

  Future<List<ProductInDbInBranch>> bulkUpdateVariantPrices(
    String parentId,
    BulkUpdateVariantPricesRequest request,
  ) async {
    final results = await productsDataSource.bulkUpdateVariantPrices(
      parentId,
      request.toJson(),
    );
    final response = ListResponse<ProductInDbInBranch>.fromJson(
      results,
      ProductInDbInBranch.fromJson,
    );
    return response.data;
  }

  Future<ProductInDbInBranch?> getProductInBranchByExactCode(
    String branchId,
    String code,
  ) async {
    final normalized = code.trim();
    if (normalized.isEmpty) return null;
    final result = await productsDataSource.getProductInBranchByExactCode(
      branchId,
      normalized,
    );
    if (result == null) return null;
    return ProductInDbInBranch.fromJson(result);
  }

  Future<List<ProductInDb>> getPaginatedProducts(
    int offset, {
    String? branchId,
    ProductType? productType,
    bool? onlyInventory,
    bool onlyRootProducts = false,
    bool excludeVariantParents = false,
    String? parentId,
  }) async {
    final results = await productsDataSource.getPaginatedProducts(
      offset,
      branchId: branchId,
      productType: productType?.apiValue,
      onlyInventory: onlyInventory,
      onlyRootProducts: onlyRootProducts,
      excludeVariantParents: excludeVariantParents,
      parentId: parentId,
    );
    final response = ListResponse.fromJson(results, ProductInDb.fromJson);
    return response.data;
  }

  Future<ProductInDb?> getProductById(String productId) async {
    final result = await productsDataSource.getProductById(productId);
    if (result == null) return null;
    return ProductInDb.fromJson(result);
  }

  Future<List<ProductInDb>> searchProductByKeyword(
    String keyword, {
    String? branchId,
    ProductType? productType,
    bool? onlyInventory,
    bool onlyRootProducts = false,
    bool excludeVariantParents = false,
    String? parentId,
  }) async {
    final result = await productsDataSource.searchProductByKeyword(
      keyword.trim(),
      branchId: branchId,
      productType: productType?.apiValue,
      onlyInventory: onlyInventory,
      onlyRootProducts: onlyRootProducts,
      excludeVariantParents: excludeVariantParents,
      parentId: parentId,
    );
    final response = ListResponse<ProductInDb>.fromJson(
      result,
      ProductInDb.fromJson,
    );
    return response.data;
  }

  Future<List<ProductInDbInBranch>> getAllProductsInBranch(ProductQueryParams queryParams, String branchId) async {
    final results = await productsDataSource.getAllProductInBranch(queryParams.toQueryParameters(), branchId);
    final response = ListResponse<ProductInDbInBranch>.fromJson(
      results,
      ProductInDbInBranch.fromJson,
    );
    return response.data;
  }

  Future<ProductInDbInBranch> getProductInBranchById(
    String productId,
    String branchId, {
    bool includeChildren = false,
  }) async {
    final result = await productsDataSource.getProductInBranchById(
      productId,
      branchId,
      includeChildren: includeChildren,
    );
    return ProductInDbInBranch.fromJson(result);
  }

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
    final result = await productsDataSource.searchProductInBranch(
      keyword.trim(),
      branchId,
      productType: productType?.apiValue,
      onlyInventory: onlyInventory,
      onlyRootProducts: onlyRootProducts,
      excludeVariantParents: excludeVariantParents,
      parentId: parentId,
      includeChildren: includeChildren,
    );
    final response = ListResponse<ProductInDbInBranch>.fromJson(
      result,
      ProductInDbInBranch.fromJson,
    );
    return response.data;
  }

  Future<ProductInDb?> updateProductById(
    String productId,
    UpdateProduct product,
  ) async {
    final result = await productsDataSource.updateProductById(
      productId,
      product.toJson(),
    );
    if (result == null) return null;

    final updatedProduct = ProductInDb.fromJson(result);

    return updatedProduct;
  }

  Future<ProductInDb?> deleteProductById(String productId) async {
    final result = await productsDataSource.deleteProductById(productId);
    if (result == null) return null;

    final deletedProduct = ProductInDb.fromJson(result);
    return deletedProduct;
  }

  Future<List<ProductInDbInBranch>> getProductsInBranchByIds({
    required String branchId,
    required GetProductsInBranchRequest request,
  }) async {
    final results = await productsDataSource.getProductsInBranchByIds(
      branchId,
      request.toJson(),
    );
    final response = ListResponse<ProductInDbInBranch>.fromJson(
      results,
      ProductInDbInBranch.fromJson,
    );
    return response.data;
  }
}

