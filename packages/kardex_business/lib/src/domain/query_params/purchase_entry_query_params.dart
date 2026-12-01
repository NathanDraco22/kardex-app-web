/// Filtros del listado de entradas por compra.
///
/// El backend sobrescribe `branchId` desde el contexto de sesión; se envía por
/// compatibilidad con el contrato del cliente.
class PurchaseEntryQueryParams {
  int offset;
  int limit;
  String? branchId;
  String? supplierId;
  String? docNumber;
  String? supplierDocNumber;
  String? paymentType;
  String? status;
  int? startDate;
  int? endDate;

  PurchaseEntryQueryParams({
    this.offset = 0,
    this.limit = 50,
    this.branchId,
    this.supplierId,
    this.docNumber,
    this.supplierDocNumber,
    this.paymentType,
    this.status,
    this.startDate,
    this.endDate,
  });

  Map<String, String> toMap() {
    final data = <String, dynamic>{
      'offset': offset.toString(),
      'limit': limit.toString(),
      'branchId': branchId,
      'supplierId': supplierId,
      'docNumber': docNumber,
      'supplierDocNumber': supplierDocNumber,
      'paymentType': paymentType,
      'status': status,
      'startDate': startDate?.toString(),
      'endDate': endDate?.toString(),
    };

    data.removeWhere((_, value) => value == null);

    return data.cast<String, String>();
  }
}
