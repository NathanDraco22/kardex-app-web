class FiscalSalesReportRow {
  const FiscalSalesReportRow({
    required this.date,
    required this.documentType,
    required this.fiscalNumber,
    required this.cai,
    required this.clientName,
    required this.buyerIdNumber,
    required this.status,
    this.sourceInvoiceFiscalNumber,
    this.branchId,
    this.documentId,
    this.exemptAmount = 0,
    this.exoneratedAmount = 0,
    this.zeroRatedAmount = 0,
    this.taxedBase15 = 0,
    this.taxedBase18 = 0,
    this.isv15 = 0,
    this.isv18 = 0,
    this.totalDiscount = 0,
    this.total = 0,
  });

  final DateTime date;
  final String documentType;
  final String fiscalNumber;
  final String cai;
  final String clientName;
  final String buyerIdNumber;
  final String status;
  final String? sourceInvoiceFiscalNumber;
  final String? branchId;
  final String? documentId;
  final int exemptAmount;
  final int exoneratedAmount;
  final int zeroRatedAmount;
  final int taxedBase15;
  final int taxedBase18;
  final int isv15;
  final int isv18;
  final int totalDiscount;
  final int total;

  bool get isCreditNote => documentType == '06';
  bool get isInvoice => documentType == '01';
  bool get isInvalidated => status.toLowerCase() == 'invalidated';

  factory FiscalSalesReportRow.fromJson(Map<String, dynamic> map) {
    return FiscalSalesReportRow(
      date: _parseDate(map['date']),
      documentType: (map['documentType'] as String?) ?? '01',
      fiscalNumber: (map['fiscalNumber'] as String?) ?? '',
      cai: (map['cai'] as String?) ?? '',
      clientName: (map['clientName'] as String?) ?? 'CONSUMIDOR FINAL',
      buyerIdNumber: (map['buyerIdNumber'] as String?) ?? '',
      status: (map['status'] as String?) ?? 'issued',
      sourceInvoiceFiscalNumber: map['sourceInvoiceFiscalNumber'] as String?,
      branchId: map['branchId'] as String?,
      documentId: (map['id'] ?? map['documentId']) as String?,
      exemptAmount: (map['exemptAmount'] as num?)?.toInt() ?? 0,
      exoneratedAmount: (map['exoneratedAmount'] as num?)?.toInt() ?? 0,
      zeroRatedAmount: (map['zeroRatedAmount'] as num?)?.toInt() ?? 0,
      taxedBase15: (map['taxedBase15'] as num?)?.toInt() ?? 0,
      taxedBase18: (map['taxedBase18'] as num?)?.toInt() ?? 0,
      isv15: (map['isv15'] as num?)?.toInt() ?? 0,
      isv18: (map['isv18'] as num?)?.toInt() ?? 0,
      totalDiscount: (map['totalDiscount'] as num?)?.toInt() ?? 0,
      total: (map['total'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date.millisecondsSinceEpoch,
      'documentType': documentType,
      'fiscalNumber': fiscalNumber,
      'cai': cai,
      'clientName': clientName,
      'buyerIdNumber': buyerIdNumber,
      'status': status,
      if (sourceInvoiceFiscalNumber != null)
        'sourceInvoiceFiscalNumber': sourceInvoiceFiscalNumber,
      if (branchId != null) 'branchId': branchId,
      if (documentId != null) 'id': documentId,
      'exemptAmount': exemptAmount,
      'exoneratedAmount': exoneratedAmount,
      'zeroRatedAmount': zeroRatedAmount,
      'taxedBase15': taxedBase15,
      'taxedBase18': taxedBase18,
      'isv15': isv15,
      'isv18': isv18,
      'totalDiscount': totalDiscount,
      'total': total,
    };
  }
}

class FiscalSalesReportSummary {
  const FiscalSalesReportSummary({
    this.invoicesIssuedCount = 0,
    this.invoicesInvalidatedCount = 0,
    this.creditNotesIssuedCount = 0,
    this.creditNotesInvalidatedCount = 0,
    this.invoicesExemptAmount = 0,
    this.invoicesExoneratedAmount = 0,
    this.invoicesZeroRatedAmount = 0,
    this.invoicesTaxedBase15 = 0,
    this.invoicesTaxedBase18 = 0,
    this.invoicesIsv15 = 0,
    this.invoicesIsv18 = 0,
    this.invoicesTotalDiscount = 0,
    this.invoicesTotal = 0,
    this.creditNotesExemptAmount = 0,
    this.creditNotesExoneratedAmount = 0,
    this.creditNotesZeroRatedAmount = 0,
    this.creditNotesTaxedBase15 = 0,
    this.creditNotesTaxedBase18 = 0,
    this.creditNotesIsv15 = 0,
    this.creditNotesIsv18 = 0,
    this.creditNotesTotalDiscount = 0,
    this.creditNotesTotal = 0,
    this.netExemptAmount = 0,
    this.netExoneratedAmount = 0,
    this.netZeroRatedAmount = 0,
    this.netTaxedBase15 = 0,
    this.netTaxedBase18 = 0,
    this.netIsv15 = 0,
    this.netIsv18 = 0,
    this.netTotalDiscount = 0,
    this.netTotal = 0,
  });

  final int invoicesIssuedCount;
  final int invoicesInvalidatedCount;
  final int creditNotesIssuedCount;
  final int creditNotesInvalidatedCount;

  final int invoicesExemptAmount;
  final int invoicesExoneratedAmount;
  final int invoicesZeroRatedAmount;
  final int invoicesTaxedBase15;
  final int invoicesTaxedBase18;
  final int invoicesIsv15;
  final int invoicesIsv18;
  final int invoicesTotalDiscount;
  final int invoicesTotal;

  final int creditNotesExemptAmount;
  final int creditNotesExoneratedAmount;
  final int creditNotesZeroRatedAmount;
  final int creditNotesTaxedBase15;
  final int creditNotesTaxedBase18;
  final int creditNotesIsv15;
  final int creditNotesIsv18;
  final int creditNotesTotalDiscount;
  final int creditNotesTotal;

  final int netExemptAmount;
  final int netExoneratedAmount;
  final int netZeroRatedAmount;
  final int netTaxedBase15;
  final int netTaxedBase18;
  final int netIsv15;
  final int netIsv18;
  final int netTotalDiscount;
  final int netTotal;

  int get netTaxedSales => netTaxedBase15 + netTaxedBase18;

  factory FiscalSalesReportSummary.fromJson(Map<String, dynamic> map) {
    return FiscalSalesReportSummary(
      invoicesIssuedCount: (map['invoicesIssuedCount'] as num?)?.toInt() ?? 0,
      invoicesInvalidatedCount:
          (map['invoicesInvalidatedCount'] as num?)?.toInt() ?? 0,
      creditNotesIssuedCount:
          (map['creditNotesIssuedCount'] as num?)?.toInt() ?? 0,
      creditNotesInvalidatedCount:
          (map['creditNotesInvalidatedCount'] as num?)?.toInt() ?? 0,
      invoicesExemptAmount:
          ((map['invoicesExempt'] ?? map['invoicesExemptAmount']) as num?)
                  ?.toInt() ??
              0,
      invoicesExoneratedAmount:
          ((map['invoicesExonerated'] ?? map['invoicesExoneratedAmount'])
                      as num?)
                  ?.toInt() ??
              0,
      invoicesZeroRatedAmount:
          ((map['invoicesZeroRated'] ?? map['invoicesZeroRatedAmount']) as num?)
                  ?.toInt() ??
              0,
      invoicesTaxedBase15: (map['invoicesTaxedBase15'] as num?)?.toInt() ?? 0,
      invoicesTaxedBase18: (map['invoicesTaxedBase18'] as num?)?.toInt() ?? 0,
      invoicesIsv15: (map['invoicesIsv15'] as num?)?.toInt() ?? 0,
      invoicesIsv18: (map['invoicesIsv18'] as num?)?.toInt() ?? 0,
      invoicesTotalDiscount:
          ((map['invoicesDiscount'] ?? map['invoicesTotalDiscount']) as num?)
                  ?.toInt() ??
              0,
      invoicesTotal: (map['invoicesTotal'] as num?)?.toInt() ?? 0,
      creditNotesExemptAmount:
          ((map['creditNotesExempt'] ?? map['creditNotesExemptAmount']) as num?)
                  ?.toInt() ??
              0,
      creditNotesExoneratedAmount:
          ((map['creditNotesExonerated'] ?? map['creditNotesExoneratedAmount'])
                      as num?)
                  ?.toInt() ??
              0,
      creditNotesZeroRatedAmount:
          ((map['creditNotesZeroRated'] ?? map['creditNotesZeroRatedAmount'])
                      as num?)
                  ?.toInt() ??
              0,
      creditNotesTaxedBase15:
          (map['creditNotesTaxedBase15'] as num?)?.toInt() ?? 0,
      creditNotesTaxedBase18:
          (map['creditNotesTaxedBase18'] as num?)?.toInt() ?? 0,
      creditNotesIsv15: (map['creditNotesIsv15'] as num?)?.toInt() ?? 0,
      creditNotesIsv18: (map['creditNotesIsv18'] as num?)?.toInt() ?? 0,
      creditNotesTotalDiscount:
          ((map['creditNotesDiscount'] ?? map['creditNotesTotalDiscount'])
                      as num?)
                  ?.toInt() ??
              0,
      creditNotesTotal: (map['creditNotesTotal'] as num?)?.toInt() ?? 0,
      netExemptAmount:
          ((map['netExempt'] ?? map['netExemptAmount']) as num?)?.toInt() ?? 0,
      netExoneratedAmount:
          ((map['netExonerated'] ?? map['netExoneratedAmount']) as num?)
                  ?.toInt() ??
              0,
      netZeroRatedAmount:
          ((map['netZeroRated'] ?? map['netZeroRatedAmount']) as num?)
                  ?.toInt() ??
              0,
      netTaxedBase15: (map['netTaxedBase15'] as num?)?.toInt() ?? 0,
      netTaxedBase18: (map['netTaxedBase18'] as num?)?.toInt() ?? 0,
      netIsv15: (map['netIsv15'] as num?)?.toInt() ?? 0,
      netIsv18: (map['netIsv18'] as num?)?.toInt() ?? 0,
      netTotalDiscount:
          ((map['netDiscount'] ?? map['netTotalDiscount']) as num?)?.toInt() ??
              0,
      netTotal: (map['netTotal'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'invoicesIssuedCount': invoicesIssuedCount,
      'invoicesInvalidatedCount': invoicesInvalidatedCount,
      'creditNotesIssuedCount': creditNotesIssuedCount,
      'creditNotesInvalidatedCount': creditNotesInvalidatedCount,
      'invoicesExempt': invoicesExemptAmount,
      'invoicesExonerated': invoicesExoneratedAmount,
      'invoicesZeroRated': invoicesZeroRatedAmount,
      'invoicesTaxedBase15': invoicesTaxedBase15,
      'invoicesTaxedBase18': invoicesTaxedBase18,
      'invoicesIsv15': invoicesIsv15,
      'invoicesIsv18': invoicesIsv18,
      'invoicesDiscount': invoicesTotalDiscount,
      'invoicesTotal': invoicesTotal,
      'creditNotesExempt': creditNotesExemptAmount,
      'creditNotesExonerated': creditNotesExoneratedAmount,
      'creditNotesZeroRated': creditNotesZeroRatedAmount,
      'creditNotesTaxedBase15': creditNotesTaxedBase15,
      'creditNotesTaxedBase18': creditNotesTaxedBase18,
      'creditNotesIsv15': creditNotesIsv15,
      'creditNotesIsv18': creditNotesIsv18,
      'creditNotesDiscount': creditNotesTotalDiscount,
      'creditNotesTotal': creditNotesTotal,
      'netExempt': netExemptAmount,
      'netExonerated': netExoneratedAmount,
      'netZeroRated': netZeroRatedAmount,
      'netTaxedBase15': netTaxedBase15,
      'netTaxedBase18': netTaxedBase18,
      'netIsv15': netIsv15,
      'netIsv18': netIsv18,
      'netDiscount': netTotalDiscount,
      'netTotal': netTotal,
    };
  }
}

class FiscalSalesReport {
  const FiscalSalesReport({
    required this.startDate,
    required this.endDate,
    this.branchId,
    this.documentType,
    this.includeInvalidated = true,
    this.currencyCode = 'HNL',
    this.rows = const [],
    this.summary = const FiscalSalesReportSummary(),
  });

  final DateTime startDate;
  final DateTime endDate;
  final String? branchId;
  final String? documentType;
  final bool includeInvalidated;
  final String currencyCode;
  final List<FiscalSalesReportRow> rows;
  final FiscalSalesReportSummary summary;

  factory FiscalSalesReport.fromJson(Map<String, dynamic> map) {
    return FiscalSalesReport(
      startDate: _parseDate(map['startDate']),
      endDate: _parseDate(map['endDate']),
      branchId: map['branchId'] as String?,
      documentType: map['documentType'] as String?,
      includeInvalidated: (map['includeInvalidated'] as bool?) ?? true,
      currencyCode: (map['currencyCode'] as String?) ?? 'HNL',
      rows: (map['rows'] as List<dynamic>?)
              ?.map(
                (e) => FiscalSalesReportRow.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
      summary: map['summary'] is Map<String, dynamic>
          ? FiscalSalesReportSummary.fromJson(
              map['summary'] as Map<String, dynamic>,
            )
          : const FiscalSalesReportSummary(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'startDate': startDate.millisecondsSinceEpoch,
      'endDate': endDate.millisecondsSinceEpoch,
      if (branchId != null) 'branchId': branchId,
      if (documentType != null) 'documentType': documentType,
      'includeInvalidated': includeInvalidated,
      'currencyCode': currencyCode,
      'rows': rows.map((e) => e.toJson()).toList(),
      'summary': summary.toJson(),
    };
  }
}

DateTime _parseDate(dynamic value) {
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value);
  }
  if (value is num) {
    return DateTime.fromMillisecondsSinceEpoch(value.toInt());
  }
  if (value is String) {
    final parsedInt = int.tryParse(value);
    if (parsedInt != null) {
      return DateTime.fromMillisecondsSinceEpoch(parsedInt);
    }
    return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
  }
  return DateTime.fromMillisecondsSinceEpoch(0);
}
