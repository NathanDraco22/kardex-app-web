import 'package:kardex_business/src/domain/models/bank_account/bank_account_model.dart';
import 'package:kardex_business/src/domain/models/common/payment_detail.dart';
import 'package:kardex_business/src/domain/models/common/sale_item_model.dart';

/// Tramo individual de un pago combinado (efectivo, tarjeta o transferencia).
class MixedPaymentPart {
  final PaymentType method;
  final int amount;
  final String bankReference;
  final String? bankAccountId;
  final BankAccountSnapshot? bankAccountSnapshot;
  final PaymentDetail? paymentDetail;

  const MixedPaymentPart({
    required this.method,
    required this.amount,
    this.bankReference = '',
    this.bankAccountId,
    this.bankAccountSnapshot,
    this.paymentDetail,
  });

  factory MixedPaymentPart.fromJson(Map<String, dynamic> json) =>
      MixedPaymentPart(
        method: PaymentType.values.byName(
          json['method'].toString().toLowerCase(),
        ),
        amount: (json['amount'] as num).toInt(),
        bankReference: json['bankReference'] as String? ?? '',
        bankAccountId: json['bankAccountId'] as String?,
        bankAccountSnapshot: json['bankAccountSnapshot'] is Map
            ? BankAccountSnapshot.fromJson(
                Map<String, dynamic>.from(json['bankAccountSnapshot'] as Map),
              )
            : null,
        paymentDetail: json['paymentDetail'] != null
            ? PaymentDetail.fromJson(
                Map<String, dynamic>.from(json['paymentDetail'] as Map),
              )
            : null,
      );

  Map<String, dynamic> toJson() => {
        'method': method.name,
        'amount': amount,
        'bankReference': bankReference,
        if (bankAccountId != null && bankAccountId!.isNotEmpty)
          'bankAccountId': bankAccountId,
        if (bankAccountSnapshot != null)
          'bankAccountSnapshot': bankAccountSnapshot!.toJson(),
        if (paymentDetail != null) 'paymentDetail': paymentDetail!.toJson(),
      };
}
