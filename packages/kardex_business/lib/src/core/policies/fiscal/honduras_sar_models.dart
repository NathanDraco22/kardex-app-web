/// Tipo de comprador para facturación bajo el régimen Honduras SAR.
enum HondurasBuyerType {
  finalConsumer('finalConsumer'),
  taxpayer('taxpayer'),
  exonerated('exonerated');

  const HondurasBuyerType(this.apiValue);

  final String apiValue;

  static HondurasBuyerType? tryFromApi(String? value) {
    if (value == null) return null;
    for (final item in HondurasBuyerType.values) {
      if (item.apiValue == value) return item;
    }
    return null;
  }
}

/// Tipo de documento de identificación del comprador bajo Honduras SAR.
enum HondurasBuyerIdType {
  none(''),
  rtn('RTN'),
  dni('DNI'),
  pasaporte('PASAPORTE'),
  carnetResidente('CARNET_RESIDENTE');

  const HondurasBuyerIdType(this.apiValue);

  final String apiValue;

  static HondurasBuyerIdType? tryFromApi(String? value) {
    if (value == null) return null;
    for (final item in HondurasBuyerIdType.values) {
      if (item.apiValue == value) return item;
    }
    return null;
  }
}

/// Propiedades del emisor para el régimen fiscal Honduras SAR.
class HondurasEmisorProps {
  final String legalName;
  final String commercialName;
  final String rtn;
  final String headquartersAddress;
  final String email;
  final String phone;
  final double defaultTaxRate;
  final int lowRangeAlertThreshold;
  final int expiringDaysAlertThreshold;

  const HondurasEmisorProps({
    this.legalName = '',
    this.commercialName = '',
    this.rtn = '',
    this.headquartersAddress = '',
    this.email = '',
    this.phone = '',
    this.defaultTaxRate = 15.0,
    this.lowRangeAlertThreshold = 50,
    this.expiringDaysAlertThreshold = 15,
  });

  factory HondurasEmisorProps.fromMap(Map<String, dynamic> map) {
    return HondurasEmisorProps(
      legalName: map['legalName'] as String? ?? '',
      commercialName: map['commercialName'] as String? ?? '',
      rtn: map['rtn'] as String? ?? '',
      headquartersAddress: map['headquartersAddress'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      defaultTaxRate: (map['defaultTaxRate'] as num?)?.toDouble() ?? 15.0,
      lowRangeAlertThreshold:
          (map['lowRangeAlertThreshold'] as num?)?.toInt() ?? 50,
      expiringDaysAlertThreshold:
          (map['expiringDaysAlertThreshold'] as num?)?.toInt() ?? 15,
    );
  }

  Map<String, dynamic> toMap() => {
    'legalName': legalName,
    'commercialName': commercialName,
    'rtn': rtn,
    'headquartersAddress': headquartersAddress,
    'email': email,
    'phone': phone,
    'defaultTaxRate': defaultTaxRate,
    'lowRangeAlertThreshold': lowRangeAlertThreshold,
    'expiringDaysAlertThreshold': expiringDaysAlertThreshold,
  };

  HondurasEmisorProps copyWith({
    String? legalName,
    String? commercialName,
    String? rtn,
    String? headquartersAddress,
    String? email,
    String? phone,
    double? defaultTaxRate,
    int? lowRangeAlertThreshold,
    int? expiringDaysAlertThreshold,
  }) {
    return HondurasEmisorProps(
      legalName: legalName ?? this.legalName,
      commercialName: commercialName ?? this.commercialName,
      rtn: rtn ?? this.rtn,
      headquartersAddress: headquartersAddress ?? this.headquartersAddress,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      defaultTaxRate: defaultTaxRate ?? this.defaultTaxRate,
      lowRangeAlertThreshold:
          lowRangeAlertThreshold ?? this.lowRangeAlertThreshold,
      expiringDaysAlertThreshold:
          expiringDaysAlertThreshold ?? this.expiringDaysAlertThreshold,
    );
  }
}

/// Propiedades fiscales SAR asociadas a un documento emitido.
class HondurasSarProps {
  final String cai;
  final String authorizedRangeStart;
  final String authorizedRangeEnd;
  final String emissionDeadline;
  final HondurasBuyerType buyerType;
  final HondurasBuyerIdType buyerIdType;
  final String buyerIdNumber;
  final String exemptPurchaseOrderNumber;
  final String exoneratedRegistryNumber;
  final String sagRegistryNumber;
  final String? sourceInvoiceFiscalNumber;
  final String? sourceInvoiceCai;
  final int? sourceInvoiceDate;
  final String? creditNoteReason;

  const HondurasSarProps({
    this.cai = '',
    this.authorizedRangeStart = '',
    this.authorizedRangeEnd = '',
    this.emissionDeadline = '',
    this.buyerType = HondurasBuyerType.finalConsumer,
    this.buyerIdType = HondurasBuyerIdType.none,
    this.buyerIdNumber = '',
    this.exemptPurchaseOrderNumber = '',
    this.exoneratedRegistryNumber = '',
    this.sagRegistryNumber = '',
    this.sourceInvoiceFiscalNumber,
    this.sourceInvoiceCai,
    this.sourceInvoiceDate,
    this.creditNoteReason,
  });

  factory HondurasSarProps.fromMap(Map<String, dynamic> map) {
    return HondurasSarProps(
      cai: map['cai'] as String? ?? '',
      authorizedRangeStart: map['authorizedRangeStart'] as String? ?? '',
      authorizedRangeEnd: map['authorizedRangeEnd'] as String? ?? '',
      emissionDeadline: map['emissionDeadline'] as String? ?? '',
      buyerType:
          HondurasBuyerType.tryFromApi(map['buyerType'] as String?) ??
          HondurasBuyerType.finalConsumer,
      buyerIdType:
          HondurasBuyerIdType.tryFromApi(map['buyerIdType'] as String?) ??
          HondurasBuyerIdType.none,
      buyerIdNumber: map['buyerIdNumber'] as String? ?? '',
      exemptPurchaseOrderNumber:
          map['exemptPurchaseOrderNumber'] as String? ?? '',
      exoneratedRegistryNumber:
          map['exoneratedRegistryNumber'] as String? ?? '',
      sagRegistryNumber: map['sagRegistryNumber'] as String? ?? '',
      sourceInvoiceFiscalNumber: map['sourceInvoiceFiscalNumber'] as String?,
      sourceInvoiceCai: map['sourceInvoiceCai'] as String?,
      sourceInvoiceDate: (map['sourceInvoiceDate'] as num?)?.toInt(),
      creditNoteReason: map['creditNoteReason'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'cai': cai,
    'authorizedRangeStart': authorizedRangeStart,
    'authorizedRangeEnd': authorizedRangeEnd,
    'emissionDeadline': emissionDeadline,
    'buyerType': buyerType.apiValue,
    'buyerIdType': buyerIdType.apiValue,
    'buyerIdNumber': buyerIdNumber,
    'exemptPurchaseOrderNumber': exemptPurchaseOrderNumber,
    'exoneratedRegistryNumber': exoneratedRegistryNumber,
    'sagRegistryNumber': sagRegistryNumber,
    if (sourceInvoiceFiscalNumber != null)
      'sourceInvoiceFiscalNumber': sourceInvoiceFiscalNumber,
    if (sourceInvoiceCai != null) 'sourceInvoiceCai': sourceInvoiceCai,
    if (sourceInvoiceDate != null) 'sourceInvoiceDate': sourceInvoiceDate,
    if (creditNoteReason != null) 'creditNoteReason': creditNoteReason,
  };

  HondurasSarProps copyWith({
    String? cai,
    String? authorizedRangeStart,
    String? authorizedRangeEnd,
    String? emissionDeadline,
    HondurasBuyerType? buyerType,
    HondurasBuyerIdType? buyerIdType,
    String? buyerIdNumber,
    String? exemptPurchaseOrderNumber,
    String? exoneratedRegistryNumber,
    String? sagRegistryNumber,
    String? sourceInvoiceFiscalNumber,
    String? sourceInvoiceCai,
    int? sourceInvoiceDate,
    String? creditNoteReason,
  }) {
    return HondurasSarProps(
      cai: cai ?? this.cai,
      authorizedRangeStart: authorizedRangeStart ?? this.authorizedRangeStart,
      authorizedRangeEnd: authorizedRangeEnd ?? this.authorizedRangeEnd,
      emissionDeadline: emissionDeadline ?? this.emissionDeadline,
      buyerType: buyerType ?? this.buyerType,
      buyerIdType: buyerIdType ?? this.buyerIdType,
      buyerIdNumber: buyerIdNumber ?? this.buyerIdNumber,
      exemptPurchaseOrderNumber:
          exemptPurchaseOrderNumber ?? this.exemptPurchaseOrderNumber,
      exoneratedRegistryNumber:
          exoneratedRegistryNumber ?? this.exoneratedRegistryNumber,
      sagRegistryNumber: sagRegistryNumber ?? this.sagRegistryNumber,
      sourceInvoiceFiscalNumber:
          sourceInvoiceFiscalNumber ?? this.sourceInvoiceFiscalNumber,
      sourceInvoiceCai: sourceInvoiceCai ?? this.sourceInvoiceCai,
      sourceInvoiceDate: sourceInvoiceDate ?? this.sourceInvoiceDate,
      creditNoteReason: creditNoteReason ?? this.creditNoteReason,
    );
  }
}

/// Propiedades fiscales SAR almacenadas en un cliente.
class HondurasClientFiscalProps {
  final HondurasBuyerType buyerType;
  final HondurasBuyerIdType idType;
  final String exoneratedRegistryNumber;
  final String sagRegistryNumber;

  const HondurasClientFiscalProps({
    this.buyerType = HondurasBuyerType.finalConsumer,
    this.idType = HondurasBuyerIdType.none,
    this.exoneratedRegistryNumber = '',
    this.sagRegistryNumber = '',
  });

  factory HondurasClientFiscalProps.fromMap(Map<String, dynamic> map) {
    return HondurasClientFiscalProps(
      buyerType:
          HondurasBuyerType.tryFromApi(map['buyerType'] as String?) ??
          HondurasBuyerType.finalConsumer,
      idType:
          HondurasBuyerIdType.tryFromApi(map['idType'] as String?) ??
          HondurasBuyerIdType.none,
      exoneratedRegistryNumber:
          map['exoneratedRegistryNumber'] as String? ?? '',
      sagRegistryNumber: map['sagRegistryNumber'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
    'buyerType': buyerType.apiValue,
    'idType': idType.apiValue,
    'exoneratedRegistryNumber': exoneratedRegistryNumber,
    'sagRegistryNumber': sagRegistryNumber,
  };

  HondurasClientFiscalProps copyWith({
    HondurasBuyerType? buyerType,
    HondurasBuyerIdType? idType,
    String? exoneratedRegistryNumber,
    String? sagRegistryNumber,
  }) {
    return HondurasClientFiscalProps(
      buyerType: buyerType ?? this.buyerType,
      idType: idType ?? this.idType,
      exoneratedRegistryNumber:
          exoneratedRegistryNumber ?? this.exoneratedRegistryNumber,
      sagRegistryNumber: sagRegistryNumber ?? this.sagRegistryNumber,
    );
  }
}

/// Formatea un número fiscal SAR Honduras: `EEE-PPP-TT-SSSSSSSS`.
String formatHondurasFiscalNumber(
  String establishmentCode,
  String emissionPointCode,
  String documentType,
  int sequence,
) {
  final est = int.parse(establishmentCode.trim()).toString().padLeft(3, '0');
  final pto = int.parse(emissionPointCode.trim()).toString().padLeft(3, '0');
  final doc = int.parse(documentType.trim()).toString().padLeft(2, '0');
  final seq = sequence.toString().padLeft(8, '0');
  return '$est-$pto-$doc-$seq';
}
