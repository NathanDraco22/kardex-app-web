import 'package:kardex_business/src/services/exceptions/http_exceptions.dart';
import 'package:kardex_business/src/services/http_service.dart';
import 'package:kardex_business/src/tools/constant.dart';
import 'package:kardex_business/src/tools/http_tool.dart';

class ProductsDataSource with HttpService {
  ProductsDataSource._();
  static final ProductsDataSource instance = ProductsDataSource._();
  factory ProductsDataSource() {
    return instance;
  }

  final _endpoint = "/products";

  Future<Map<String, dynamic>> createProduct(Map<String, dynamic> product) async {
    final uri = HttpTools.generateUri(_endpoint);
    final headers = HttpTools.generateAuthHeaders();
    final res = await postQuery(uri, product, headers: headers);
    return res;
  }

  Future<Map<String, dynamic>> createProductWithData(Map<String, dynamic> data) async {
    final uri = HttpTools.generateUri("$_endpoint/create-product-with-data");
    final headers = HttpTools.generateAuthHeaders();
    final res = await postQuery(uri, data, headers: headers);
    return res;
  }

  Future<Map<String, dynamic>> createProductWithVariants(
    Map<String, dynamic> data,
  ) async {
    final uri = HttpTools.generateUri("$_endpoint/with-variants");
    final headers = HttpTools.generateAuthHeaders();
    final res = await postQuery(uri, data, headers: headers);
    return res;
  }

  Future<Map<String, dynamic>> getProductVariants(
    String parentId, {
    String? branchId,
  }) async {
    final queryParameters = <String, String>{
      if (branchId != null && branchId.isNotEmpty) "branchId": branchId,
    };
    final uri = HttpTools.generateUri(
      "$_endpoint/$parentId/variants",
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
    final headers = HttpTools.generateAuthHeaders();
    final res = await getQuery(uri, headers: headers);
    return res;
  }

  Future<Map<String, dynamic>> addVariantsToParent(
    String parentId,
    Map<String, dynamic> data,
  ) async {
    final uri = HttpTools.generateUri("$_endpoint/$parentId/variants");
    final headers = HttpTools.generateAuthHeaders();
    final res = await postQuery(uri, data, headers: headers);
    return res;
  }

  Future<Map<String, dynamic>> bulkUpdateVariantPrices(
    String parentId,
    Map<String, dynamic> data,
  ) async {
    final uri = HttpTools.generateUri(
      "$_endpoint/$parentId/variants/bulk-prices",
    );
    final headers = HttpTools.generateAuthHeaders();
    final res = await patchQuery(uri, body: data, headers: headers);
    return res;
  }

  Future<Map<String, dynamic>?> getProductInBranchByExactCode(
    String branchId,
    String code,
  ) async {
    final encodedCode = Uri.encodeComponent(code.trim());
    final uri = HttpTools.generateUri(
      "$_endpoint/branch/$branchId/by-code/$encodedCode",
    );
    final headers = HttpTools.generateAuthHeaders();
    try {
      final res = await getQuery(uri, headers: headers);
      return res;
    } on BadRequestException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getAllProducts() async {
    final uri = HttpTools.generateUri(_endpoint);
    final headers = HttpTools.generateAuthHeaders();
    final res = await getQuery(uri, headers: headers);
    return res;
  }

  Future<Map<String, dynamic>> getPaginatedProducts(
    int offset, {
    String? branchId,
    String? productType,
    bool? onlyInventory,
    bool onlyRootProducts = false,
    bool excludeVariantParents = false,
    String? parentId,
  }) async {
    final uri = HttpTools.generateUri(
      "$_endpoint/paginated",
      queryParameters: {
        "offset": offset.toString(),
        "limit": paginationItems.toString(),
        "branchId": ?branchId,
        "productType": ?productType,
        if (onlyInventory != null) "onlyInventory": onlyInventory.toString(),
        if (onlyRootProducts) "onlyRootProducts": "true",
        if (excludeVariantParents) "excludeVariantParents": "true",
        if (parentId != null && parentId.isNotEmpty) "parentId": parentId,
      },
    );
    final headers = HttpTools.generateAuthHeaders();
    final res = await getQuery(uri, headers: headers);
    return res;
  }

  Future<Map<String, dynamic>?> getProductById(String productId) async {
    final uri = HttpTools.generateUri("$_endpoint/$productId");
    final headers = HttpTools.generateAuthHeaders();
    final res = await getQuery(uri, headers: headers);
    return res;
  }

  Future<Map<String, dynamic>> searchProductByKeyword(
    String keyword, {
    String? branchId,
    String? productType,
    bool? onlyInventory,
    bool onlyRootProducts = false,
    bool excludeVariantParents = false,
    String? parentId,
  }) async {
    final queryParameters = <String, String>{
      "branchId": ?branchId,
      "productType": ?productType,
      if (onlyInventory != null) "onlyInventory": onlyInventory.toString(),
      if (onlyRootProducts) "onlyRootProducts": "true",
      if (excludeVariantParents) "excludeVariantParents": "true",
      if (parentId != null && parentId.isNotEmpty) "parentId": parentId,
    };
    final uri = HttpTools.generateUri(
      "$_endpoint/search/$keyword",
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
    final headers = HttpTools.generateAuthHeaders();
    final res = await getQuery(uri, headers: headers);
    return res;
  }

  Future<Map<String, dynamic>> searchProductInBranch(
    String textQuery,
    String branchId, {
    String? productType,
    bool? onlyInventory,
    bool onlyRootProducts = false,
    bool excludeVariantParents = false,
    String? parentId,
    bool includeChildren = false,
  }) async {
    final queryParameters = <String, String>{
      "productType": ?productType,
      if (onlyInventory != null) "onlyInventory": onlyInventory.toString(),
      if (onlyRootProducts) "onlyRootProducts": "true",
      if (excludeVariantParents) "excludeVariantParents": "true",
      if (parentId != null && parentId.isNotEmpty) "parentId": parentId,
      if (includeChildren) "includeChildren": "true",
    };
    final uri = HttpTools.generateUri(
      "$_endpoint/branch/$branchId/search/$textQuery",
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
    final headers = HttpTools.generateAuthHeaders();
    final res = await getQuery(uri, headers: headers);
    return res;
  }

  Future<Map<String, dynamic>> getAllProductInBranch(
    Map<String, String> queryParams,
    String branchId,
  ) async {
    final uri = HttpTools.generateUri("$_endpoint/branch/$branchId", queryParameters: queryParams);
    final headers = HttpTools.generateAuthHeaders();
    final res = await getQuery(uri, headers: headers);
    return res;
  }

  Future<Map<String, dynamic>> getProductInBranchById(
    String productId,
    String branchId, {
    bool includeChildren = false,
  }) async {
    final uri = HttpTools.generateUri(
      "$_endpoint/$productId/branch/$branchId",
      queryParameters: includeChildren ? const {"includeChildren": "true"} : null,
    );
    final headers = HttpTools.generateAuthHeaders();
    final res = await getQuery(uri, headers: headers);
    return res;
  }

  Future<Map<String, dynamic>?> updateProductById(
    String productId,
    Map<String, dynamic> product,
  ) async {
    final uri = HttpTools.generateUri("$_endpoint/$productId");
    final headers = HttpTools.generateAuthHeaders();
    final res = await patchQuery(uri, body: product, headers: headers);
    return res;
  }

  Future<Map<String, dynamic>?> deleteProductById(String productId) async {
    final uri = HttpTools.generateUri("$_endpoint/$productId");
    final headers = HttpTools.generateAuthHeaders();
    final res = await deleteQuery(uri, headers: headers);
    return res;
  }

  Future<Map<String, dynamic>> getProductsInBranchByIds(
    String branchId,
    Map<String, dynamic> body,
  ) async {
    final uri = HttpTools.generateUri("$_endpoint/branch/$branchId/by-ids");
    final headers = HttpTools.generateAuthHeaders();
    final res = await postQuery(uri, body, headers: headers);
    return res;
  }
}

