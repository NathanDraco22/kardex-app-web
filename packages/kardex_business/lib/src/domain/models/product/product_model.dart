import '../common/fiscal_models.dart';
import '../product_account/product_account.dart';
import '../product_sale_profile/product_sale_profile_model.dart';
import 'product_type.dart';

class ExtraUnit {
  final String name;
  final int conversionFactor;

  const ExtraUnit({
    this.name = '',
    this.conversionFactor = 1,
  });

  factory ExtraUnit.fromJson(Map<String, dynamic> json) => ExtraUnit(
        name: json['name'] as String? ?? '',
        conversionFactor: (json['conversionFactor'] as num?)?.toInt() ?? 1,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'conversionFactor': conversionFactor,
      };
}

class PriceCondition {
  final double minQuantity;
  final int priceLevel;

  const PriceCondition({
    required this.minQuantity,
    required this.priceLevel,
  });

  factory PriceCondition.fromJson(Map<String, dynamic> json) => PriceCondition(
        minQuantity: (json['minQuantity'] as num?)?.toDouble() ?? 0.0,
        priceLevel: (json['priceLevel'] as num?)?.toInt() ?? 1,
      );

  Map<String, dynamic> toJson() => {
        'minQuantity': minQuantity,
        'priceLevel': priceLevel,
      };

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PriceCondition &&
        (other.minQuantity - minQuantity).abs() <= 1e-9 &&
        other.priceLevel == priceLevel;
  }

  @override
  int get hashCode => Object.hash(minQuantity, priceLevel);
}

class BaseProduct {
  final String name;
  final String name2;
  final String? description;
  final String code;
  final String altCode;
  final String brandName;
  final String unitName;
  final String? categoryName;
  final List<String> tags;
  final bool hasIva;
  final bool isActive;
  final String image;
  final ProductType productType;
  final String? branchId;
  final List<ExtraUnit> extraUnits;
  final int defaultUnitIndex;
  final int wholesaleUnitIndex;
  final int priceUnitFactor;
  final bool showBasicUnit;
  final bool trackExpirationAndBatchInInvoice;
  final bool trackUniqueIdInSale;
  final List<PriceCondition> priceConditions;
  final ProductTaxCategory taxCategory;
  final double? customTaxRate;
  final Map<String, dynamic> fiscalProps;
  final bool isVariantParent;
  final String? parentId;
  final List<String> variantAxes;
  final Map<String, String> variantAttributes;

  bool get tracksInventory => productType.tracksInventory;
  bool get isService => productType.isService;
  bool get isVariantChild => parentId != null && parentId!.isNotEmpty;
  bool get isSimpleProduct => !isVariantParent && !isVariantChild;

  String get displayCode => code.isEmpty ? "-" : code;

  String get defaultUnitName {
    if (defaultUnitIndex == 0 || extraUnits.isEmpty) return unitName;
    final idx = defaultUnitIndex - 1;
    if (idx >= 0 && idx < extraUnits.length) return extraUnits[idx].name;
    return unitName;
  }

  int get defaultUnitFactor {
    if (defaultUnitIndex == 0 || extraUnits.isEmpty) {
      return 1;
    }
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

  String get priceUnitName {
    if (priceUnitFactor <= 1) return unitName;
    for (final extra in extraUnits) {
      if (extra.conversionFactor == priceUnitFactor) {
        return extra.name;
      }
    }
    return defaultUnitFactor == priceUnitFactor ? defaultUnitName : unitName;
  }

  BaseProduct({
    required this.name,
    this.name2 = "",
    this.description,
    this.code = "",
    this.altCode = "",
    this.image = "",
    this.brandName = "",
    required this.unitName,
    required this.categoryName,
    required this.tags,
    required this.hasIva,
    this.isActive = true,
    this.productType = ProductType.item,
    this.branchId,
    this.extraUnits = const [],
    this.defaultUnitIndex = 0,
    this.wholesaleUnitIndex = 0,
    this.priceUnitFactor = 1,
    this.showBasicUnit = true,
    this.trackExpirationAndBatchInInvoice = false,
    this.trackUniqueIdInSale = false,
    this.priceConditions = const [],
    this.taxCategory = ProductTaxCategory.taxed,
    this.customTaxRate,
    this.fiscalProps = const {},
    this.isVariantParent = false,
    this.parentId,
    this.variantAxes = const [],
    this.variantAttributes = const {},
  });

  factory BaseProduct.fromJson(Map<String, dynamic> json) {
    final rawPriceFactor = (json['priceUnitFactor'] as num?)?.toInt() ?? 1;
    return BaseProduct(
      name: json['name'] as String,
      name2: json['name2'] as String? ?? "",
      description: json['description'] as String?,
      code: json['code'] as String? ?? "",
      altCode: json['altCode'] as String? ?? "",
      brandName: json['brandName'] as String? ?? "",
      unitName: json['unitName'] as String,
      categoryName: json['categoryName'] as String?,
      tags: List<String>.from(json['tags'] as List? ?? const []),
      hasIva: json['hasIva'] as bool? ?? false,
      isActive: json['isActive'] as bool? ?? true,
      image: json['image'] as String? ?? "",
      productType: ProductType.fromJson(json['productType']),
      branchId: json['branchId'] as String?,
      extraUnits: (json['extraUnits'] as List?)
              ?.map((e) => ExtraUnit.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      defaultUnitIndex: (json['defaultUnitIndex'] as num?)?.toInt() ?? 0,
      wholesaleUnitIndex: (json['wholesaleUnitIndex'] as num?)?.toInt() ?? 0,
      priceUnitFactor: rawPriceFactor < 1 ? 1 : rawPriceFactor,
      showBasicUnit: json['showBasicUnit'] as bool? ?? true,
      trackExpirationAndBatchInInvoice:
          json['trackExpirationAndBatchInInvoice'] as bool? ?? false,
      trackUniqueIdInSale: json['trackUniqueIdInSale'] as bool? ?? false,
      priceConditions: (json['priceConditions'] as List?)
              ?.map((e) => PriceCondition.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
      taxCategory: ProductTaxCategory.tryFromApi(json['taxCategory'] as String?),
      customTaxRate: (json['customTaxRate'] as num?)?.toDouble(),
      fiscalProps: json['fiscalProps'] is Map
          ? Map<String, dynamic>.from(json['fiscalProps'] as Map)
          : const {},
      isVariantParent: json['isVariantParent'] as bool? ?? false,
      parentId: json['parentId'] as String?,
      variantAxes: _parseVariantAxes(json['variantAxes']),
      variantAttributes: _parseVariantAttributes(json['variantAttributes']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'name2': name2,
      'description': description,
      'code': code,
      'altCode': altCode,
      'image': image,
      'brandName': brandName,
      'unitName': unitName,
      'categoryName': categoryName,
      'tags': tags,
      'hasIva': hasIva,
      'isActive': isActive,
      'productType': productType.apiValue,
      if (branchId != null) 'branchId': branchId,
      'extraUnits': extraUnits.map((e) => e.toJson()).toList(),
      'defaultUnitIndex': defaultUnitIndex,
      'wholesaleUnitIndex': wholesaleUnitIndex,
      'priceUnitFactor': priceUnitFactor < 1 ? 1 : priceUnitFactor,
      'showBasicUnit': showBasicUnit,
      'trackExpirationAndBatchInInvoice': trackExpirationAndBatchInInvoice,
      'trackUniqueIdInSale': trackUniqueIdInSale,
      'priceConditions': priceConditions.map((e) => e.toJson()).toList(),
      'taxCategory': taxCategory.apiValue,
      if (customTaxRate != null) 'customTaxRate': customTaxRate,
      if (fiscalProps.isNotEmpty) 'fiscalProps': fiscalProps,
      if (isVariantParent) 'isVariantParent': isVariantParent,
      if (parentId != null) 'parentId': parentId,
      if (variantAxes.isNotEmpty) 'variantAxes': variantAxes,
      if (variantAttributes.isNotEmpty) 'variantAttributes': variantAttributes,
    };
  }
}

class CreateProduct extends BaseProduct {
  CreateProduct({
    required super.name,
    super.name2,
    super.description,
    super.code,
    super.altCode,
    super.image,
    super.brandName,
    required super.unitName,
    required super.categoryName,
    required super.tags,
    required super.hasIva,
    super.isActive,
    super.productType,
    super.branchId,
    super.extraUnits,
    super.defaultUnitIndex,
    super.wholesaleUnitIndex,
    super.priceUnitFactor,
    super.showBasicUnit,
    super.trackExpirationAndBatchInInvoice,
    super.trackUniqueIdInSale,
    super.priceConditions,
    super.taxCategory,
    super.customTaxRate,
    super.fiscalProps,
    super.isVariantParent,
    super.parentId,
    super.variantAxes,
    super.variantAttributes,
  });

  factory CreateProduct.fromJson(Map json) {
    final rawPriceFactor = (json['priceUnitFactor'] as num?)?.toInt() ?? 1;
    return CreateProduct(
      name: json['name'] as String,
      name2: json['name2'] as String? ?? "",
      description: json['description'] as String?,
      code: json['code'] as String? ?? "",
      altCode: json['altCode'] as String? ?? "",
      image: json['image'] as String? ?? "",
      brandName: json['brandName'] as String? ?? "",
      unitName: json['unitName'] as String,
      categoryName: json['categoryName'] as String?,
      tags: List<String>.from(json['tags'] as List? ?? const []),
      hasIva: json['hasIva'] as bool? ?? false,
      isActive: json['isActive'] as bool? ?? true,
      productType: ProductType.fromJson(json['productType']),
      branchId: json['branchId'] as String?,
      extraUnits: (json['extraUnits'] as List?)
              ?.map((e) => ExtraUnit.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
      defaultUnitIndex: (json['defaultUnitIndex'] as num?)?.toInt() ?? 0,
      wholesaleUnitIndex: (json['wholesaleUnitIndex'] as num?)?.toInt() ?? 0,
      priceUnitFactor: rawPriceFactor < 1 ? 1 : rawPriceFactor,
      showBasicUnit: json['showBasicUnit'] as bool? ?? true,
      trackExpirationAndBatchInInvoice:
          json['trackExpirationAndBatchInInvoice'] as bool? ?? false,
      trackUniqueIdInSale: json['trackUniqueIdInSale'] as bool? ?? false,
      priceConditions: (json['priceConditions'] as List?)
              ?.map((e) => PriceCondition.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
      taxCategory: ProductTaxCategory.tryFromApi(json['taxCategory'] as String?),
      customTaxRate: (json['customTaxRate'] as num?)?.toDouble(),
      fiscalProps: json['fiscalProps'] is Map
          ? Map<String, dynamic>.from(json['fiscalProps'] as Map)
          : const {},
      isVariantParent: json['isVariantParent'] as bool? ?? false,
      parentId: json['parentId'] as String?,
      variantAxes: _parseVariantAxes(json['variantAxes']),
      variantAttributes: _parseVariantAttributes(json['variantAttributes']),
    );
  }

  CreateProduct copyWithNewImage(String newImageUrl) {
    return CreateProduct(
      name: name,
      name2: name2,
      description: description,
      code: code,
      altCode: altCode,
      image: newImageUrl,
      brandName: brandName,
      unitName: unitName,
      categoryName: categoryName,
      tags: tags,
      hasIva: hasIva,
      isActive: isActive,
      productType: productType,
      branchId: branchId,
      extraUnits: extraUnits,
      defaultUnitIndex: defaultUnitIndex,
      wholesaleUnitIndex: wholesaleUnitIndex,
      priceUnitFactor: priceUnitFactor,
      showBasicUnit: showBasicUnit,
      trackExpirationAndBatchInInvoice: trackExpirationAndBatchInInvoice,
      trackUniqueIdInSale: trackUniqueIdInSale,
      priceConditions: priceConditions,
      taxCategory: taxCategory,
      customTaxRate: customTaxRate,
      fiscalProps: fiscalProps,
      isVariantParent: isVariantParent,
      parentId: parentId,
      variantAxes: variantAxes,
      variantAttributes: variantAttributes,
    );
  }
}

class UpdateProduct {
  final String? name;
  final String? name2;
  final String? description;
  final String? code;
  final String? altCode;
  final String? brandName;
  final String? unitName;
  final String? categoryName;
  final List<String>? tags;
  final bool? hasIva;
  final bool? isActive;
  final String? image;
  final ProductType? productType;
  // Solo se envía al convertir un artículo en servicio/no inventariable.
  final String? branchId;
  final List<ExtraUnit>? extraUnits;
  final int? defaultUnitIndex;
  final int? wholesaleUnitIndex;
  final int? priceUnitFactor;
  final bool? showBasicUnit;
  final bool? trackExpirationAndBatchInInvoice;
  final bool? trackUniqueIdInSale;
  final List<PriceCondition>? priceConditions;
  final ProductTaxCategory? taxCategory;
  final double? customTaxRate;
  final Map<String, dynamic>? fiscalProps;
  final List<String>? variantAxes;
  final Map<String, String>? variantAttributes;

  UpdateProduct({
    this.name,
    this.name2,
    this.description,
    this.code,
    this.altCode,
    this.brandName,
    this.unitName,
    this.categoryName,
    this.tags,
    this.hasIva,
    this.isActive,
    this.image,
    this.productType,
    this.branchId,
    this.extraUnits,
    this.defaultUnitIndex,
    this.wholesaleUnitIndex,
    this.priceUnitFactor,
    this.showBasicUnit,
    this.trackExpirationAndBatchInInvoice,
    this.trackUniqueIdInSale,
    this.priceConditions,
    this.taxCategory,
    this.customTaxRate,
    this.fiscalProps,
    this.variantAxes,
    this.variantAttributes,
  });

  factory UpdateProduct.fromJson(Map json) {
    return UpdateProduct(
      name: json['name'] as String?,
      name2: json['name2'] as String?,
      description: json['description'] as String?,
      code: json['code'] as String?,
      altCode: json['altCode'] as String?,
      brandName: json['brandName'] as String?,
      unitName: json['unitName'] as String?,
      categoryName: json['categoryName'] as String?,
      hasIva: json['hasIva'] as bool?,
      tags: json['tags'] != null ? List<String>.from(json['tags'] as List) : null,
      isActive: json['isActive'] as bool?,
      image: json['image'] as String?,
      productType: json['productType'] != null ? ProductType.fromJson(json['productType']) : null,
      branchId: json['branchId'] as String?,
      extraUnits: json['extraUnits'] != null
          ? (json['extraUnits'] as List)
              .map((e) => ExtraUnit.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList()
          : null,
      defaultUnitIndex: (json['defaultUnitIndex'] as num?)?.toInt(),
      wholesaleUnitIndex: (json['wholesaleUnitIndex'] as num?)?.toInt(),
      priceUnitFactor: (json['priceUnitFactor'] as num?)?.toInt(),
      showBasicUnit: json['showBasicUnit'] as bool?,
      trackExpirationAndBatchInInvoice:
          json['trackExpirationAndBatchInInvoice'] as bool?,
      trackUniqueIdInSale: json['trackUniqueIdInSale'] as bool?,
      priceConditions: json['priceConditions'] != null
          ? (json['priceConditions'] as List)
              .map((e) => PriceCondition.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList()
          : null,
      taxCategory: json['taxCategory'] != null
          ? ProductTaxCategory.tryFromApi(json['taxCategory'] as String?)
          : null,
      customTaxRate: (json['customTaxRate'] as num?)?.toDouble(),
      fiscalProps: json['fiscalProps'] is Map
          ? Map<String, dynamic>.from(json['fiscalProps'] as Map)
          : null,
      variantAxes: json['variantAxes'] is List
          ? _parseVariantAxes(json['variantAxes'])
          : null,
      variantAttributes: json['variantAttributes'] is Map
          ? _parseVariantAttributes(json['variantAttributes'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'name': name,
      'name2': name2,
      'description': description,
      'code': code,
      'altCode': altCode,
      'brandName': brandName,
      'unitName': unitName,
      'categoryName': categoryName,
      'tags': tags,
      'hasIva': hasIva,
      'isActive': isActive,
      'image': image,
      'productType': productType?.apiValue,
      'branchId': branchId,
      'extraUnits': extraUnits?.map((e) => e.toJson()).toList(),
      'defaultUnitIndex': defaultUnitIndex,
      'wholesaleUnitIndex': wholesaleUnitIndex,
      'priceUnitFactor': priceUnitFactor,
      'showBasicUnit': showBasicUnit,
      'trackExpirationAndBatchInInvoice': trackExpirationAndBatchInInvoice,
      'trackUniqueIdInSale': trackUniqueIdInSale,
      'priceConditions': priceConditions?.map((e) => e.toJson()).toList(),
      'taxCategory': taxCategory?.apiValue,
      'customTaxRate': customTaxRate,
      'fiscalProps': fiscalProps,
      'variantAxes': variantAxes,
      'variantAttributes': variantAttributes,
    };
    data.removeWhere((key, value) => value == null);
    return data;
  }
}

class ProductInDb extends BaseProduct {
  final String id;
  final bool isDeleted;
  final DateTime createdAt;
  final DateTime? updatedAt;

  ProductInDb({
    required this.id,
    required super.name,
    super.name2,
    super.description,
    super.code,
    super.altCode,
    super.image,
    super.brandName,
    required super.unitName,
    required super.categoryName,
    required super.tags,
    required super.hasIva,
    super.isActive,
    super.productType,
    super.branchId,
    super.extraUnits,
    super.defaultUnitIndex,
    super.wholesaleUnitIndex,
    super.priceUnitFactor,
    super.showBasicUnit,
    super.trackExpirationAndBatchInInvoice,
    super.trackUniqueIdInSale,
    super.priceConditions,
    super.taxCategory,
    super.customTaxRate,
    super.fiscalProps,
    super.isVariantParent,
    super.parentId,
    super.variantAxes,
    super.variantAttributes,
    this.isDeleted = false,
    required this.createdAt,
    this.updatedAt,
  });

  factory ProductInDb.fromJson(Map<String, dynamic> json) {
    final rawPriceFactor = (json['priceUnitFactor'] as num?)?.toInt() ?? 1;
    return ProductInDb(
      id: json['id'] as String,
      name: json['name'] as String,
      name2: json['name2'] as String? ?? "",
      description: json['description'] as String?,
      code: json['code'] as String? ?? "",
      altCode: json['altCode'] as String? ?? "",
      image: json['image'] as String? ?? "",
      brandName: json['brandName'] as String? ?? "",
      unitName: json['unitName'] as String,
      categoryName: json['categoryName'] as String?,
      tags: List<String>.from(json['tags'] as List? ?? const []),
      hasIva: json['hasIva'] as bool? ?? false,
      isActive: json['isActive'] as bool? ?? true,
      productType: ProductType.fromJson(json['productType']),
      branchId: json['branchId'] as String?,
      extraUnits: (json['extraUnits'] as List?)
              ?.map((e) => ExtraUnit.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      defaultUnitIndex: (json['defaultUnitIndex'] as num?)?.toInt() ?? 0,
      wholesaleUnitIndex: (json['wholesaleUnitIndex'] as num?)?.toInt() ?? 0,
      priceUnitFactor: rawPriceFactor < 1 ? 1 : rawPriceFactor,
      showBasicUnit: json['showBasicUnit'] as bool? ?? true,
      trackExpirationAndBatchInInvoice:
          json['trackExpirationAndBatchInInvoice'] as bool? ?? false,
      trackUniqueIdInSale: json['trackUniqueIdInSale'] as bool? ?? false,
      priceConditions: (json['priceConditions'] as List?)
              ?.map((e) => PriceCondition.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
      taxCategory: ProductTaxCategory.tryFromApi(json['taxCategory'] as String?),
      customTaxRate: (json['customTaxRate'] as num?)?.toDouble(),
      fiscalProps: json['fiscalProps'] is Map
          ? Map<String, dynamic>.from(json['fiscalProps'] as Map)
          : const {},
      isVariantParent: json['isVariantParent'] as bool? ?? false,
      parentId: json['parentId'] as String?,
      variantAxes: _parseVariantAxes(json['variantAxes']),
      variantAttributes: _parseVariantAttributes(json['variantAttributes']),
      isDeleted: json['isDeleted'] as bool? ?? false,
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
      updatedAt: json['updatedAt'] != null ? DateTime.fromMillisecondsSinceEpoch(json['updatedAt'] as int) : null,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    final data = super.toJson();
    data.addAll({
      'id': id,
      'isDeleted': isDeleted,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt?.millisecondsSinceEpoch,
    });
    return data;
  }
}

class ProductInDbInBranch extends ProductInDb {
  final ProductAccountInDb account;
  final ProductSaleProfileInDb saleProfile;
  final List<ProductInDbInBranch> children;

  ProductInDbInBranch({
    required super.id,
    required super.name,
    super.name2,
    super.description,
    super.code,
    super.altCode,
    super.image,
    super.brandName,
    required super.unitName,
    super.categoryName,
    required super.tags,
    required super.hasIva,
    super.isActive,
    super.productType,
    super.branchId,
    super.extraUnits,
    super.defaultUnitIndex,
    super.wholesaleUnitIndex,
    super.priceUnitFactor,
    super.showBasicUnit,
    super.trackExpirationAndBatchInInvoice,
    super.trackUniqueIdInSale,
    super.priceConditions,
    super.taxCategory,
    super.customTaxRate,
    super.fiscalProps,
    super.isVariantParent,
    super.parentId,
    super.variantAxes,
    super.variantAttributes,
    super.isDeleted,
    required super.createdAt,
    super.updatedAt,
    required this.account,
    required this.saleProfile,
    this.children = const [],
  });

  factory ProductInDbInBranch.fromJson(Map<String, dynamic> json) {
    final rawPriceFactor = (json['priceUnitFactor'] as num?)?.toInt() ?? 1;
    return ProductInDbInBranch(
      id: json['id'],
      name: json['name'],
      name2: json['name2'] as String? ?? "",
      description: json['description'],
      code: json['code'] as String? ?? "",
      altCode: json['altCode'] as String? ?? "",
      image: json['image'] ?? "",
      brandName: json['brandName'] as String? ?? "",
      unitName: json['unitName'],
      categoryName: json['categoryName'],
      tags: List<String>.from(json['tags'] ?? const []),
      hasIva: json['hasIva'] ?? false,
      isActive: json['isActive'] ?? true,
      productType: ProductType.fromJson(json['productType']),
      branchId: json['branchId'] as String?,
      extraUnits: (json['extraUnits'] as List?)
              ?.map((e) => ExtraUnit.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
      defaultUnitIndex: (json['defaultUnitIndex'] as num?)?.toInt() ?? 0,
      wholesaleUnitIndex: (json['wholesaleUnitIndex'] as num?)?.toInt() ?? 0,
      priceUnitFactor: rawPriceFactor < 1 ? 1 : rawPriceFactor,
      showBasicUnit: json['showBasicUnit'] as bool? ?? true,
      trackExpirationAndBatchInInvoice:
          json['trackExpirationAndBatchInInvoice'] as bool? ?? false,
      trackUniqueIdInSale: json['trackUniqueIdInSale'] as bool? ?? false,
      priceConditions: (json['priceConditions'] as List?)
              ?.map((e) => PriceCondition.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
      taxCategory: ProductTaxCategory.tryFromApi(json['taxCategory'] as String?),
      customTaxRate: (json['customTaxRate'] as num?)?.toDouble(),
      fiscalProps: json['fiscalProps'] is Map
          ? Map<String, dynamic>.from(json['fiscalProps'] as Map)
          : const {},
      isVariantParent: json['isVariantParent'] as bool? ?? false,
      parentId: json['parentId'] as String?,
      variantAxes: _parseVariantAxes(json['variantAxes']),
      variantAttributes: _parseVariantAttributes(json['variantAttributes']),
      isDeleted: json['isDeleted'] ?? false,
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt']),
      updatedAt: json['updatedAt'] != null ? DateTime.fromMillisecondsSinceEpoch(json['updatedAt']) : null,
      account: ProductAccountInDb.fromJson(json['account']),
      saleProfile: ProductSaleProfileInDb.fromJson(json['saleProfile']),
      children: json['children'] is List
          ? (json['children'] as List)
                .whereType<Map>()
                .map(
                  (e) => ProductInDbInBranch.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList(growable: false)
          : const [],
    );
  }

  @override
  Map<String, dynamic> toJson() {
    final data = super.toJson();
    data['account'] = account.toJson();
    data['saleProfile'] = saleProfile.toJson();
    if (children.isNotEmpty) {
      data['children'] = children.map((e) => e.toJson()).toList();
    }
    return data;
  }

  ProductInDbInBranch copyWith({
    String? id,
    String? name,
    String? name2,
    String? description,
    String? code,
    String? altCode,
    String? image,
    String? brandName,
    String? unitName,
    String? categoryName,
    List<String>? tags,
    bool? hasIva,
    bool? isActive,
    ProductType? productType,
    String? branchId,
    bool? isDeleted,
    DateTime? createdAt,
    DateTime? updatedAt,
    ProductAccountInDb? account,
    ProductSaleProfileInDb? saleProfile,
    List<ExtraUnit>? extraUnits,
    int? defaultUnitIndex,
    int? wholesaleUnitIndex,
    int? priceUnitFactor,
    bool? showBasicUnit,
    bool? trackExpirationAndBatchInInvoice,
    bool? trackUniqueIdInSale,
    List<PriceCondition>? priceConditions,
    ProductTaxCategory? taxCategory,
    double? customTaxRate,
    Map<String, dynamic>? fiscalProps,
    bool? isVariantParent,
    String? parentId,
    List<String>? variantAxes,
    Map<String, String>? variantAttributes,
    List<ProductInDbInBranch>? children,
  }) {
    return ProductInDbInBranch(
      id: id ?? this.id,
      name: name ?? this.name,
      name2: name2 ?? this.name2,
      description: description ?? this.description,
      code: code ?? this.code,
      altCode: altCode ?? this.altCode,
      image: image ?? this.image,
      brandName: brandName ?? this.brandName,
      unitName: unitName ?? this.unitName,
      categoryName: categoryName ?? this.categoryName,
      tags: tags ?? this.tags,
      hasIva: hasIva ?? this.hasIva,
      isActive: isActive ?? this.isActive,
      productType: productType ?? this.productType,
      branchId: branchId ?? this.branchId,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      account: account ?? this.account,
      saleProfile: saleProfile ?? this.saleProfile,
      extraUnits: extraUnits ?? this.extraUnits,
      defaultUnitIndex: defaultUnitIndex ?? this.defaultUnitIndex,
      wholesaleUnitIndex: wholesaleUnitIndex ?? this.wholesaleUnitIndex,
      priceUnitFactor: priceUnitFactor ?? this.priceUnitFactor,
      showBasicUnit: showBasicUnit ?? this.showBasicUnit,
      trackExpirationAndBatchInInvoice:
          trackExpirationAndBatchInInvoice ??
          this.trackExpirationAndBatchInInvoice,
      trackUniqueIdInSale:
          trackUniqueIdInSale ?? this.trackUniqueIdInSale,
      priceConditions: priceConditions ?? this.priceConditions,
      taxCategory: taxCategory ?? this.taxCategory,
      customTaxRate: customTaxRate ?? this.customTaxRate,
      fiscalProps: fiscalProps ?? this.fiscalProps,
      isVariantParent: isVariantParent ?? this.isVariantParent,
      parentId: parentId ?? this.parentId,
      variantAxes: variantAxes ?? this.variantAxes,
      variantAttributes: variantAttributes ?? this.variantAttributes,
      children: children ?? this.children,
    );
  }
}

class GetProductsInBranchRequest {
  final List<String> productIds;

  GetProductsInBranchRequest({
    required this.productIds,
  });

  Map<String, dynamic> toJson() {
    return {
      'productIds': productIds,
    };
  }
}

class InventoryInfo {
  final int quantity;
  final int cost;
  final int price;

  InventoryInfo({
    required this.quantity,
    required this.cost,
    required this.price,
  });

  factory InventoryInfo.fromJson(Map<String, dynamic> json) {
    return InventoryInfo(
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      cost: (json['cost'] as num?)?.toInt() ?? 0,
      price: (json['price'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'quantity': quantity,
        'cost': cost,
        'price': price,
      };
}

class CreateProductWithData {
  final CreateProduct createProduct;
  final String branchId;
  final InventoryInfo inventoryInfo;

  CreateProductWithData({
    required this.createProduct,
    required this.branchId,
    required this.inventoryInfo,
  });

  factory CreateProductWithData.fromJson(Map<String, dynamic> json) {
    return CreateProductWithData(
      createProduct: CreateProduct.fromJson(json['createProduct'] as Map),
      branchId: json['branchId'] as String,
      inventoryInfo: InventoryInfo.fromJson(
        Map<String, dynamic>.from(json['inventoryInfo'] as Map),
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'createProduct': createProduct.toJson(),
        'branchId': branchId,
        'inventoryInfo': inventoryInfo.toJson(),
      };

  CreateProductWithData copyWithNewImage(String newImageUrl) {
    return CreateProductWithData(
      createProduct: createProduct.copyWithNewImage(newImageUrl),
      branchId: branchId,
      inventoryInfo: inventoryInfo,
    );
  }
}

class VariantChildInput {
  final String code;
  final String altCode;
  final Map<String, String> variantAttributes;
  final String image;
  final bool isActive;
  final int initialQuantity;
  final int initialCost;
  final int initialPrice;

  const VariantChildInput({
    this.code = '',
    this.altCode = '',
    required this.variantAttributes,
    this.image = '',
    this.isActive = true,
    this.initialQuantity = 0,
    this.initialCost = 0,
    this.initialPrice = 0,
  });

  Map<String, dynamic> toJson() => {
        'code': code,
        'altCode': altCode,
        'variantAttributes': variantAttributes,
        'image': image,
        'isActive': isActive,
        'initialQuantity': initialQuantity,
        'initialCost': initialCost,
        'initialPrice': initialPrice,
      };
}

class CreateProductWithVariantsRequest {
  final CreateProduct parent;
  final List<VariantChildInput> variants;
  final String? branchId;
  final int? defaultSalePrice1;

  const CreateProductWithVariantsRequest({
    required this.parent,
    required this.variants,
    this.branchId,
    this.defaultSalePrice1,
  });

  Map<String, dynamic> toJson() => {
        'parent': parent.toJson(),
        'variants': variants.map((e) => e.toJson()).toList(),
        if (branchId != null) 'branchId': branchId,
        if (defaultSalePrice1 != null) 'defaultSalePrice1': defaultSalePrice1,
      };
}

class AddVariantsToParentRequest {
  final List<VariantChildInput> variants;
  final String? branchId;
  final String? copyPricesFromSiblingId;

  const AddVariantsToParentRequest({
    required this.variants,
    this.branchId,
    this.copyPricesFromSiblingId,
  });

  Map<String, dynamic> toJson() => {
        'variants': variants.map((e) => e.toJson()).toList(),
        if (branchId != null) 'branchId': branchId,
        if (copyPricesFromSiblingId != null)
          'copyPricesFromSiblingId': copyPricesFromSiblingId,
      };
}

class BulkUpdateVariantPricesRequest {
  final String branchId;
  final int? salePrice1;
  final int? salePrice2;
  final int? salePrice3;
  final int? salePrice4;
  final int? salePrice5;
  final int? salePrice6;
  final List<String>? onlyVariantIds;

  const BulkUpdateVariantPricesRequest({
    required this.branchId,
    this.salePrice1,
    this.salePrice2,
    this.salePrice3,
    this.salePrice4,
    this.salePrice5,
    this.salePrice6,
    this.onlyVariantIds,
  });

  Map<String, dynamic> toJson() => {
        'branchId': branchId,
        if (salePrice1 != null) 'salePrice1': salePrice1,
        if (salePrice2 != null) 'salePrice2': salePrice2,
        if (salePrice3 != null) 'salePrice3': salePrice3,
        if (salePrice4 != null) 'salePrice4': salePrice4,
        if (salePrice5 != null) 'salePrice5': salePrice5,
        if (salePrice6 != null) 'salePrice6': salePrice6,
        if (onlyVariantIds != null) 'onlyVariantIds': onlyVariantIds,
      };
}

List<String> _parseVariantAxes(Object? raw) {
  if (raw is! List) return const [];
  return raw
      .whereType<String>()
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList(growable: false);
}

Map<String, String> _parseVariantAttributes(Object? raw) {
  if (raw is! Map) return const {};
  final result = <String, String>{};
  for (final entry in raw.entries) {
    final key = entry.key?.toString().trim() ?? '';
    final value = entry.value?.toString().trim() ?? '';
    if (key.isNotEmpty && value.isNotEmpty) {
      result[key] = value;
    }
  }
  return Map<String, String>.unmodifiable(result);
}

