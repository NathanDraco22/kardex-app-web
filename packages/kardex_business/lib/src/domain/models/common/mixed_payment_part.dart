import 'package:kardex_business/src/domain/models/common/payment_detail.dart';
import 'package:kardex_business/src/domain/models/common/sale_item_model.dart';

/// Tramo individual de un pago combinado (efectivo, tarjeta o transferencia).
class MixedPaymentPart {
  final PaymentType method;
  final int amount;
  final String bankReference;
  final PaymentDetail? paymentDetail;

  const MixedPaymentPart({
    required this.method,
    required this.amount,
    this.bankReference = '',
    this.paymentDetail,
  });

  factory MixedPaymentPart.fromJson(Map<String, dynamic> json) =>
      MixedPaymentPart(
        method: PaymentType.values.byName(
          json['method'].toString().toLowerCase(),
        ),
        amount: (json['amount'] as num).toInt(),
        bankReference: json['bankReference'] as String? ?? '',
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
        if (paymentDetail != null) 'paymentDetail': paymentDetail!.toJson(),
      };
}
