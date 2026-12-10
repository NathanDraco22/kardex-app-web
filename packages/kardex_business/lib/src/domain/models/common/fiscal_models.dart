/// País fiscal configurado en el sistema o documento.
enum FiscalCountry {
  none('NONE'),
  hn('HN'),
  sv('SV');

  const FiscalCountry(this.apiValue);

  final String apiValue;

  static FiscalCountry? tryFromApi(String? value) {
    if (value == null) return null;
    for (final item in FiscalCountry.values) {
      if (item.apiValue == value) return item;
    }
    return null;
  }
}

/// Régimen fiscal aplicable.
enum FiscalRegime {
  none('none'),
  hondurasSar('hondurasSar'),
  elSalvadorDte('elSalvadorDte');

  const FiscalRegime(this.apiValue);

  final String apiValue;

  static FiscalRegime? tryFromApi(String? value) {
    if (value == null) return null;
    for (final item in FiscalRegime.values) {
      if (item.apiValue == value) return item;
    }
    return null;
  }
}

/// Estado fiscal de una factura o documento electrónico.
enum FiscalStatus {
  notApplicable('notApplicable'),
  issued('issued'),
  pendingContingency('pendingContingency'),
  rejected('rejected'),
  invalidated('invalidated');

  const FiscalStatus(this.apiValue);

  final String apiValue;

  static FiscalStatus? tryFromApi(String? value) {
    if (value == null) return null;
    for (final item in FiscalStatus.values) {
      if (item.apiValue == value) return item;
    }
    return null;
  }
}

/// Categoría tributaria de un producto en el catálogo.
enum ProductTaxCategory {
  taxed('taxed'),
  exempt('exempt'),
  nonSubject('nonSubject'),
  zeroRate('zeroRate');

  const ProductTaxCategory(this.apiValue);

  final String apiValue;

  static ProductTaxCategory tryFromApi(String? value) {
    if (value == null) return ProductTaxCategory.taxed;
    for (final item in ProductTaxCategory.values) {
      if (item.apiValue == value) return item;
    }
    return ProductTaxCategory.taxed;
  }

  /// Convierte la categoría tributaria de catálogo en la categoría de línea de venta.
  TaxCategory toSaleTaxCategory() {
    switch (this) {
      case ProductTaxCategory.taxed:
        return TaxCategory.taxed;
      case ProductTaxCategory.exempt:
        return TaxCategory.exempt;
      case ProductTaxCategory.nonSubject:
        return TaxCategory.nonSubject;
      case ProductTaxCategory.zeroRate:
        return TaxCategory.zeroRate;
    }
  }
}

/// Categoría tributaria de una línea de venta.
enum TaxCategory {
  taxed('taxed'),
  exempt('exempt'),
  exonerated('exonerated'),
  nonSubject('nonSubject'),
  zeroRate('zeroRate');

  const TaxCategory(this.apiValue);

  final String apiValue;

  static TaxCategory? tryFromApi(String? value) {
    if (value == null) return null;
    for (final item in TaxCategory.values) {
      if (item.apiValue == value) return item;
    }
    return null;
  }
}

/// Línea de desglose de impuesto por tasa (montos en centavos).
class FiscalTaxLine {
  final double rate;
  final int baseAmount;
  final int taxAmount;

  const FiscalTaxLine({
    this.rate = 0.0,
    this.baseAmount = 0,
    this.taxAmount = 0,
  });

  factory FiscalTaxLine.fromJson(Map<String, dynamic> json) {
    return FiscalTaxLine(
      rate: (json['rate'] as num?)?.toDouble() ?? 0.0,
      baseAmount: (json['baseAmount'] as num?)?.toInt() ?? 0,
      taxAmount: (json['taxAmount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'rate': rate,
    'baseAmount': baseAmount,
    'taxAmount': taxAmount,
  };

  @override
  bool operator ==(Object other) {
    return other is FiscalTaxLine &&
        other.rate == rate &&
        other.baseAmount == baseAmount &&
        other.taxAmount == taxAmount;
  }

  @override
  int get hashCode => Object.hash(rate, baseAmount, taxAmount);
}

/// Desglose fiscal de impuestos de una factura (montos en centavos).
class FiscalTaxBreakdown {
  static const FiscalTaxBreakdown empty = FiscalTaxBreakdown();

  final List<FiscalTaxLine> taxLines;
  final int exemptAmount;
  final int exoneratedAmount;
  final int nonSubjectAmount;
  final int zeroRateAmount;
  final int totalTax;
  final int withheldTax;
  final int perceivedTax;

  const FiscalTaxBreakdown({
    this.taxLines = const [],
    this.exemptAmount = 0,
    this.exoneratedAmount = 0,
    this.nonSubjectAmount = 0,
    this.zeroRateAmount = 0,
    this.totalTax = 0,
    this.withheldTax = 0,
    this.perceivedTax = 0,
  });

  factory FiscalTaxBreakdown.fromJson(Map<String, dynamic> json) {
    return FiscalTaxBreakdown(
      taxLines: (json['taxLines'] as List?)
              ?.map(
                (e) =>
                    FiscalTaxLine.fromJson(Map<String, dynamic>.from(e as Map)),
              )
              .toList() ??
          const [],
      exemptAmount: (json['exemptAmount'] as num?)?.toInt() ?? 0,
      exoneratedAmount: (json['exoneratedAmount'] as num?)?.toInt() ?? 0,
      nonSubjectAmount: (json['nonSubjectAmount'] as num?)?.toInt() ?? 0,
      zeroRateAmount: (json['zeroRateAmount'] as num?)?.toInt() ?? 0,
      totalTax: (json['totalTax'] as num?)?.toInt() ?? 0,
      withheldTax: (json['withheldTax'] as num?)?.toInt() ?? 0,
      perceivedTax: (json['perceivedTax'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'taxLines': taxLines.map((e) => e.toJson()).toList(),
    'exemptAmount': exemptAmount,
    'exoneratedAmount': exoneratedAmount,
    'nonSubjectAmount': nonSubjectAmount,
    'zeroRateAmount': zeroRateAmount,
    'totalTax': totalTax,
    'withheldTax': withheldTax,
    'perceivedTax': perceivedTax,
  };
}

/// Metadatos fiscales adjuntos a una factura.
class InvoiceFiscalData {
  final String country;
  final String regime;
  final String documentType;
  final FiscalStatus fiscalStatus;
  final String fiscalNumber;
  final String? currencyCode;
  final double? exchangeRateAtIssue;
  final FiscalTaxBreakdown taxBreakdown;
  final Map<String, dynamic> props;

  const InvoiceFiscalData({
    this.country = 'NONE',
    this.regime = 'none',
    this.documentType = '',
    this.fiscalStatus = FiscalStatus.notApplicable,
    this.fiscalNumber = '',
    this.currencyCode,
    this.exchangeRateAtIssue,
    this.taxBreakdown = FiscalTaxBreakdown.empty,
    this.props = const {},
  });

  factory InvoiceFiscalData.fromJson(Map<String, dynamic> json) {
    return InvoiceFiscalData(
      country: json['country'] as String? ?? 'NONE',
      regime: json['regime'] as String? ?? 'none',
      documentType: json['documentType'] as String? ?? '',
      fiscalStatus:
          FiscalStatus.tryFromApi(json['fiscalStatus'] as String?) ??
          FiscalStatus.notApplicable,
      fiscalNumber: json['fiscalNumber'] as String? ?? '',
      currencyCode: json['currencyCode'] as String?,
      exchangeRateAtIssue: (json['exchangeRateAtIssue'] as num?)?.toDouble(),
      taxBreakdown: json['taxBreakdown'] is Map
          ? FiscalTaxBreakdown.fromJson(
              Map<String, dynamic>.from(json['taxBreakdown'] as Map),
            )
          : FiscalTaxBreakdown.empty,
      props: json['props'] is Map
          ? Map<String, dynamic>.from(json['props'] as Map)
          : const {},
    );
  }

  Map<String, dynamic> toJson() => {
    'country': country,
    'regime': regime,
    'documentType': documentType,
    'fiscalStatus': fiscalStatus.apiValue,
    'fiscalNumber': fiscalNumber,
    if (currencyCode != null) 'currencyCode': currencyCode,
    if (exchangeRateAtIssue != null)
      'exchangeRateAtIssue': exchangeRateAtIssue,
    'taxBreakdown': taxBreakdown.toJson(),
    if (props.isNotEmpty) 'props': props,
  };
}
