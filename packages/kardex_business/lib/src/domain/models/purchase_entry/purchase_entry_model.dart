import 'package:kardex_business/src/domain/models/common/user_info.dart';

/// Forma de pago de una entrada por compra.
enum PurchasePaymentType {
  cash,
  credit;

  static PurchasePaymentType fromApi(String? value) {
    return switch (value) {
      'credit' => PurchasePaymentType.credit,
      _ => PurchasePaymentType.cash,
    };
  }
}

/// Tipo de descuento aplicado a una línea de compra.
enum PurchaseDiscountType {
  none,
  percentage,
  amount;

  static PurchaseDiscountType fromApi(String? value) {
    return switch (value) {
      'percentage' => PurchaseDiscountType.percentage,
      'amount' => PurchaseDiscountType.amount,
      _ => PurchaseDiscountType.none,
    };
  }
}

/// Estado del flujo de revisión de una compra.
enum PurchaseEntryStatus {
  pending,
  approved,
  cancelled;

  static PurchaseEntryStatus fromApi(String? value) {
    return switch (value) {
      'approved' => PurchaseEntryStatus.approved,
      'cancelled' => PurchaseEntryStatus.cancelled,
      _ => PurchaseEntryStatus.pending,
    };
  }

  String get label => switch (this) {
        PurchaseEntryStatus.pending => 'Pendiente',
        PurchaseEntryStatus.approved => 'Aprobada',
        PurchaseEntryStatus.cancelled => 'Cancelada',
      };
}

/// Línea persistida de una entrada por compra.
///
/// Cantidades en unidades base, `cost` en centavos por unidad de precio y
/// costos efectivos en centavos.
class PurchaseEntryItem {
  final String productId;
  final String productName;
  final String? code;
  final String? brandName;
  final String? imageUrl;
  final String? unitName;
  final String? baseUnitName;
  final String? priceUnitName;
  final int conversionFactor;
  final int priceUnitFactor;
  final String? standardUnitName;
  final int? standardUnitFactor;
  final int quantity;
  final int bonusQuantity;
  final int totalQuantity;
  final int cost;
  final double? costDecimal;
  final PurchaseDiscountType discountType;
  final int discountValue;
  final int grossSubtotal;
  final int discountAmount;
  final int netLineTotal;
  final bool applyTax;
  final int taxAmount;
  final int finalLineTotal;
  final int effectiveBaseUnitCost;
  final int effectivePriceUnitCost;
  final int selectedPriceLevel;
  final int previousSalePrice;
  final int? updatedSalePrice;
  final int? expirationDate;

  const PurchaseEntryItem({
    required this.productId,
    required this.productName,
    this.code,
    this.brandName,
    this.imageUrl,
    this.unitName,
    this.baseUnitName,
    this.priceUnitName,
    this.conversionFactor = 1,
    this.priceUnitFactor = 1,
    this.standardUnitName,
    this.standardUnitFactor,
    this.quantity = 0,
    this.bonusQuantity = 0,
    this.totalQuantity = 0,
    this.cost = 0,
    this.costDecimal,
    this.discountType = PurchaseDiscountType.none,
    this.discountValue = 0,
    this.grossSubtotal = 0,
    this.discountAmount = 0,
    this.netLineTotal = 0,
    this.applyTax = false,
    this.taxAmount = 0,
    this.finalLineTotal = 0,
    this.effectiveBaseUnitCost = 0,
    this.effectivePriceUnitCost = 0,
    this.selectedPriceLevel = 1,
    this.previousSalePrice = 0,
    this.updatedSalePrice,
    this.expirationDate,
  });

  factory PurchaseEntryItem.fromJson(Map<String, dynamic> json) {
    return PurchaseEntryItem(
      productId: json['productId'] as String? ?? '',
      productName: json['productName'] as String? ?? '',
      code: json['code'] as String?,
      brandName: json['brandName'] as String?,
      imageUrl: json['imageUrl'] as String?,
      unitName: json['unitName'] as String?,
      baseUnitName: json['baseUnitName'] as String?,
      priceUnitName: json['priceUnitName'] as String?,
      conversionFactor: _safeFactor(json['conversionFactor']),
      priceUnitFactor: _safeFactor(json['priceUnitFactor']),
      standardUnitName: json['standardUnitName'] as String?,
      standardUnitFactor: (json['standardUnitFactor'] as num?)?.toInt(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      bonusQuantity: (json['bonusQuantity'] as num?)?.toInt() ?? 0,
      totalQuantity: (json['totalQuantity'] as num?)?.toInt() ?? 0,
      cost: (json['cost'] as num?)?.toInt() ?? 0,
      costDecimal: (json['costDecimal'] as num?)?.toDouble(),
      discountType: PurchaseDiscountType.fromApi(
        json['discountType'] as String?,
      ),
      discountValue: (json['discountValue'] as num?)?.toInt() ?? 0,
      grossSubtotal: (json['grossSubtotal'] as num?)?.toInt() ?? 0,
      discountAmount: (json['discountAmount'] as num?)?.toInt() ?? 0,
      netLineTotal: (json['netLineTotal'] as num?)?.toInt() ?? 0,
      applyTax: json['applyTax'] as bool? ?? false,
      taxAmount: (json['taxAmount'] as num?)?.toInt() ?? 0,
      finalLineTotal: (json['finalLineTotal'] as num?)?.toInt() ?? 0,
      effectiveBaseUnitCost:
          (json['effectiveBaseUnitCost'] as num?)?.toInt() ?? 0,
      effectivePriceUnitCost:
          (json['effectivePriceUnitCost'] as num?)?.toInt() ?? 0,
      selectedPriceLevel: (json['selectedPriceLevel'] as num?)?.toInt() ?? 1,
      previousSalePrice: (json['previousSalePrice'] as num?)?.toInt() ?? 0,
      updatedSalePrice: (json['updatedSalePrice'] as num?)?.toInt(),
      expirationDate: (json['expirationDate'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'productName': productName,
      'code': code,
      'brandName': brandName,
      'imageUrl': imageUrl,
      'unitName': unitName,
      'baseUnitName': baseUnitName,
      'priceUnitName': priceUnitName,
      'conversionFactor': conversionFactor,
      'priceUnitFactor': priceUnitFactor,
      'standardUnitName': standardUnitName,
      'standardUnitFactor': standardUnitFactor,
      'quantity': quantity,
      'bonusQuantity': bonusQuantity,
      'totalQuantity': totalQuantity,
      'cost': cost,
      'costDecimal': costDecimal,
      'discountType': discountType.name,
      'discountValue': discountValue,
      'grossSubtotal': grossSubtotal,
      'discountAmount': discountAmount,
      'netLineTotal': netLineTotal,
      'applyTax': applyTax,
      'taxAmount': taxAmount,
      'finalLineTotal': finalLineTotal,
      'effectiveBaseUnitCost': effectiveBaseUnitCost,
      'effectivePriceUnitCost': effectivePriceUnitCost,
      'selectedPriceLevel': selectedPriceLevel,
      'previousSalePrice': previousSalePrice,
      'updatedSalePrice': updatedSalePrice,
      'expirationDate': expirationDate,
    };
  }

  PurchaseEntryItem copyWith({
    String? productId,
    String? productName,
    String? code,
    String? brandName,
    String? imageUrl,
    String? unitName,
    String? baseUnitName,
    String? priceUnitName,
    int? conversionFactor,
    int? priceUnitFactor,
    String? standardUnitName,
    int? standardUnitFactor,
    int? quantity,
    int? bonusQuantity,
    int? totalQuantity,
    int? cost,
    double? costDecimal,
    PurchaseDiscountType? discountType,
    int? discountValue,
    int? grossSubtotal,
    int? discountAmount,
    int? netLineTotal,
    bool? applyTax,
    int? taxAmount,
    int? finalLineTotal,
    int? effectiveBaseUnitCost,
    int? effectivePriceUnitCost,
    int? selectedPriceLevel,
    int? previousSalePrice,
    int? updatedSalePrice,
    int? expirationDate,
  }) {
    return PurchaseEntryItem(
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      code: code ?? this.code,
      brandName: brandName ?? this.brandName,
      imageUrl: imageUrl ?? this.imageUrl,
      unitName: unitName ?? this.unitName,
      baseUnitName: baseUnitName ?? this.baseUnitName,
      priceUnitName: priceUnitName ?? this.priceUnitName,
      conversionFactor: conversionFactor ?? this.conversionFactor,
      priceUnitFactor: priceUnitFactor ?? this.priceUnitFactor,
      standardUnitName: standardUnitName ?? this.standardUnitName,
      standardUnitFactor: standardUnitFactor ?? this.standardUnitFactor,
      quantity: quantity ?? this.quantity,
      bonusQuantity: bonusQuantity ?? this.bonusQuantity,
      totalQuantity: totalQuantity ?? this.totalQuantity,
      cost: cost ?? this.cost,
      costDecimal: costDecimal ?? this.costDecimal,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      grossSubtotal: grossSubtotal ?? this.grossSubtotal,
      discountAmount: discountAmount ?? this.discountAmount,
      netLineTotal: netLineTotal ?? this.netLineTotal,
      applyTax: applyTax ?? this.applyTax,
      taxAmount: taxAmount ?? this.taxAmount,
      finalLineTotal: finalLineTotal ?? this.finalLineTotal,
      effectiveBaseUnitCost:
          effectiveBaseUnitCost ?? this.effectiveBaseUnitCost,
      effectivePriceUnitCost:
          effectivePriceUnitCost ?? this.effectivePriceUnitCost,
      selectedPriceLevel: selectedPriceLevel ?? this.selectedPriceLevel,
      previousSalePrice: previousSalePrice ?? this.previousSalePrice,
      updatedSalePrice: updatedSalePrice ?? this.updatedSalePrice,
      expirationDate: expirationDate ?? this.expirationDate,
    );
  }
}

/// Insumos de una línea enviados al backend.
///
/// No incluye totales, nombres ni factores calculados: el servidor los
/// resuelve y recalcula.
class CreatePurchaseEntryItem {
  final String productId;
  final String? unitName;
  final int conversionFactor;
  final int quantity;
  final int bonusQuantity;
  final int cost;
  final double? costDecimal;
  final PurchaseDiscountType discountType;
  final int discountValue;
  final bool applyTax;
  final int selectedPriceLevel;
  final int? updatedSalePrice;
  final int? expirationDate;

  const CreatePurchaseEntryItem({
    required this.productId,
    this.unitName,
    this.conversionFactor = 1,
    required this.quantity,
    this.bonusQuantity = 0,
    required this.cost,
    this.costDecimal,
    this.discountType = PurchaseDiscountType.none,
    this.discountValue = 0,
    this.applyTax = false,
    this.selectedPriceLevel = 1,
    this.updatedSalePrice,
    this.expirationDate,
  });

  factory CreatePurchaseEntryItem.fromJson(Map<String, dynamic> json) {
    return CreatePurchaseEntryItem(
      productId: json['productId'] as String? ?? '',
      unitName: json['unitName'] as String?,
      conversionFactor: _safeFactor(json['conversionFactor']),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      bonusQuantity: (json['bonusQuantity'] as num?)?.toInt() ?? 0,
      cost: (json['cost'] as num?)?.toInt() ?? 0,
      costDecimal: (json['costDecimal'] as num?)?.toDouble(),
      discountType: PurchaseDiscountType.fromApi(
        json['discountType'] as String?,
      ),
      discountValue: (json['discountValue'] as num?)?.toInt() ?? 0,
      applyTax: json['applyTax'] as bool? ?? false,
      selectedPriceLevel: (json['selectedPriceLevel'] as num?)?.toInt() ?? 1,
      updatedSalePrice: (json['updatedSalePrice'] as num?)?.toInt(),
      expirationDate: (json['expirationDate'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'unitName': unitName,
      'conversionFactor': conversionFactor,
      'quantity': quantity,
      'bonusQuantity': bonusQuantity,
      'cost': cost,
      'costDecimal': costDecimal,
      'discountType': discountType.name,
      'discountValue': discountValue,
      'applyTax': applyTax,
      'selectedPriceLevel': selectedPriceLevel,
      'updatedSalePrice': updatedSalePrice,
      'expirationDate': expirationDate,
    };
  }
}

class BasePurchaseEntry {
  final String supplierId;
  final String supplierName;
  final String docNumber;
  final String supplierDocNumber;
  final int docDate;
  final String branchId;
  final PurchasePaymentType paymentType;
  final double invoiceDiscountPercent;
  final int invoiceDiscountAmount;
  final double additionalDiscountPercent;
  final int additionalDiscountAmount;
  final int itemsSubtotal;
  final String taxName;
  final double taxRate;
  final int taxAmount;
  final int total;
  final bool useKardex;
  final bool registerAsExpense;
  final String? expenseId;
  final PurchaseEntryStatus status;
  final String observations;
  final List<PurchaseEntryItem> items;
  final UserInfo createdBy;
  final UserInfo? approvedBy;
  final int? approvedAt;
  final UserInfo? cancelledBy;
  final int? cancelledAt;
  final String? cancelReason;
  final bool isDeleted;
  final int? deletedAt;

  const BasePurchaseEntry({
    required this.supplierId,
    this.supplierName = '',
    this.docNumber = '',
    this.supplierDocNumber = '',
    required this.docDate,
    required this.branchId,
    this.paymentType = PurchasePaymentType.cash,
    this.invoiceDiscountPercent = 0,
    this.invoiceDiscountAmount = 0,
    this.additionalDiscountPercent = 0,
    this.additionalDiscountAmount = 0,
    this.itemsSubtotal = 0,
    this.taxName = 'IVA',
    this.taxRate = 0,
    this.taxAmount = 0,
    this.total = 0,
    this.useKardex = true,
    this.registerAsExpense = false,
    this.expenseId,
    this.status = PurchaseEntryStatus.pending,
    this.observations = '',
    required this.items,
    required this.createdBy,
    this.approvedBy,
    this.approvedAt,
    this.cancelledBy,
    this.cancelledAt,
    this.cancelReason,
    this.isDeleted = false,
    this.deletedAt,
  });

  DateTime get docDateAsDateTime =>
      DateTime.fromMillisecondsSinceEpoch(docDate);

  Map<String, dynamic> toJson() {
    return {
      'supplierId': supplierId,
      'supplierName': supplierName,
      'docNumber': docNumber,
      'supplierDocNumber': supplierDocNumber,
      'docDate': docDate,
      'branchId': branchId,
      'paymentType': paymentType.name,
      'invoiceDiscountPercent': invoiceDiscountPercent,
      'invoiceDiscountAmount': invoiceDiscountAmount,
      'additionalDiscountPercent': additionalDiscountPercent,
      'additionalDiscountAmount': additionalDiscountAmount,
      'itemsSubtotal': itemsSubtotal,
      'taxName': taxName,
      'taxRate': taxRate,
      'taxAmount': taxAmount,
      'total': total,
      'useKardex': useKardex,
      'registerAsExpense': registerAsExpense,
      'expenseId': expenseId,
      'status': status.name,
      'observations': observations,
      'items': items.map((item) => item.toJson()).toList(),
      'createdBy': createdBy.toJson(),
      'approvedBy': approvedBy?.toJson(),
      'approvedAt': approvedAt,
      'cancelledBy': cancelledBy?.toJson(),
      'cancelledAt': cancelledAt,
      'cancelReason': cancelReason,
      'isDeleted': isDeleted,
      'deletedAt': deletedAt,
    };
  }
}

/// Cabecera de creación. No envía `docNumber`, `supplierName`, `expenseId`,
/// `status` ni totales: el servidor los resuelve.
class CreatePurchaseEntry {
  final String supplierId;
  final String supplierDocNumber;
  final int docDate;
  final PurchasePaymentType paymentType;
  final double invoiceDiscountPercent;
  final double additionalDiscountPercent;
  final bool useKardex;
  final bool registerAsExpense;
  final String observations;
  final List<CreatePurchaseEntryItem> items;

  const CreatePurchaseEntry({
    required this.supplierId,
    this.supplierDocNumber = '',
    required this.docDate,
    this.paymentType = PurchasePaymentType.cash,
    this.invoiceDiscountPercent = 0,
    this.additionalDiscountPercent = 0,
    this.useKardex = true,
    this.registerAsExpense = false,
    this.observations = '',
    required this.items,
  });

  Map<String, dynamic> toJson() {
    return {
      'supplierId': supplierId,
      'supplierDocNumber': supplierDocNumber.trim(),
      'docDate': docDate,
      'paymentType': paymentType.name,
      'invoiceDiscountPercent': invoiceDiscountPercent,
      'additionalDiscountPercent': additionalDiscountPercent,
      'useKardex': useKardex,
      'registerAsExpense': registerAsExpense,
      'observations': observations.trim(),
      'items': items.map((item) => item.toJson()).toList(),
    };
  }
}

/// Cabecera de edición. Solo serializa los campos no nulos.
class UpdatePurchaseEntry {
  final String? supplierId;
  final String? supplierDocNumber;
  final int? docDate;
  final PurchasePaymentType? paymentType;
  final double? invoiceDiscountPercent;
  final double? additionalDiscountPercent;
  final bool? useKardex;
  final bool? registerAsExpense;
  final String? observations;
  final List<CreatePurchaseEntryItem>? items;

  const UpdatePurchaseEntry({
    this.supplierId,
    this.supplierDocNumber,
    this.docDate,
    this.paymentType,
    this.invoiceDiscountPercent,
    this.additionalDiscountPercent,
    this.useKardex,
    this.registerAsExpense,
    this.observations,
    this.items,
  });

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    if (supplierId != null) data['supplierId'] = supplierId;
    if (supplierDocNumber != null) {
      data['supplierDocNumber'] = supplierDocNumber!.trim();
    }
    if (docDate != null) data['docDate'] = docDate;
    if (paymentType != null) data['paymentType'] = paymentType!.name;
    if (invoiceDiscountPercent != null) {
      data['invoiceDiscountPercent'] = invoiceDiscountPercent;
    }
    if (additionalDiscountPercent != null) {
      data['additionalDiscountPercent'] = additionalDiscountPercent;
    }
    if (useKardex != null) data['useKardex'] = useKardex;
    if (registerAsExpense != null) {
      data['registerAsExpense'] = registerAsExpense;
    }
    if (observations != null) data['observations'] = observations!.trim();
    if (items != null) {
      data['items'] = items!.map((item) => item.toJson()).toList();
    }
    return data;
  }
}

/// Cuerpo de aprobación. `null` respeta lo guardado en la compra pendiente.
class ApprovePurchaseEntry {
  final bool? useKardex;
  final bool? registerAsExpense;

  const ApprovePurchaseEntry({this.useKardex, this.registerAsExpense});

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    if (useKardex != null) data['useKardex'] = useKardex;
    if (registerAsExpense != null) {
      data['registerAsExpense'] = registerAsExpense;
    }
    return data;
  }
}

class CancelPurchaseEntry {
  final String reason;

  const CancelPurchaseEntry({this.reason = ''});

  Map<String, dynamic> toJson() => {'reason': reason.trim()};
}

/// Documento completo devuelto por el backend.
class PurchaseEntryInDb extends BasePurchaseEntry {
  final String id;
  final int createdAt;
  final int? updatedAt;

  const PurchaseEntryInDb({
    required this.id,
    required this.createdAt,
    this.updatedAt,
    required super.supplierId,
    super.supplierName,
    super.docNumber,
    super.supplierDocNumber,
    required super.docDate,
    required super.branchId,
    super.paymentType,
    super.invoiceDiscountPercent,
    super.invoiceDiscountAmount,
    super.additionalDiscountPercent,
    super.additionalDiscountAmount,
    super.itemsSubtotal,
    super.taxName,
    super.taxRate,
    super.taxAmount,
    super.total,
    super.useKardex,
    super.registerAsExpense,
    super.expenseId,
    super.status,
    super.observations,
    required super.items,
    required super.createdBy,
    super.approvedBy,
    super.approvedAt,
    super.cancelledBy,
    super.cancelledAt,
    super.cancelReason,
    super.isDeleted,
    super.deletedAt,
  });

  factory PurchaseEntryInDb.fromJson(Map<String, dynamic> json) {
    return PurchaseEntryInDb(
      id: json['id'] as String? ?? '',
      createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
      updatedAt: (json['updatedAt'] as num?)?.toInt(),
      supplierId: json['supplierId'] as String? ?? '',
      supplierName: json['supplierName'] as String? ?? '',
      docNumber: json['docNumber'] as String? ?? '',
      supplierDocNumber: json['supplierDocNumber'] as String? ?? '',
      docDate: (json['docDate'] as num?)?.toInt() ?? 0,
      branchId: json['branchId'] as String? ?? '',
      paymentType: PurchasePaymentType.fromApi(
        json['paymentType'] as String?,
      ),
      invoiceDiscountPercent:
          (json['invoiceDiscountPercent'] as num?)?.toDouble() ?? 0,
      invoiceDiscountAmount:
          (json['invoiceDiscountAmount'] as num?)?.toInt() ?? 0,
      additionalDiscountPercent:
          (json['additionalDiscountPercent'] as num?)?.toDouble() ?? 0,
      additionalDiscountAmount:
          (json['additionalDiscountAmount'] as num?)?.toInt() ?? 0,
      itemsSubtotal: (json['itemsSubtotal'] as num?)?.toInt() ?? 0,
      taxName: (json['taxName'] as String?)?.trim().isNotEmpty == true
          ? (json['taxName'] as String).trim()
          : 'IVA',
      taxRate: (json['taxRate'] as num?)?.toDouble() ?? 0,
      taxAmount: (json['taxAmount'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
      useKardex: json['useKardex'] as bool? ?? true,
      registerAsExpense: json['registerAsExpense'] as bool? ?? false,
      expenseId: json['expenseId'] as String?,
      status: PurchaseEntryStatus.fromApi(json['status'] as String?),
      observations: json['observations'] as String? ?? '',
      items: (json['items'] as List? ?? const [])
          .map((item) => PurchaseEntryItem.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList(),
      createdBy: UserInfo.fromJson(
        Map<String, dynamic>.from(json['createdBy'] as Map? ?? const {}),
      ),
      approvedBy: json['approvedBy'] == null
          ? null
          : UserInfo.fromJson(
              Map<String, dynamic>.from(json['approvedBy'] as Map),
            ),
      approvedAt: (json['approvedAt'] as num?)?.toInt(),
      cancelledBy: json['cancelledBy'] == null
          ? null
          : UserInfo.fromJson(
              Map<String, dynamic>.from(json['cancelledBy'] as Map),
            ),
      cancelledAt: (json['cancelledAt'] as num?)?.toInt(),
      cancelReason: json['cancelReason'] as String?,
      isDeleted: json['isDeleted'] as bool? ?? false,
      deletedAt: (json['deletedAt'] as num?)?.toInt(),
    );
  }

  @override
  Map<String, dynamic> toJson() {
    final data = super.toJson();
    data.addAll({
      'id': id,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    });
    return data;
  }
}

/// Fila del listado paginado.
class PurchaseEntrySummaryInDb {
  final String id;
  final String docNumber;
  final String supplierDocNumber;
  final String supplierId;
  final String supplierName;
  final int docDate;
  final String branchId;
  final PurchasePaymentType paymentType;
  final PurchaseEntryStatus status;
  final bool useKardex;
  final int itemsSubtotal;
  final String taxName;
  final double taxRate;
  final int taxAmount;
  final int total;
  final bool registerAsExpense;
  final String? expenseId;
  final int itemsCount;
  final int createdAt;
  final int? approvedAt;
  final int? cancelledAt;

  const PurchaseEntrySummaryInDb({
    required this.id,
    required this.docNumber,
    this.supplierDocNumber = '',
    required this.supplierId,
    this.supplierName = '',
    required this.docDate,
    required this.branchId,
    required this.paymentType,
    required this.status,
    this.useKardex = true,
    this.itemsSubtotal = 0,
    this.taxName = 'IVA',
    this.taxRate = 0,
    this.taxAmount = 0,
    this.total = 0,
    this.registerAsExpense = false,
    this.expenseId,
    this.itemsCount = 0,
    required this.createdAt,
    this.approvedAt,
    this.cancelledAt,
  });

  factory PurchaseEntrySummaryInDb.fromJson(Map<String, dynamic> json) {
    return PurchaseEntrySummaryInDb(
      id: json['id'] as String? ?? '',
      docNumber: json['docNumber'] as String? ?? '',
      supplierDocNumber: json['supplierDocNumber'] as String? ?? '',
      supplierId: json['supplierId'] as String? ?? '',
      supplierName: json['supplierName'] as String? ?? '',
      docDate: (json['docDate'] as num?)?.toInt() ?? 0,
      branchId: json['branchId'] as String? ?? '',
      paymentType: PurchasePaymentType.fromApi(
        json['paymentType'] as String?,
      ),
      status: PurchaseEntryStatus.fromApi(json['status'] as String?),
      useKardex: json['useKardex'] as bool? ?? true,
      itemsSubtotal: (json['itemsSubtotal'] as num?)?.toInt() ?? 0,
      taxName: (json['taxName'] as String?)?.trim().isNotEmpty == true
          ? (json['taxName'] as String).trim()
          : 'IVA',
      taxRate: (json['taxRate'] as num?)?.toDouble() ?? 0,
      taxAmount: (json['taxAmount'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
      registerAsExpense: json['registerAsExpense'] as bool? ?? false,
      expenseId: json['expenseId'] as String?,
      itemsCount: (json['itemsCount'] as num?)?.toInt() ?? 0,
      createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
      approvedAt: (json['approvedAt'] as num?)?.toInt(),
      cancelledAt: (json['cancelledAt'] as num?)?.toInt(),
    );
  }

  /// Adapta un documento completo a la fila del listado paginado.
  factory PurchaseEntrySummaryInDb.fromPurchaseEntry(
    PurchaseEntryInDb entry,
  ) {
    return PurchaseEntrySummaryInDb(
      id: entry.id,
      docNumber: entry.docNumber,
      supplierDocNumber: entry.supplierDocNumber,
      supplierId: entry.supplierId,
      supplierName: entry.supplierName,
      docDate: entry.docDate,
      branchId: entry.branchId,
      paymentType: entry.paymentType,
      status: entry.status,
      useKardex: entry.useKardex,
      itemsSubtotal: entry.itemsSubtotal,
      taxName: entry.taxName,
      taxRate: entry.taxRate,
      taxAmount: entry.taxAmount,
      total: entry.total,
      registerAsExpense: entry.registerAsExpense,
      expenseId: entry.expenseId,
      itemsCount: entry.items.length,
      createdAt: entry.createdAt,
      approvedAt: entry.approvedAt,
      cancelledAt: entry.cancelledAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'docNumber': docNumber,
      'supplierDocNumber': supplierDocNumber,
      'supplierId': supplierId,
      'supplierName': supplierName,
      'docDate': docDate,
      'branchId': branchId,
      'paymentType': paymentType.name,
      'status': status.name,
      'useKardex': useKardex,
      'itemsSubtotal': itemsSubtotal,
      'taxName': taxName,
      'taxRate': taxRate,
      'taxAmount': taxAmount,
      'total': total,
      'registerAsExpense': registerAsExpense,
      'expenseId': expenseId,
      'itemsCount': itemsCount,
      'createdAt': createdAt,
      'approvedAt': approvedAt,
      'cancelledAt': cancelledAt,
    };
  }
}

int _safeFactor(Object? value) {
  final factor = (value as num?)?.toInt() ?? 1;
  return factor < 1 ? 1 : factor;
}
