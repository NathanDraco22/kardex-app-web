import 'package:kardex_business/src/domain/models/receipt/receipt_model.dart';

class ReceiptTotal {
  ReceiptTotal({
    this.paymentMethod,
    required this.total,
    this.count = 0,
    this.mixedTotal = 0,
    this.mixedCount = 0,
  });

  PaymentMethod? paymentMethod;
  int total;
  int count;
  int mixedTotal;
  int mixedCount;

  int get regularTotal => total > mixedTotal ? total - mixedTotal : 0;
  int get regularCount => count > mixedCount ? count - mixedCount : 0;

  factory ReceiptTotal.fromJson(Map<String, dynamic> map) {
    return ReceiptTotal(
      paymentMethod: map['paymentMethod'] != null 
          ? PaymentMethod.values.byName(map['paymentMethod']) 
          : null,
      total: map['total'] ?? 0,
      count: map['count'] ?? 0,
      mixedTotal: (map['mixedTotal'] as num?)?.toInt() ?? 0,
      mixedCount: (map['mixedCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (paymentMethod != null) 'paymentMethod': paymentMethod!.name,
      'total': total,
      'count': count,
      'mixedTotal': mixedTotal,
      'mixedCount': mixedCount,
    };
  }
}
