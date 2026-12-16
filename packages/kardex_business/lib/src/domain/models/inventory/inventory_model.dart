import 'package:kardex_business/src/tools/unit_conversion_tool.dart';

import '../product/product_model.dart';
import '../product/product_type.dart';

class InventoryProduct {
  final String id;
  final String name;
  final String? description;
  final String? code;
  final String brandName;
  final String unitName;
  final String? categoryName;
  final List<String> tags;
  final bool isActive;
  final ProductType productType;
  final String image;
  final List<ExtraUnit> extraUnits;
  final int defaultUnitIndex;
  final int wholesaleUnitIndex;
  final int priceUnitFactor;
  final bool showBasicUnit;

  InventoryProduct({
    required this.id,
    required this.name,
    this.description,
    this.code,
    this.brandName = "",
    required this.unitName,
    this.categoryName,
    required this.tags,
    this.isActive = true,
    this.productType = ProductType.item,
    this.image = "",
    this.extraUnits = const [],
    this.defaultUnitIndex = 0,
    this.wholesaleUnitIndex = 0,
    this.priceUnitFactor = 1,
    this.showBasicUnit = true,
  });

  String get defaultUnitName {
    if (defaultUnitIndex == 0 || extraUnits.isEmpty) return unitName;
    final idx = defaultUnitIndex - 1;
    if (idx >= 0 && idx < extraUnits.length) return extraUnits[idx].name;
    return unitName;
  }

  int get defaultUnitFactor {
    if (defaultUnitIndex == 0 || extraUnits.isEmpty) return 1;
    final idx = defaultUnitIndex - 1;
    if (idx >= 0 && idx < extraUnits.length) {
      return extraUnits[idx].conversionFactor;
    }
    return 1;
  }

  String get wholesaleUnitName {
    if (wholesaleUnitIndex > 0 && extraUnits.isNotEmpty) {
      final idx = wholesaleUnitIndex - 1;
      if (idx >= 0 &&
          idx < extraUnits.length &&
          extraUnits[idx].conversionFactor > 1 &&
          extraUnits[idx].name.trim().isNotEmpty) {
        return extraUnits[idx].name;
      }
    }
    final canFallbackToDefault =
        defaultUnitFactor > 1 && (priceUnitFactor <= 1 || defaultUnitFactor > priceUnitFactor);
    return canFallbackToDefault ? defaultUnitName : unitName;
  }

  int get wholesaleUnitFactor {
    if (wholesaleUnitIndex > 0 && extraUnits.isNotEmpty) {
      final idx = wholesaleUnitIndex - 1;
      if (idx >= 0 &&
          idx < extraUnits.length &&
          extraUnits[idx].conversionFactor > 1 &&
          extraUnits[idx].name.trim().isNotEmpty) {
        return extraUnits[idx].conversionFactor;
      }
    }
    final canFallbackToDefault =
        defaultUnitFactor > 1 && (priceUnitFactor <= 1 || defaultUnitFactor > priceUnitFactor);
    return canFallbackToDefault ? defaultUnitFactor : 1;
  }

  factory InventoryProduct.fromJson(Map<String, dynamic> json) {
    final rawPriceFactor = (json['priceUnitFactor'] as num?)?.toInt() ?? 1;
    return InventoryProduct(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      code: json['code'] as String?,
      brandName: json['brandName'] as String? ?? "",
      unitName: json['unitName'] as String,
      categoryName: json['categoryName'] as String?,
      tags: List<String>.from(json['tags'] as List? ?? const []),
      isActive: json['isActive'] as bool? ?? true,
      productType: ProductType.fromJson(json['productType']),
      image: json['image'] as String? ?? "",
      extraUnits: json['extraUnits'] != null
          ? (json['extraUnits'] as List).map((e) => ExtraUnit.fromJson(e as Map<String, dynamic>)).toList()
          : const [],
      defaultUnitIndex: json['defaultUnitIndex'] as int? ?? 0,
      wholesaleUnitIndex: json['wholesaleUnitIndex'] as int? ?? 0,
      priceUnitFactor: rawPriceFactor < 1 ? 1 : rawPriceFactor,
      showBasicUnit: json['showBasicUnit'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'code': code,
      'brandName': brandName,
      'unitName': unitName,
      'categoryName': categoryName,
      'tags': tags,
      'isActive': isActive,
      'productType': productType.apiValue,
      'image': image,
      'extraUnits': extraUnits.map((e) => e.toJson()).toList(),
      'defaultUnitIndex': defaultUnitIndex,
      'wholesaleUnitIndex': wholesaleUnitIndex,
      'priceUnitFactor': priceUnitFactor < 1 ? 1 : priceUnitFactor,
      'showBasicUnit': showBasicUnit,
    };
  }
}

// Modelo principal para el registro de inventario
class InventoryInDb {
  final String branchId;
  final InventoryProduct product;
  final int currentStock;
  final int averageCost;
  final int lastCost;
  final DateTime createdAt;
  final DateTime? updatedAt;

  InventoryInDb({
    required this.branchId,
    required this.product,
    required this.currentStock,
    required this.averageCost,
    required this.lastCost,
    required this.createdAt,
    this.updatedAt,
  });

  int get total => UnitConversionTool.calculateLineTotal(
    averageCost,
    currentStock,
    priceUnitFactor: product.priceUnitFactor,
  );

  factory InventoryInDb.fromJson(Map<String, dynamic> json) {
    return InventoryInDb(
      branchId: json['branchId'] as String,
      product: InventoryProduct.fromJson(json['product'] as Map<String, dynamic>),
      currentStock: json['currentStock'] as int,
      averageCost: json['averageCost'] as int,
      lastCost: json['lastCost'] as int,
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
      updatedAt: json['updatedAt'] != null ? DateTime.fromMillisecondsSinceEpoch(json['updatedAt'] as int) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'branchId': branchId,
      'product': product.toJson(),
      'currentStock': currentStock,
      'averageCost': averageCost,
      'lastCost': lastCost,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt?.millisecondsSinceEpoch,
    };
  }
}
