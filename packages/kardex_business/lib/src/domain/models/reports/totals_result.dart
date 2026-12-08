import 'package:kardex_business/src/domain/models/invoice/invoice_model.dart';
import 'package:kardex_business/src/domain/models/receipt/receipt_model.dart';
import 'package:kardex_business/src/domain/models/invoice/invoice_totals.dart';
import 'package:kardex_business/src/domain/models/receipt/receipt_total.dart';
import 'package:kardex_business/src/domain/models/reports/branch_totals_summary.dart';
import 'package:kardex_business/src/domain/models/reports/expense_totals.dart';
import 'package:kardex_business/src/domain/models/shift_cash_movement_model/shift_cash_movement_model.dart';

class TotalsResult {
  TotalsResult({
    this.branchId,
    required this.receipts,
    required this.detailReceipts,
    required this.invoices,
    required this.detailInvoices,
    this.expenses,
    this.shiftCashMovements = const [],
    this.devolutionTotal = 0,
    this.devolutionCount = 0,
    this.creditNoteTotal = 0,
    this.creditNoteCount = 0,
    this.branchBreakdown = const [],
  });

  String? branchId;
  List<ReceiptTotal> receipts;
  List<InvoiceTotals> invoices;
  List<InvoiceInDb> detailInvoices;
  List<ReceiptInDb> detailReceipts;
  final ExpenseTotals? expenses;
  final List<ShiftCashMovementInDb> shiftCashMovements;
  final int devolutionTotal;
  final int devolutionCount;
  final int creditNoteTotal;
  final int creditNoteCount;
  final List<BranchTotalsSummary> branchBreakdown;

  factory TotalsResult.fromJson(Map<String, dynamic> map) {
    return TotalsResult(
      branchId: map['branchId'] as String?,
      receipts:
          (map['receipts'] as List<dynamic>?)?.map((e) => ReceiptTotal.fromJson(e as Map<String, dynamic>)).toList() ??
          [],
      detailReceipts:
          (map['detailReceipts'] as List<dynamic>?)
              ?.map((e) => ReceiptInDb.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      invoices:
          (map['invoices'] as List<dynamic>?)?.map((e) => InvoiceTotals.fromJson(e as Map<String, dynamic>)).toList() ??
          [],
      detailInvoices:
          (map['detailInvoices'] as List<dynamic>?)
              ?.map((e) => InvoiceInDb.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      expenses: map['expenses'] is Map<String, dynamic>
          ? ExpenseTotals.fromJson(map['expenses'] as Map<String, dynamic>)
          : null,
      shiftCashMovements:
          (map['shiftCashMovements'] as List<dynamic>?)
              ?.map((e) => ShiftCashMovementInDb.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      devolutionTotal: (map['devolutionTotal'] as num?)?.toInt() ?? 0,
      devolutionCount: (map['devolutionCount'] as num?)?.toInt() ?? 0,
      creditNoteTotal: (map['creditNoteTotal'] as num?)?.toInt() ?? 0,
      creditNoteCount: (map['creditNoteCount'] as num?)?.toInt() ?? 0,
      branchBreakdown:
          (map['branchBreakdown'] as List<dynamic>?)
              ?.map((e) => BranchTotalsSummary.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (branchId != null) 'branchId': branchId,
      'receipts': receipts.map((e) => e.toJson()).toList(),
      'detailReceipts': detailReceipts.map((e) => e.toJson()).toList(),
      'invoices': invoices.map((e) => e.toJson()).toList(),
      'detailInvoices': detailInvoices.map((e) => e.toJson()).toList(),
      if (expenses != null) 'expenses': expenses!.toJson(),
      'shiftCashMovements': shiftCashMovements.map((e) => e.toJson()).toList(),
      'devolutionTotal': devolutionTotal,
      'devolutionCount': devolutionCount,
      'creditNoteTotal': creditNoteTotal,
      'creditNoteCount': creditNoteCount,
      'branchBreakdown': branchBreakdown.map((e) => e.toJson()).toList(),
    };
  }
}
