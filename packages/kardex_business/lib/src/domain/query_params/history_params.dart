import 'package:kardex_business/src/domain/models/common/sale_item_model.dart';

class InvoiceQueryParams {
  int offset = 0;
  int limit = 50;
  String? clientId;
  String? branchId;
  PaymentType? paymentType;
  DateTime? startDate;
  DateTime? endDate;
  String? createdBy;
  int? cursorDate;
  String? cursorId;

  Map<String, String> toMap() {
    final map = {
      'clientId': ?clientId,
      'branchId': ?branchId,
      'paymentType': ?paymentType?.name,
      'startDate': ?startDate?.millisecondsSinceEpoch.toString(),
      'endDate': ?endDate?.millisecondsSinceEpoch.toString(),
      'offset': offset.toString(),
      'limit': limit.toString(),
      'createdBy': ?createdBy,
      'cursorDate': ?cursorDate?.toString(),
      'cursorId': ?cursorId,
    };
    return map;
  }
}
