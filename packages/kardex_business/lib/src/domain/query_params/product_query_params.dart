import 'package:kardex_business/src/domain/models/product/product_type.dart';

class ProductQueryParams {
  final int offset;
  final int limit;
  final String? branchId;
  final ProductType? productType;
  final bool? onlyInventory;
  final bool onlyRootProducts;
  final bool excludeVariantParents;
  final String? parentId;
  final bool includeChildren;

  ProductQueryParams({
    required this.offset,
    required this.limit,
    this.branchId,
    this.productType,
    this.onlyInventory,
    this.onlyRootProducts = false,
    this.excludeVariantParents = false,
    this.parentId,
    this.includeChildren = false,
  });

  Map<String, String> toQueryParameters() {
    return {
      "offset": offset.toString(),
      "limit": limit.toString(),
      "branchId": ?branchId,
      if (productType != null) "productType": productType!.apiValue,
      if (onlyInventory != null) "onlyInventory": onlyInventory.toString(),
      if (onlyRootProducts) "onlyRootProducts": "true",
      if (excludeVariantParents) "excludeVariantParents": "true",
      if (parentId != null && parentId!.isNotEmpty) "parentId": parentId!,
      if (includeChildren) "includeChildren": "true",
    };
  }
}
