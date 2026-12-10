import 'package:kardex_business/src/core/policies/cash_arqueo/user_cash_arqueo_policy.dart';

class UsersCashArqueoComposite {
  const UsersCashArqueoComposite({required this.branchId, required this.users});

  final String branchId;
  final List<UserCashArqueoSummaryComposite> users;

  factory UsersCashArqueoComposite.fromJson(Map<String, dynamic> json) {
    final rawUsers = json['users'] as List<dynamic>? ?? [];

    return UsersCashArqueoComposite(
      branchId: json['branchId'] as String? ?? '',
      users: rawUsers
          .map(
            (item) => UserCashArqueoSummaryComposite.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'branchId': branchId,
      'users': users.map((user) => user.toJson()).toList(),
    };
  }
}

class BankBreakdownItemModel {
  const BankBreakdownItemModel({
    this.bankAccountId,
    this.bankCode,
    required this.label,
    required this.count,
    required this.total,
  });

  final String? bankAccountId;
  final String? bankCode;
  final String label;
  final int count;
  final int total;

  String get aggregationKey {
    final id = bankAccountId?.trim() ?? '';
    return id.isNotEmpty ? 'acc:$id' : 'lbl:$label';
  }

  factory BankBreakdownItemModel.fromJson(Map<String, dynamic> json) {
    return BankBreakdownItemModel(
      bankAccountId: json['bankAccountId'] as String?,
      bankCode: json['bankCode'] as String?,
      label: json['label'] as String? ?? 'Sin especificar',
      count: (json['count'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (bankAccountId != null) 'bankAccountId': bankAccountId,
      if (bankCode != null) 'bankCode': bankCode,
      'label': label,
      'count': count,
      'total': total,
    };
  }
}

class UserCashArqueoSummaryComposite {
  const UserCashArqueoSummaryComposite({
    required this.userId,
    this.cashInvoicesTotal = 0,
    this.cashInvoicesCount = 0,
    this.cardInvoicesTotal = 0,
    this.cardInvoicesCount = 0,
    this.transferInvoicesTotal = 0,
    this.transferInvoicesCount = 0,
    this.creditInvoicesTotal = 0,
    this.creditInvoicesCount = 0,
    this.cashReceiptsTotal = 0,
    this.cashReceiptsCount = 0,
    this.cashInMovementsTotal = 0,
    this.cashInMovementsCount = 0,
    this.initialBalanceTotal = 0,
    this.initialBalanceCount = 0,
    this.cashOutMovementsTotal = 0,
    this.cashOutMovementsCount = 0,
    this.devolutionTotal = 0,
    this.devolutionCount = 0,
    this.creditNoteTotal = 0,
    this.creditNoteCount = 0,
    this.cardByBank = const [],
    this.transferByBank = const [],
  });

  final String userId;
  final int cashInvoicesTotal;
  final int cashInvoicesCount;
  final int cardInvoicesTotal;
  final int cardInvoicesCount;
  final int transferInvoicesTotal;
  final int transferInvoicesCount;
  final int creditInvoicesTotal;
  final int creditInvoicesCount;
  final int cashReceiptsTotal;
  final int cashReceiptsCount;
  final int cashInMovementsTotal;
  final int cashInMovementsCount;
  final int initialBalanceTotal;
  final int initialBalanceCount;
  final int cashOutMovementsTotal;
  final int cashOutMovementsCount;
  final int devolutionTotal;
  final int devolutionCount;
  final int creditNoteTotal;
  final int creditNoteCount;
  final List<BankBreakdownItemModel> cardByBank;
  final List<BankBreakdownItemModel> transferByBank;

  factory UserCashArqueoSummaryComposite.fromJson(Map<String, dynamic> json) {
    int asInt(String key) => (json[key] as num?)?.toInt() ?? 0;
    List<BankBreakdownItemModel> parseBreakdown(String key) {
      final raw = json[key];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map(
            (e) => BankBreakdownItemModel.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(growable: false);
    }

    return UserCashArqueoSummaryComposite(
      userId: json['userId'] as String? ?? '',
      cashInvoicesTotal: asInt('cashInvoicesTotal'),
      cashInvoicesCount: asInt('cashInvoicesCount'),
      cardInvoicesTotal: asInt('cardInvoicesTotal'),
      cardInvoicesCount: asInt('cardInvoicesCount'),
      transferInvoicesTotal: asInt('transferInvoicesTotal'),
      transferInvoicesCount: asInt('transferInvoicesCount'),
      creditInvoicesTotal: asInt('creditInvoicesTotal'),
      creditInvoicesCount: asInt('creditInvoicesCount'),
      cashReceiptsTotal: asInt('cashReceiptsTotal'),
      cashReceiptsCount: asInt('cashReceiptsCount'),
      cashInMovementsTotal: asInt('cashInMovementsTotal'),
      cashInMovementsCount: asInt('cashInMovementsCount'),
      initialBalanceTotal: asInt('initialBalanceTotal'),
      initialBalanceCount: asInt('initialBalanceCount'),
      cashOutMovementsTotal: asInt('cashOutMovementsTotal'),
      cashOutMovementsCount: asInt('cashOutMovementsCount'),
      devolutionTotal: asInt('devolutionTotal'),
      devolutionCount: asInt('devolutionCount'),
      creditNoteTotal: asInt('creditNoteTotal'),
      creditNoteCount: asInt('creditNoteCount'),
      cardByBank: parseBreakdown('cardByBank'),
      transferByBank: parseBreakdown('transferByBank'),
    );
  }

  UserCashArqueoSummary toSummary() {
    return UserCashArqueoSummary(
      cashInvoicesTotal: cashInvoicesTotal,
      cashInvoicesCount: cashInvoicesCount,
      cardInvoicesTotal: cardInvoicesTotal,
      cardInvoicesCount: cardInvoicesCount,
      transferInvoicesTotal: transferInvoicesTotal,
      transferInvoicesCount: transferInvoicesCount,
      creditInvoicesTotal: creditInvoicesTotal,
      creditInvoicesCount: creditInvoicesCount,
      cashReceiptsTotal: cashReceiptsTotal,
      cashReceiptsCount: cashReceiptsCount,
      cashInMovementsTotal: cashInMovementsTotal,
      cashInMovementsCount: cashInMovementsCount,
      initialBalanceTotal: initialBalanceTotal,
      initialBalanceCount: initialBalanceCount,
      cashOutMovementsTotal: cashOutMovementsTotal,
      cashOutMovementsCount: cashOutMovementsCount,
      devolutionTotal: devolutionTotal,
      devolutionCount: devolutionCount,
      creditNoteTotal: creditNoteTotal,
      creditNoteCount: creditNoteCount,
      cardByBank: cardByBank,
      transferByBank: transferByBank,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'cashInvoicesTotal': cashInvoicesTotal,
      'cashInvoicesCount': cashInvoicesCount,
      'cardInvoicesTotal': cardInvoicesTotal,
      'cardInvoicesCount': cardInvoicesCount,
      'transferInvoicesTotal': transferInvoicesTotal,
      'transferInvoicesCount': transferInvoicesCount,
      'creditInvoicesTotal': creditInvoicesTotal,
      'creditInvoicesCount': creditInvoicesCount,
      'cashReceiptsTotal': cashReceiptsTotal,
      'cashReceiptsCount': cashReceiptsCount,
      'cashInMovementsTotal': cashInMovementsTotal,
      'cashInMovementsCount': cashInMovementsCount,
      'initialBalanceTotal': initialBalanceTotal,
      'initialBalanceCount': initialBalanceCount,
      'cashOutMovementsTotal': cashOutMovementsTotal,
      'cashOutMovementsCount': cashOutMovementsCount,
      'devolutionTotal': devolutionTotal,
      'devolutionCount': devolutionCount,
      'creditNoteTotal': creditNoteTotal,
      'creditNoteCount': creditNoteCount,
      'cardByBank': cardByBank.map((e) => e.toJson()).toList(),
      'transferByBank': transferByBank.map((e) => e.toJson()).toList(),
    };
  }
}
