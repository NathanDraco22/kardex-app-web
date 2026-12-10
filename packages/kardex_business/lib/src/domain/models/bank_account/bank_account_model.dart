/// Modelo de cuenta bancaria persistida en base de datos.
class BankAccountModel {
  final String id;
  final String bankCode;
  final String bankName;
  final String countryCode;
  final String accountName;
  final String holderName;
  final String accountNumber;
  final bool isActive;
  final bool isDeleted;
  final int createdAt;
  final int? updatedAt;

  const BankAccountModel({
    required this.id,
    required this.bankCode,
    required this.bankName,
    this.countryCode = '',
    required this.accountName,
    this.holderName = '',
    this.accountNumber = '',
    this.isActive = true,
    this.isDeleted = false,
    required this.createdAt,
    this.updatedAt,
  });

  factory BankAccountModel.fromJson(Map<String, dynamic> json) {
    return BankAccountModel(
      id: json['id'] as String,
      bankCode: json['bankCode'] as String,
      bankName: json['bankName'] as String,
      countryCode: json['countryCode'] as String? ?? '',
      accountName: json['accountName'] as String,
      holderName: json['holderName'] as String? ?? '',
      accountNumber: json['accountNumber'] as String? ?? '',
      isActive: json['isActive'] as bool? ?? true,
      isDeleted: json['isDeleted'] as bool? ?? false,
      createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
      updatedAt: (json['updatedAt'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bankCode': bankCode,
      'bankName': bankName,
      'countryCode': countryCode,
      'accountName': accountName,
      'holderName': holderName,
      'accountNumber': accountNumber,
      'isActive': isActive,
      'isDeleted': isDeleted,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  BankAccountModel copyWith({
    String? id,
    String? bankCode,
    String? bankName,
    String? countryCode,
    String? accountName,
    String? holderName,
    String? accountNumber,
    bool? isActive,
    bool? isDeleted,
    int? createdAt,
    int? updatedAt,
  }) {
    return BankAccountModel(
      id: id ?? this.id,
      bankCode: bankCode ?? this.bankCode,
      bankName: bankName ?? this.bankName,
      countryCode: countryCode ?? this.countryCode,
      accountName: accountName ?? this.accountName,
      holderName: holderName ?? this.holderName,
      accountNumber: accountNumber ?? this.accountNumber,
      isActive: isActive ?? this.isActive,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  BankAccountSnapshot toSnapshot() {
    return BankAccountSnapshot(
      id: id,
      bankCode: bankCode,
      bankName: bankName,
      accountName: accountName,
      holderName: holderName,
      accountNumber: accountNumber,
    );
  }
}

/// Payload para crear una cuenta bancaria (`POST /api/v1/bank-accounts`).
class CreateBankAccount {
  final String bankCode;
  final String bankName;
  final String countryCode;
  final String accountName;
  final String holderName;
  final String accountNumber;
  final bool isActive;

  const CreateBankAccount({
    required this.bankCode,
    required this.bankName,
    this.countryCode = '',
    required this.accountName,
    this.holderName = '',
    this.accountNumber = '',
    this.isActive = true,
  });

  Map<String, dynamic> toJson() {
    return {
      'bankCode': bankCode,
      'bankName': bankName,
      'countryCode': countryCode,
      'accountName': accountName,
      'holderName': holderName,
      'accountNumber': accountNumber,
      'isActive': isActive,
    };
  }
}

/// Payload para actualizar parcialmente una cuenta bancaria (`PATCH /api/v1/bank-accounts/{id}`).
class UpdateBankAccount {
  final String? bankCode;
  final String? bankName;
  final String? countryCode;
  final String? accountName;
  final String? holderName;
  final String? accountNumber;
  final bool? isActive;

  const UpdateBankAccount({
    this.bankCode,
    this.bankName,
    this.countryCode,
    this.accountName,
    this.holderName,
    this.accountNumber,
    this.isActive,
  });

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'bankCode': bankCode,
      'bankName': bankName,
      'countryCode': countryCode,
      'accountName': accountName,
      'holderName': holderName,
      'accountNumber': accountNumber,
      'isActive': isActive,
    };
    data.removeWhere((_, value) => value == null);
    return data;
  }
}

/// Snapshot inmutable de la cuenta bancaria embebido en documentos (facturas, recibos, etc.).
class BankAccountSnapshot {
  final String id;
  final String bankCode;
  final String bankName;
  final String accountName;
  final String holderName;
  final String accountNumber;

  const BankAccountSnapshot({
    required this.id,
    required this.bankCode,
    required this.bankName,
    required this.accountName,
    this.holderName = '',
    this.accountNumber = '',
  });

  factory BankAccountSnapshot.fromJson(Map<String, dynamic> json) {
    return BankAccountSnapshot(
      id: json['id'] as String,
      bankCode: json['bankCode'] as String,
      bankName: json['bankName'] as String,
      accountName: json['accountName'] as String,
      holderName: json['holderName'] as String? ?? '',
      accountNumber: json['accountNumber'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bankCode': bankCode,
      'bankName': bankName,
      'accountName': accountName,
      'holderName': holderName,
      'accountNumber': accountNumber,
    };
  }
}
