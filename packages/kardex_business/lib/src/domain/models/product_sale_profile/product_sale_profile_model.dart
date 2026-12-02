import 'inventory_model.dart';

class Discount {
  String name;
  int percentValue;
  bool autoApply;
  bool isActive;

  Discount({
    required this.name,
    required this.percentValue,
    this.autoApply = false,
    required this.isActive,
  });

  factory Discount.defaultDiscount() => Discount(
    name: '',
    percentValue: 0,
    isActive: true,
  );

  factory Discount.fromJson(Map<String, dynamic> json) {
    return Discount(
      name: json['name'] as String,
      percentValue: json['percentValue'] as int,
      autoApply: json['autoApply'] as bool? ?? false,
      isActive: json['isActive'] as bool,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'percentValue': percentValue,
      'autoApply': autoApply,
      'isActive': isActive,
    };
  }
}

// Clase base para el perfil de venta de producto
class BaseProductSaleProfile {
  final String branchId;
  final String productId;
  int salePrice;
  int salePrice2;
  int salePrice3;
  int salePrice4;
  int salePrice5;
  int salePrice6;
  final List<Discount> discounts;

  BaseProductSaleProfile({
    required this.branchId,
    required this.productId,
    required this.salePrice,
    required this.salePrice2,
    required this.salePrice3,
    required this.salePrice4,
    this.salePrice5 = 0,
    this.salePrice6 = 0,
    this.discounts = const [],
  });

  factory BaseProductSaleProfile.fromJson(Map<String, dynamic> json) {
    return BaseProductSaleProfile(
      branchId: json['branchId'] as String,
      productId: json['productId'] as String,
      salePrice: json['salePrice'] as int,
      salePrice2: json['salePrice2'] as int? ?? 0,
      salePrice3: json['salePrice3'] as int? ?? 0,
      salePrice4: json['salePrice4'] as int? ?? 0,
      salePrice5: json['salePrice5'] as int? ?? 0,
      salePrice6: json['salePrice6'] as int? ?? 0,
      discounts:
          (json['discounts'] as List<dynamic>?)?.map((e) => Discount.fromJson(e as Map<String, dynamic>)).toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'branchId': branchId,
      'productId': productId,
      'salePrice': salePrice,
      'salePrice2': salePrice2,
      'salePrice3': salePrice3,
      'salePrice4': salePrice4,
      'salePrice5': salePrice5,
      'salePrice6': salePrice6,
      'discounts': discounts.map((e) => e.toJson()).toList(),
    };
  }
}

// Modelo para crear
class CreateProductSaleProfile extends BaseProductSaleProfile {
  CreateProductSaleProfile({
    required super.branchId,
    required super.productId,
    required super.salePrice,
    required super.salePrice2,
    required super.salePrice3,
    required super.salePrice4,
    super.salePrice5 = 0,
    super.salePrice6 = 0,
    super.discounts,
  });

  factory CreateProductSaleProfile.fromJson(Map<String, dynamic> json) {
    return CreateProductSaleProfile(
      branchId: json['branchId'] as String,
      productId: json['productId'] as String,
      salePrice: json['salePrice'] as int,
      salePrice2: json['salePrice2'] as int? ?? 0,
      salePrice3: json['salePrice3'] as int? ?? 0,
      salePrice4: json['salePrice4'] as int? ?? 0,
      salePrice5: json['salePrice5'] as int? ?? 0,
      salePrice6: json['salePrice6'] as int? ?? 0,
      discounts:
          (json['discounts'] as List<dynamic>?)?.map((e) => Discount.fromJson(e as Map<String, dynamic>)).toList() ??
          [],
    );
  }
}

// Modelo para actualizar
class UpdateProductSaleProfile {
  final int? salePrice;
  final int? salePrice2;
  final int? salePrice3;
  final int? salePrice4;
  final int? salePrice5;
  final int? salePrice6;
  final List<Discount>? discounts;

  UpdateProductSaleProfile({
    this.salePrice,
    this.salePrice2,
    this.salePrice3,
    this.salePrice4,
    this.salePrice5,
    this.salePrice6,
    this.discounts,
  });

  factory UpdateProductSaleProfile.fromJson(Map<String, dynamic> json) {
    return UpdateProductSaleProfile(
      salePrice: json['salePrice'] as int?,
      salePrice2: json['salePrice2'] as int?,
      salePrice3: json['salePrice3'] as int?,
      salePrice4: json['salePrice4'] as int?,
      salePrice5: json['salePrice5'] as int?,
      salePrice6: json['salePrice6'] as int?,
      discounts: (json['discounts'] as List<dynamic>?)
          ?.map((e) => Discount.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    final data = {
      'salePrice': salePrice,
      'salePrice2': salePrice2,
      'salePrice3': salePrice3,
      'salePrice4': salePrice4,
      'salePrice5': salePrice5,
      'salePrice6': salePrice6,
      'discounts': discounts?.map((e) => e.toJson()).toList(),
    };
    data.removeWhere((key, value) => value == null);
    return data;
  }
}

// Modelo en DB (simple)
class ProductSaleProfileInDb extends BaseProductSaleProfile {
  final DateTime? updatedAt;

  ProductSaleProfileInDb({
    required super.branchId,
    required super.productId,
    required super.salePrice,
    required super.salePrice2,
    required super.salePrice3,
    required super.salePrice4,
    super.salePrice5 = 0,
    super.salePrice6 = 0,
    super.discounts,
    this.updatedAt,
  });

  factory ProductSaleProfileInDb.fromJson(Map<String, dynamic> json) {
    return ProductSaleProfileInDb(
      branchId: json['branchId'] as String,
      productId: json['productId'] as String,
      salePrice: json['salePrice'] as int,
      salePrice2: json['salePrice2'] as int? ?? 0,
      salePrice3: json['salePrice3'] as int? ?? 0,
      salePrice4: json['salePrice4'] as int? ?? 0,
      salePrice5: json['salePrice5'] as int? ?? 0,
      salePrice6: json['salePrice6'] as int? ?? 0,
      discounts:
          (json['discounts'] as List<dynamic>?)?.map((e) => Discount.fromJson(e as Map<String, dynamic>)).toList() ??
          [],
      updatedAt: json['updatedAt'] != null ? DateTime.fromMillisecondsSinceEpoch(json['updatedAt'] as int) : null,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    final data = super.toJson();
    data['updatedAt'] = updatedAt?.millisecondsSinceEpoch;
    return data;
  }
}

// Modelo en DB (con detalles de producto y cuenta)
// NOTA: Los modelos InventoryProduct y ProductAccount se asumen ya definidos.
class ProductSaleProfileInDbWithProduct extends BaseProductSaleProfile {
  final DateTime? updatedAt;
  final InventoryProduct product;
  final ProductAccount account;

  ProductSaleProfileInDbWithProduct({
    required super.branchId,
    required super.productId,
    required super.salePrice,
    required super.salePrice2,
    required super.salePrice3,
    required super.salePrice4,
    super.salePrice5 = 0,
    super.salePrice6 = 0,
    super.discounts,
    this.updatedAt,
    required this.product,
    required this.account,
  });

  factory ProductSaleProfileInDbWithProduct.fromJson(Map<String, dynamic> json) {
    return ProductSaleProfileInDbWithProduct(
      branchId: json['branchId'] as String,
      productId: json['productId'] as String,
      salePrice: json['salePrice'] as int,
      salePrice2: json['salePrice2'] as int? ?? 0,
      salePrice3: json['salePrice3'] as int? ?? 0,
      salePrice4: json['salePrice4'] as int? ?? 0,
      salePrice5: json['salePrice5'] as int? ?? 0,
      salePrice6: json['salePrice6'] as int? ?? 0,
      discounts:
          (json['discounts'] as List<dynamic>?)?.map((e) => Discount.fromJson(e as Map<String, dynamic>)).toList() ??
          [],
      updatedAt: json['updatedAt'] != null ? DateTime.fromMillisecondsSinceEpoch(json['updatedAt'] as int) : null,
      product: InventoryProduct.fromJson(json['product'] as Map<String, dynamic>),
      account: ProductAccount.fromJson(json['account'] as Map<String, dynamic>),
    );
  }

  @override
  Map<String, dynamic> toJson() {
    final data = super.toJson();
    data['updatedAt'] = updatedAt?.millisecondsSinceEpoch;
    data['product'] = product.toJson();
    data['account'] = account.toJson();
    return data;
  }

  /// Crea una copia de la instancia actual con los nuevos valores proporcionados
  ProductSaleProfileInDbWithProduct copyWith({
    String? branchId,
    String? productId,
    int? salePrice,
    int? salePrice2,
    int? salePrice3,
    int? salePrice4,
    int? salePrice5,
    int? salePrice6,
    List<Discount>? discounts,
    DateTime? updatedAt,
    InventoryProduct? product,
    ProductAccount? account,
  }) {
    return ProductSaleProfileInDbWithProduct(
      branchId: branchId ?? this.branchId,
      productId: productId ?? this.productId,
      salePrice: salePrice ?? this.salePrice,
      salePrice2: salePrice2 ?? this.salePrice2,
      salePrice3: salePrice3 ?? this.salePrice3,
      salePrice4: salePrice4 ?? this.salePrice4,
      salePrice5: salePrice5 ?? this.salePrice5,
      salePrice6: salePrice6 ?? this.salePrice6,
      discounts: discounts ?? this.discounts,
      updatedAt: updatedAt ?? this.updatedAt,
      product: product ?? this.product,
      account: account ?? this.account,
    );
  }
}
