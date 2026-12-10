class BranchTotalsSummary {
  const BranchTotalsSummary({
    required this.branchId,
    this.branchName = '',
    this.cashSalesTotal = 0,
    this.creditSalesTotal = 0,
    this.salesTotal = 0,
    this.salesCost = 0,
    this.invoiceCount = 0,
    this.receiptTotal = 0,
    this.receiptCount = 0,
    this.expensesTotal = 0,
    this.expensesPaid = 0,
    this.cashInTotal = 0,
    this.cashOutTotal = 0,
    this.devolutionTotal = 0,
    this.creditNoteTotal = 0,
    this.netCashFlow = 0,
  });

  final String branchId;
  final String branchName;
  final int cashSalesTotal;
  final int creditSalesTotal;
  final int salesTotal;
  final int salesCost;
  final int invoiceCount;
  final int receiptTotal;
  final int receiptCount;
  final int expensesTotal;
  final int expensesPaid;
  final int cashInTotal;
  final int cashOutTotal;
  final int devolutionTotal;
  final int creditNoteTotal;
  final int netCashFlow;

  factory BranchTotalsSummary.fromJson(Map<String, dynamic> map) {
    return BranchTotalsSummary(
      branchId: map['branchId'] as String? ?? '',
      branchName: map['branchName'] as String? ?? '',
      cashSalesTotal: (map['cashSalesTotal'] as num?)?.toInt() ?? 0,
      creditSalesTotal: (map['creditSalesTotal'] as num?)?.toInt() ?? 0,
      salesTotal: (map['salesTotal'] as num?)?.toInt() ?? 0,
      salesCost: (map['salesCost'] as num?)?.toInt() ?? 0,
      invoiceCount: (map['invoiceCount'] as num?)?.toInt() ?? 0,
      receiptTotal: (map['receiptTotal'] as num?)?.toInt() ?? 0,
      receiptCount: (map['receiptCount'] as num?)?.toInt() ?? 0,
      expensesTotal: (map['expensesTotal'] as num?)?.toInt() ?? 0,
      expensesPaid: (map['expensesPaid'] as num?)?.toInt() ?? 0,
      cashInTotal: (map['cashInTotal'] as num?)?.toInt() ?? 0,
      cashOutTotal: (map['cashOutTotal'] as num?)?.toInt() ?? 0,
      devolutionTotal: (map['devolutionTotal'] as num?)?.toInt() ?? 0,
      creditNoteTotal: (map['creditNoteTotal'] as num?)?.toInt() ?? 0,
      netCashFlow: (map['netCashFlow'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'branchId': branchId,
      'branchName': branchName,
      'cashSalesTotal': cashSalesTotal,
      'creditSalesTotal': creditSalesTotal,
      'salesTotal': salesTotal,
      'salesCost': salesCost,
      'invoiceCount': invoiceCount,
      'receiptTotal': receiptTotal,
      'receiptCount': receiptCount,
      'expensesTotal': expensesTotal,
      'expensesPaid': expensesPaid,
      'cashInTotal': cashInTotal,
      'cashOutTotal': cashOutTotal,
      'devolutionTotal': devolutionTotal,
      'creditNoteTotal': creditNoteTotal,
      'netCashFlow': netCashFlow,
    };
  }
}
