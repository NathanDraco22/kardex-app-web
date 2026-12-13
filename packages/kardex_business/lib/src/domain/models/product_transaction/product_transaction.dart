enum TransactionType {
  entry,
  exit,
}

enum TransactionSubType {
  entry,
  exit,
  invoice,
  devolution,
  transfer,
  adjustment,
  loss,
  creditNote,
  invoiceCancellation,
  purchase,
}

class BaseProductTransaction {
  final String documentId;
  final String docNumber;
  final bool hasDocument;
  final TransactionType type;
  final TransactionSubType subtype;
  final String productId;
  final String branchId;
  final int quantity;
  final int averageCost;
  final int resultStock;

  BaseProductTransaction({
    required this.documentId,
    required this.docNumber,
    this.hasDocument = true,
    required this.type,
    required this.subtype,
    required this.productId,
    required this.branchId,
    required this.quantity,
    required this.averageCost,
    required this.resultStock,
  });

  /// Indica si el movimiento tiene un documento consultable en el visor.
  /// Incluye compatibilidad retroactiva con movimientos históricos con `documentId == '0000'`.
  bool get canOpenDocument => hasDocument && documentId != '0000';

  factory BaseProductTransaction.fromJson(Map<String, dynamic> json) => BaseProductTransaction(
    documentId: json['documentId'],
    docNumber: json['docNumber'],
    hasDocument: json['hasDocument'] as bool? ?? true,
    type: TransactionType.values.byName(json['type']),
    subtype: switch (json['subtype']) {
      'credit_note' => TransactionSubType.creditNote,
      'invoice_cancellation' => TransactionSubType.invoiceCancellation,
      _ => TransactionSubType.values.byName(json['subtype']),
    },
    productId: json['productId'],
    branchId: json['branchId'],
    quantity: json['quantity'],
    averageCost: json['averageCost'],
    resultStock: json['resultStock'],
  );

  Map<String, dynamic> toJson() => {
    'documentId': documentId,
    'docNumber': docNumber,
    'hasDocument': hasDocument,
    'type': type.name,
    'subtype': switch (subtype) {
      TransactionSubType.creditNote => 'credit_note',
      TransactionSubType.invoiceCancellation => 'invoice_cancellation',
      _ => subtype.name,
    },
    'productId': productId,
    'branchId': branchId,
    'quantity': quantity,
    'averageCost': averageCost,
    'resultStock': resultStock,
  };
}

class ProductTransactionInDb extends BaseProductTransaction {
  final String id;
  final DateTime createdAt;

  ProductTransactionInDb({
    required this.id,
    required this.createdAt,
    required super.documentId,
    required super.docNumber,
    super.hasDocument = true,
    required super.type,
    required super.subtype,
    required super.productId,
    required super.branchId,
    required super.quantity,
    required super.averageCost,
    required super.resultStock,
  });

  factory ProductTransactionInDb.fromJson(Map<String, dynamic> json) => ProductTransactionInDb(
    id: json['id'],
    createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt']),
    documentId: json['documentId'],
    docNumber: json['docNumber'],
    hasDocument: json['hasDocument'] as bool? ?? true,
    type: TransactionType.values.byName(json['type']),
    subtype: switch (json['subtype']) {
      'credit_note' => TransactionSubType.creditNote,
      'invoice_cancellation' => TransactionSubType.invoiceCancellation,
      _ => TransactionSubType.values.byName(json['subtype']),
    },
    productId: json['productId'],
    branchId: json['branchId'],
    quantity: json['quantity'],
    averageCost: json['averageCost'],
    resultStock: json['resultStock'],
  );

  @override
  Map<String, dynamic> toJson() {
    final data = super.toJson();
    data['id'] = id;
    data['createdAt'] = createdAt.millisecondsSinceEpoch;
    return data;
  }
}
