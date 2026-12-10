import 'package:kardex_business/src/domain/models/common/client_info.dart';
import 'package:kardex_business/src/domain/models/common/discount_type.dart';
import 'package:kardex_business/src/domain/models/common/sale_item_model.dart';
import 'package:kardex_business/src/domain/models/common/user_info.dart';

enum OrderStatus {
  draft("Borrador"),
  open("Abierto"),
  completed("Completado"),
  cancelled("Cancelado");

  const OrderStatus(this.tag);
  final String tag;
}

class BaseOrder {
  final String branchId;
  final String clientId;
  final ClientInfo clientInfo;
  final String docNumber;
  final String invoiceId;
  final List<SaleItem> saleItems;
  final String description;
  final int amountPaid;
  final OrderStatus status;
  final PaymentType paymentType;
  final DiscountType? discountType;
  final int discountValue;
  final int invoiceDiscount;
  final int totalCost;
  final int total;
  final UserInfo createdBy;

  BaseOrder({
    required this.branchId,
    required this.clientId,
    required this.clientInfo,
    this.docNumber = "",
    this.invoiceId = "",
    required this.saleItems,
    this.description = "",
    this.amountPaid = 0,
    required this.status,
    required this.paymentType,
    this.discountType,
    this.discountValue = 0,
    this.invoiceDiscount = 0,
    required this.totalCost,
    required this.total,
    required this.createdBy,
  });

  int get itemsNetTotal => saleItems.fold(0, (sum, item) => sum + item.total);

  factory BaseOrder.fromJson(Map<String, dynamic> json) => BaseOrder(
    branchId: json['branchId'],
    clientId: json['clientId'],
    clientInfo: ClientInfo.fromJson(json['clientInfo']),
    docNumber: json['docNumber'] ?? "",
    invoiceId: json['invoiceId'] ?? "",
    saleItems: (json['saleItems'] as List).map((e) => SaleItem.fromJson(e)).toList(),
    description: json['description'] ?? "",
    amountPaid: json['amountPaid'] ?? 0,
    status: OrderStatus.values.byName(json['status']),
    paymentType: PaymentType.tryFromApi(json['paymentType']),
    discountType: DiscountType.tryFromApi(json['discountType'] as String?),
    discountValue: (json['discountValue'] as num?)?.toInt() ?? 0,
    invoiceDiscount: (json['invoiceDiscount'] as num?)?.toInt() ?? 0,
    totalCost: json['totalCost'],
    total: json['total'],
    createdBy: UserInfo.fromJson(json['createdBy']),
  );

  Map<String, dynamic> toJson() => {
    'branchId': branchId,
    'clientId': clientId,
    'clientInfo': clientInfo.toJson(),
    'docNumber': docNumber,
    'saleItems': saleItems.map((e) => e.toJson()).toList(),
    'description': description,
    'amountPaid': amountPaid,
    'status': status.name,
    'paymentType': paymentType.name,
    if (discountType != null) 'discountType': discountType!.apiValue,
    'discountValue': discountValue,
    'invoiceDiscount': invoiceDiscount,
    'totalCost': totalCost,
    'total': total,
    'createdBy': createdBy.toJson(),
  };
}

class CreateOrder extends BaseOrder {
  CreateOrder({
    required super.branchId,
    required super.clientId,
    required super.clientInfo,
    super.docNumber,
    required super.saleItems,
    super.description,
    super.amountPaid,
    required super.status,
    required super.paymentType,
    super.discountType,
    super.discountValue,
    super.invoiceDiscount,
    required super.totalCost,
    required super.total,
    required super.createdBy,
  });

  factory CreateOrder.fromJson(Map<String, dynamic> json) => CreateOrder(
    branchId: json['branchId'],
    clientId: json['clientId'],
    clientInfo: ClientInfo.fromJson(json['clientInfo']),
    docNumber: json['docNumber'] ?? "",
    saleItems: (json['saleItems'] as List).map((e) => SaleItem.fromJson(e)).toList(),
    description: json['description'] ?? "",
    amountPaid: json['amountPaid'] ?? 0,
    status: OrderStatus.values.byName(json['status']),
    paymentType: PaymentType.tryFromApi(json['paymentType']),
    discountType: DiscountType.tryFromApi(json['discountType'] as String?),
    discountValue: (json['discountValue'] as num?)?.toInt() ?? 0,
    invoiceDiscount: (json['invoiceDiscount'] as num?)?.toInt() ?? 0,
    totalCost: json['totalCost'],
    total: json['total'],
    createdBy: UserInfo.fromJson(json['createdBy']),
  );
}

class UpdateOrder {
  final OrderStatus? status;
  final List<SaleItem>? saleItems;
  final String? description;
  final PaymentType? paymentType;
  final DiscountType? discountType;
  final int? discountValue;
  final bool clearDiscount;
  final int? totalCost;
  final int? total;

  UpdateOrder({
    this.status,
    this.saleItems,
    this.description,
    this.paymentType,
    this.discountType,
    this.discountValue,
    this.clearDiscount = false,
    this.totalCost,
    this.total,
  });

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'status': status?.name,
      'saleItems': saleItems?.map((e) => e.toJson()).toList(),
      'description': description,
      'paymentType': paymentType?.name,
      'discountType': discountType?.apiValue,
      'discountValue': discountValue,
      'totalCost': totalCost,
      'total': total,
    };
    data.removeWhere((key, value) => value == null);
    if (clearDiscount) {
      data['discountType'] = null;
      data['discountValue'] = 0;
    }
    return data;
  }
}

class OrderInDb extends BaseOrder {
  final String id;
  final DateTime createdAt;
  final DateTime? updatedAt;

  OrderInDb({
    required this.id,
    required super.branchId,
    required super.clientId,
    required super.clientInfo, // Campo añadido
    super.docNumber,
    super.invoiceId,
    required super.saleItems,
    super.description,
    super.amountPaid,
    required super.status,
    required super.paymentType,
    super.discountType,
    super.discountValue,
    super.invoiceDiscount,
    required super.totalCost,
    required super.total,
    required this.createdAt,
    this.updatedAt,
    required super.createdBy,
  });

  factory OrderInDb.fromJson(Map<String, dynamic> json) => OrderInDb(
    id: json['id'],
    branchId: json['branchId'],
    clientId: json['clientId'],
    clientInfo: ClientInfo.fromJson(json['clientInfo']), // Campo añadido
    docNumber: json['docNumber'] ?? "",
    invoiceId: json['invoiceId'] ?? "",
    saleItems: (json['saleItems'] as List).map((e) => SaleItem.fromJson(e)).toList(),
    description: json['description'] ?? "",
    amountPaid: json['amountPaid'] ?? 0,
    status: OrderStatus.values.byName(json['status']),
    paymentType: PaymentType.tryFromApi(json['paymentType']),
    discountType: DiscountType.tryFromApi(json['discountType'] as String?),
    discountValue: (json['discountValue'] as num?)?.toInt() ?? 0,
    invoiceDiscount: (json['invoiceDiscount'] as num?)?.toInt() ?? 0,
    totalCost: json['totalCost'],
    total: json['total'],
    createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt']),
    updatedAt: json['updatedAt'] != null ? DateTime.fromMillisecondsSinceEpoch(json['updatedAt']) : null,
    createdBy: UserInfo.fromJson(json['createdBy']),
  );

  OrderInDb copyWith({
    String? id,
    String? branchId,
    String? clientId,
    ClientInfo? clientInfo,
    String? docNumber,
    String? invoiceId,
    List<SaleItem>? saleItems,
    String? description,
    int? amountPaid,
    OrderStatus? status,
    PaymentType? paymentType,
    DiscountType? discountType,
    bool clearDiscountType = false,
    int? discountValue,
    int? invoiceDiscount,
    int? totalCost,
    int? total,
    DateTime? createdAt,
    DateTime? updatedAt,
    UserInfo? createdBy,
  }) {
    return OrderInDb(
      id: id ?? this.id,
      branchId: branchId ?? this.branchId,
      clientId: clientId ?? this.clientId,
      clientInfo: clientInfo ?? this.clientInfo,
      docNumber: docNumber ?? this.docNumber,
      invoiceId: invoiceId ?? this.invoiceId,
      saleItems: saleItems ?? this.saleItems,
      description: description ?? this.description,
      amountPaid: amountPaid ?? this.amountPaid,
      status: status ?? this.status,
      paymentType: paymentType ?? this.paymentType,
      discountType: clearDiscountType ? null : (discountType ?? this.discountType),
      discountValue: discountValue ?? this.discountValue,
      invoiceDiscount: invoiceDiscount ?? this.invoiceDiscount,
      totalCost: totalCost ?? this.totalCost,
      total: total ?? this.total,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    final data = super.toJson();
    data.addAll({
      'id': id,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt?.millisecondsSinceEpoch,
    });
    return data;
  }
}
