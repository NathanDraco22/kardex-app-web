import 'dart:math' as math;

import 'package:kardex_business/src/domain/models/common/sale_item_model.dart';
import 'package:kardex_business/src/domain/models/credit_note/credit_note.dart';
import 'package:kardex_business/src/domain/models/devolution/devolution.dart';
import 'package:kardex_business/src/tools/unit_display_formatter.dart';

/// Estado de devolución de una línea individual de factura.
enum InvoiceItemReturnKind { none, partial, full }

class InvoiceItemReturnStatus {
  const InvoiceItemReturnStatus({
    required this.kind,
    required this.returnedBaseQuantity,
    required this.formattedReturnedQuantity,
  });

  static const none = InvoiceItemReturnStatus(
    kind: InvoiceItemReturnKind.none,
    returnedBaseQuantity: 0,
    formattedReturnedQuantity: '0',
  );

  final InvoiceItemReturnKind kind;
  final int returnedBaseQuantity;
  final String formattedReturnedQuantity;

  bool get isFullyReturned => kind == InvoiceItemReturnKind.full;
  bool get isPartiallyReturned => kind == InvoiceItemReturnKind.partial;
  bool get hasReturned => kind != InvoiceItemReturnKind.none;
}

/// Resumen calculado de devoluciones y notas de crédito vinculadas a una factura.
class InvoiceReturnsSummary {
  const InvoiceReturnsSummary({
    required this.confirmedDevolutions,
    required this.confirmedDevolutionsTotal,
    required this.pendingDevolutions,
    required this.approvedCreditNotes,
    required this.creditNotesTotal,
    required this.pendingApprovalCreditNotes,
    required this.netInvoiceTotal,
  });

  final List<DevolutionInDb> confirmedDevolutions;
  final int confirmedDevolutionsTotal;
  final List<DevolutionInDb> pendingDevolutions;
  final List<CreditNoteInDb> approvedCreditNotes;
  final int creditNotesTotal;
  final List<CreditNoteInDb> pendingApprovalCreditNotes;
  final int netInvoiceTotal;

  bool get hasConfirmedReturns =>
      confirmedDevolutions.isNotEmpty || approvedCreditNotes.isNotEmpty;
}

/// Política pura que consolida las devoluciones confirmadas/aplicadas y
/// notas de crédito aprobadas/confirmadas para una factura.
class InvoiceReturnsSummaryPolicy {
  const InvoiceReturnsSummaryPolicy._();

  static InvoiceReturnsSummary compute({
    required int invoiceTotal,
    List<DevolutionInDb> devolutions = const [],
    List<CreditNoteInDb> creditNotes = const [],
  }) {
    final visibleCreditNotes = creditNotes
        .where(
          (cn) =>
              cn.status != CreditNoteStatus.rejected &&
              cn.status != CreditNoteStatus.cancelled,
        )
        .toList();

    final approvedCreditNotes = visibleCreditNotes
        .where(
          (cn) =>
              cn.status == CreditNoteStatus.approved ||
              cn.status == CreditNoteStatus.confirmed,
        )
        .toList();

    final creditNotesTotal = approvedCreditNotes.fold<int>(
      0,
      (sum, cn) => sum + cn.total,
    );

    final pendingApprovalCreditNotes = visibleCreditNotes
        .where(
          (cn) =>
              cn.status == CreditNoteStatus.emitted ||
              cn.status == CreditNoteStatus.open,
        )
        .toList();

    final confirmedDevolutions = devolutions
        .where(
          (d) =>
              d.status == DevolutionStatus.confirmed ||
              d.status == DevolutionStatus.applied,
        )
        .toList();

    final confirmedDevolutionsTotal = confirmedDevolutions.fold<int>(
      0,
      (sum, d) => sum + d.total,
    );

    final pendingDevolutions = devolutions
        .where((d) => d.status == DevolutionStatus.open)
        .toList();

    final rawNet =
        invoiceTotal - confirmedDevolutionsTotal - creditNotesTotal;
    final netInvoiceTotal = rawNet > 0 ? rawNet : 0;

    return InvoiceReturnsSummary(
      confirmedDevolutions: confirmedDevolutions,
      confirmedDevolutionsTotal: confirmedDevolutionsTotal,
      pendingDevolutions: pendingDevolutions,
      approvedCreditNotes: approvedCreditNotes,
      creditNotesTotal: creditNotesTotal,
      pendingApprovalCreditNotes: pendingApprovalCreditNotes,
      netInvoiceTotal: netInvoiceTotal,
    );
  }

  /// Calcula el estado de devolución (ninguno, parcial o total) para cada
  /// línea de [saleItems] usando devoluciones confirmadas/aplicadas y notas de
  /// crédito por devolución aprobadas/confirmadas.
  static List<InvoiceItemReturnStatus> computeItemStatuses({
    required List<SaleItem> saleItems,
    List<DevolutionInDb> confirmedDevolutions = const [],
    List<CreditNoteInDb> approvedCreditNotes = const [],
  }) {
    if (saleItems.isEmpty) return const [];

    final returnedByIndex = List<int>.filled(saleItems.length, 0);
    final legacyByProductId = <String, int>{};

    void accumulateReturnedItems(List<SaleItem> items) {
      for (final item in items) {
        final qty = (item.quantity + item.bonQuantity).abs();
        if (qty <= 0) continue;

        final idx = item.invoiceItemIndex;
        if (idx != null && idx >= 0 && idx < saleItems.length) {
          returnedByIndex[idx] += qty;
        } else {
          legacyByProductId[item.product.id] =
              (legacyByProductId[item.product.id] ?? 0) + qty;
        }
      }
    }

    for (final dev in confirmedDevolutions) {
      if (dev.status == DevolutionStatus.confirmed ||
          dev.status == DevolutionStatus.applied) {
        accumulateReturnedItems(dev.returnedItems);
      }
    }

    for (final cn in approvedCreditNotes) {
      if ((cn.status == CreditNoteStatus.approved ||
              cn.status == CreditNoteStatus.confirmed) &&
          cn.type == CreditNoteType.devolution &&
          cn.returnedItems.isNotEmpty) {
        accumulateReturnedItems(cn.returnedItems);
      }
    }

    if (legacyByProductId.isNotEmpty) {
      for (var i = 0; i < saleItems.length; i++) {
        final productId = saleItems[i].product.id;
        final pendingLegacy = legacyByProductId[productId] ?? 0;
        if (pendingLegacy <= 0) continue;

        final itemCapacity =
            math.max(0, saleItems[i].quantity + saleItems[i].bonQuantity);
        final remainingCapacity =
            math.max(0, itemCapacity - returnedByIndex[i]);
        if (remainingCapacity <= 0) continue;

        final assign = math.min(pendingLegacy, remainingCapacity);
        returnedByIndex[i] += assign;
        legacyByProductId[productId] = pendingLegacy - assign;
      }
    }

    return List<InvoiceItemReturnStatus>.generate(saleItems.length, (i) {
      final item = saleItems[i];
      final itemTotalBase = math.max(0, item.quantity + item.bonQuantity);
      final returnedBase = math.min(itemTotalBase, returnedByIndex[i]);
      if (returnedBase <= 0 || itemTotalBase <= 0) {
        return InvoiceItemReturnStatus.none;
      }

      final kind = returnedBase >= itemTotalBase
          ? InvoiceItemReturnKind.full
          : InvoiceItemReturnKind.partial;

      final formatted = UnitDisplayFormatter.formatUnitQuantity(
        baseQuantity: returnedBase,
        conversionFactor: item.conversionFactor,
        selectedUnitName: item.selectedUnitName ?? item.product.unitName,
        standardUnitName: item.standardUnitName,
        standardUnitFactor: item.standardUnitFactor,
      ).quantityText;

      return InvoiceItemReturnStatus(
        kind: kind,
        returnedBaseQuantity: returnedBase,
        formattedReturnedQuantity: formatted,
      );
    });
  }
}
