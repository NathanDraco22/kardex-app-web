/// Estado operativo de una autorización fiscal (CAI / rango SAR).
enum FiscalAuthorizationStatus {
  active('active'),
  next('next'),
  exhausted('exhausted'),
  expired('expired'),
  suspended('suspended');

  const FiscalAuthorizationStatus(this.apiValue);

  final String apiValue;

  static FiscalAuthorizationStatus? tryFromApi(String? value) {
    if (value == null) return null;
    for (final item in FiscalAuthorizationStatus.values) {
      if (item.apiValue == value) return item;
    }
    return null;
  }
}

/// Autorización fiscal (CAI / rango autorizado) almacenada en base de datos.
class FiscalAuthorizationInDb {
  final String id;
  final String branchId;
  final String documentType;
  final String cai;
  final String establishmentCode;
  final String emissionPointCode;
  final int rangeStart;
  final int rangeEnd;
  final int currentSequence;
  final String emissionDeadline;
  final FiscalAuthorizationStatus status;
  final int? lastReconciledAt;
  final String? reconciliationNote;
  final int createdAt;
  final int? updatedAt;

  const FiscalAuthorizationInDb({
    required this.id,
    required this.branchId,
    this.documentType = '01',
    required this.cai,
    required this.establishmentCode,
    required this.emissionPointCode,
    required this.rangeStart,
    required this.rangeEnd,
    this.currentSequence = 0,
    required this.emissionDeadline,
    this.status = FiscalAuthorizationStatus.next,
    this.lastReconciledAt,
    this.reconciliationNote,
    required this.createdAt,
    this.updatedAt,
  });

  factory FiscalAuthorizationInDb.fromJson(Map<String, dynamic> json) {
    return FiscalAuthorizationInDb(
      id: json['id'] as String? ?? '',
      branchId: json['branchId'] as String? ?? '',
      documentType: json['documentType'] as String? ?? '01',
      cai: json['cai'] as String? ?? '',
      establishmentCode: json['establishmentCode'] as String? ?? '',
      emissionPointCode: json['emissionPointCode'] as String? ?? '',
      rangeStart: (json['rangeStart'] as num?)?.toInt() ?? 1,
      rangeEnd: (json['rangeEnd'] as num?)?.toInt() ?? 1,
      currentSequence: (json['currentSequence'] as num?)?.toInt() ?? 0,
      emissionDeadline: json['emissionDeadline'] as String? ?? '',
      status:
          FiscalAuthorizationStatus.tryFromApi(json['status'] as String?) ??
          FiscalAuthorizationStatus.next,
      lastReconciledAt: (json['lastReconciledAt'] as num?)?.toInt(),
      reconciliationNote: json['reconciliationNote'] as String?,
      createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
      updatedAt: (json['updatedAt'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'branchId': branchId,
    'documentType': documentType,
    'cai': cai,
    'establishmentCode': establishmentCode,
    'emissionPointCode': emissionPointCode,
    'rangeStart': rangeStart,
    'rangeEnd': rangeEnd,
    'currentSequence': currentSequence,
    'emissionDeadline': emissionDeadline,
    'status': status.apiValue,
    'lastReconciledAt': lastReconciledAt,
    'reconciliationNote': reconciliationNote,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };

  int get remainingCount {
    final totalCount = (rangeEnd - rangeStart + 1).clamp(0, 99999999);
    final usedCount = currentSequence >= rangeStart
        ? (currentSequence - rangeStart + 1).clamp(0, totalCount)
        : 0;
    return (totalCount - usedCount).clamp(0, totalCount);
  }

  FiscalAuthorizationInDb copyWith({
    String? id,
    String? branchId,
    String? documentType,
    String? cai,
    String? establishmentCode,
    String? emissionPointCode,
    int? rangeStart,
    int? rangeEnd,
    int? currentSequence,
    String? emissionDeadline,
    FiscalAuthorizationStatus? status,
    int? lastReconciledAt,
    String? reconciliationNote,
    int? createdAt,
    int? updatedAt,
  }) {
    return FiscalAuthorizationInDb(
      id: id ?? this.id,
      branchId: branchId ?? this.branchId,
      documentType: documentType ?? this.documentType,
      cai: cai ?? this.cai,
      establishmentCode: establishmentCode ?? this.establishmentCode,
      emissionPointCode: emissionPointCode ?? this.emissionPointCode,
      rangeStart: rangeStart ?? this.rangeStart,
      rangeEnd: rangeEnd ?? this.rangeEnd,
      currentSequence: currentSequence ?? this.currentSequence,
      emissionDeadline: emissionDeadline ?? this.emissionDeadline,
      status: status ?? this.status,
      lastReconciledAt: lastReconciledAt ?? this.lastReconciledAt,
      reconciliationNote: reconciliationNote ?? this.reconciliationNote,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Solicitud para registrar una nueva autorización fiscal CAI.
class CreateFiscalAuthorization {
  final String branchId;
  final String documentType;
  final String cai;
  final String establishmentCode;
  final String emissionPointCode;
  final int rangeStart;
  final int rangeEnd;
  final String emissionDeadline;
  final bool activateImmediately;

  const CreateFiscalAuthorization({
    required this.branchId,
    this.documentType = '01',
    required this.cai,
    required this.establishmentCode,
    required this.emissionPointCode,
    required this.rangeStart,
    required this.rangeEnd,
    required this.emissionDeadline,
    this.activateImmediately = false,
  });

  factory CreateFiscalAuthorization.fromJson(Map<String, dynamic> json) {
    return CreateFiscalAuthorization(
      branchId: json['branchId'] as String? ?? '',
      documentType: json['documentType'] as String? ?? '01',
      cai: json['cai'] as String? ?? '',
      establishmentCode: json['establishmentCode'] as String? ?? '',
      emissionPointCode: json['emissionPointCode'] as String? ?? '',
      rangeStart: (json['rangeStart'] as num?)?.toInt() ?? 1,
      rangeEnd: (json['rangeEnd'] as num?)?.toInt() ?? 1,
      emissionDeadline: json['emissionDeadline'] as String? ?? '',
      activateImmediately: json['activateImmediately'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'branchId': branchId,
    'documentType': documentType,
    'cai': cai,
    'establishmentCode': establishmentCode,
    'emissionPointCode': emissionPointCode,
    'rangeStart': rangeStart,
    'rangeEnd': rangeEnd,
    'emissionDeadline': emissionDeadline,
    'activateImmediately': activateImmediately,
  };
}

/// Solicitud para conciliar el último correlativo utilizado en una autorización.
class ReconcileSequenceRequest {
  final int lastUsedSequence;
  final String reason;

  const ReconcileSequenceRequest({
    required this.lastUsedSequence,
    required this.reason,
  });

  factory ReconcileSequenceRequest.fromJson(Map<String, dynamic> json) {
    return ReconcileSequenceRequest(
      lastUsedSequence: (json['lastUsedSequence'] as num?)?.toInt() ?? 0,
      reason: json['reason'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'lastUsedSequence': lastUsedSequence,
    'reason': reason,
  };
}

/// Reporte de rango correlativo no utilizado para notificación al SAR.
class UnusedRangeReport {
  final String authorizationId;
  final String cai;
  final String branchId;
  final String documentType;
  final int unusedStart;
  final int unusedEnd;
  final int unusedCount;
  final String? unusedStartFormatted;
  final String? unusedEndFormatted;
  final String sarNoticeDeadlineHint;

  const UnusedRangeReport({
    required this.authorizationId,
    required this.cai,
    required this.branchId,
    required this.documentType,
    required this.unusedStart,
    required this.unusedEnd,
    required this.unusedCount,
    this.unusedStartFormatted,
    this.unusedEndFormatted,
    required this.sarNoticeDeadlineHint,
  });

  factory UnusedRangeReport.fromJson(Map<String, dynamic> json) {
    return UnusedRangeReport(
      authorizationId: json['authorizationId'] as String? ?? '',
      cai: json['cai'] as String? ?? '',
      branchId: json['branchId'] as String? ?? '',
      documentType: json['documentType'] as String? ?? '',
      unusedStart: (json['unusedStart'] as num?)?.toInt() ?? 0,
      unusedEnd: (json['unusedEnd'] as num?)?.toInt() ?? 0,
      unusedCount: (json['unusedCount'] as num?)?.toInt() ?? 0,
      unusedStartFormatted: json['unusedStartFormatted'] as String?,
      unusedEndFormatted: json['unusedEndFormatted'] as String?,
      sarNoticeDeadlineHint: json['sarNoticeDeadlineHint'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'authorizationId': authorizationId,
    'cai': cai,
    'branchId': branchId,
    'documentType': documentType,
    'unusedStart': unusedStart,
    'unusedEnd': unusedEnd,
    'unusedCount': unusedCount,
    if (unusedStartFormatted != null)
      'unusedStartFormatted': unusedStartFormatted,
    if (unusedEndFormatted != null) 'unusedEndFormatted': unusedEndFormatted,
    'sarNoticeDeadlineHint': sarNoticeDeadlineHint,
  };
}
