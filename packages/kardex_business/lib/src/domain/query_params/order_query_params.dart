import 'package:kardex_business/src/domain/models/order/order_model.dart';

class OrderQueryParams {
  final int skip;
  final int limit;
  final OrderStatus? status;
  final OrderStatus? neStatus;
  final bool? onlyPending;
  final String? clientId;
  final String? branchId;
  final int? startDate;
  final int? endDate;
  String? createdBy;

  OrderQueryParams({
    this.skip = 0,
    this.limit = 50,
    this.status,
    this.neStatus,
    this.onlyPending,
    this.clientId,
    this.branchId,
    this.startDate,
    this.endDate,
    this.createdBy,
  });

  Map<String, String> toQueryParameters() {
    return {
      "skip": skip.toString(),
      "limit": limit.toString(),
      "status": ?status?.name,
      "neStatus": ?neStatus?.name,
      if (onlyPending == true) "onlyPending": "true",
      "clientId": ?clientId,
      "branchId": ?branchId,
      "startDate": ?startDate?.toString(),
      "endDate": ?endDate?.toString(),
      "createdBy": ?createdBy,
    };
  }
}
