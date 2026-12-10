import 'package:kardex_business/src/core/constants/central_america_banks.dart';
import 'package:kardex_business/src/domain/models/bank_account/bank_account_model.dart';

/// Política de negocio pura para cuentas bancarias.
final class BankAccountPolicy {
  const BankAccountPolicy();

  static const int maxBankCodeLength = 32;
  static const int maxBankNameLength = 80;
  static const int maxCountryCodeLength = 8;
  static const int maxAccountNameLength = 24;
  static const int maxHolderNameLength = 64;
  static const int maxAccountNumberLength = 32;

  static const Set<String> _bankPaymentMethods = {
    'transfer',
    'card',
    'transferencia',
    'tarjeta',
  };

  /// Indica si el método de pago corresponde a una operación bancaria
  /// (Transferencia o Tarjeta).
  static bool isBankPaymentMethod(String? paymentMethod) {
    if (paymentMethod == null) return false;
    return _bankPaymentMethods.contains(paymentMethod.trim().toLowerCase());
  }

  /// Determina si se requiere seleccionar una cuenta bancaria para confirmar el pago.
  static bool requiresBankAccount({
    required bool useBankAccounts,
    required String? paymentMethod,
  }) {
    return useBankAccounts && isBankPaymentMethod(paymentMethod);
  }

  /// Normaliza el código de banco a mayúsculas y sin espacios laterales.
  static String normalizeBankCode(String code) => code.trim().toUpperCase();

  /// Resuelve el `iconAsset` del catálogo para un `bankCode`, o `null` si no tiene.
  static String? resolveIconAsset(String bankCode) {
    return findBankByCode(normalizeBankCode(bankCode))?.iconAsset;
  }

  /// Resuelve el nombre corto del banco para mostrar en UI compacta.
  static String resolveShortBankName({
    required String bankCode,
    required String fallbackBankName,
  }) {
    final catalogBank = findBankByCode(normalizeBankCode(bankCode));
    if (catalogBank != null && catalogBank.code != otherCentralAmericaBank.code) {
      return catalogBank.shortName;
    }
    return fallbackBankName;
  }

  /// Resuelve el `bankName` final a persistir a partir del código y nombre personalizado.
  static String resolveBankName({
    required String bankCode,
    String customBankName = '',
  }) {
    final normalizedCode = normalizeBankCode(bankCode);
    if (normalizedCode == otherCentralAmericaBank.code) {
      return customBankName.trim();
    }
    final catalogBank = findBankByCode(normalizedCode);
    if (catalogBank != null) {
      return catalogBank.name;
    }
    return customBankName.trim();
  }

  /// Resuelve el `countryCode` final a partir del catálogo o país seleccionado.
  static String resolveCountryCode({
    required String bankCode,
    String fallbackCountryCode = '',
  }) {
    final normalizedCode = normalizeBankCode(bankCode);
    if (normalizedCode == otherCentralAmericaBank.code) {
      final trimmed = fallbackCountryCode.trim().toUpperCase();
      return trimmed == 'ALL' ? '' : trimmed;
    }
    final catalogBank = findBankByCode(normalizedCode);
    if (catalogBank != null) {
      return catalogBank.countryCode;
    }
    final trimmed = fallbackCountryCode.trim().toUpperCase();
    return trimmed == 'ALL' ? '' : trimmed;
  }

  /// Enmascara el número de cuenta mostrando solo los últimos 4 dígitos si es posible.
  static String maskAccountNumber(String accountNumber) {
    final trimmed = accountNumber.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.length <= 4) return trimmed;
    return '****${trimmed.substring(trimmed.length - 4)}';
  }

  /// Etiqueta principal legible para listas y dropdowns: `<Banco> — <Alias>`.
  static String formatAccountLabel(BankAccountModel account) {
    final shortName = resolveShortBankName(
      bankCode: account.bankCode,
      fallbackBankName: account.bankName,
    );
    return '$shortName — ${account.accountName}';
  }

  /// Construye un [BankAccountSnapshot] inmutable a partir de una cuenta.
  static BankAccountSnapshot buildSnapshot(BankAccountModel account) {
    return account.toSnapshot();
  }

  static String? validateBankCode(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'Selecciona un banco.';
    if (trimmed.length > maxBankCodeLength) {
      return 'El código del banco no puede exceder $maxBankCodeLength caracteres.';
    }
    return null;
  }

  static String? validateBankName(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'El nombre del banco es obligatorio.';
    if (trimmed.length > maxBankNameLength) {
      return 'El nombre del banco no puede exceder $maxBankNameLength caracteres.';
    }
    return null;
  }

  static String? validateCountryCode(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.length > maxCountryCodeLength) {
      return 'El código de país no puede exceder $maxCountryCodeLength caracteres.';
    }
    return null;
  }

  static String? validateAccountName(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'El nombre o alias de la cuenta es obligatorio.';
    if (trimmed.length > maxAccountNameLength) {
      return 'El alias no puede exceder $maxAccountNameLength caracteres.';
    }
    return null;
  }

  static String? validateHolderName(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.length > maxHolderNameLength) {
      return 'El titular no puede exceder $maxHolderNameLength caracteres.';
    }
    return null;
  }

  static String? validateAccountNumber(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.length > maxAccountNumberLength) {
      return 'El número de cuenta no puede exceder $maxAccountNumberLength caracteres.';
    }
    return null;
  }

  /// Valida todos los campos de entrada y devuelve la lista de errores encontrados.
  static List<String> validateBankAccountFields({
    required String bankCode,
    required String bankName,
    String countryCode = '',
    required String accountName,
    String holderName = '',
    String accountNumber = '',
  }) {
    final normalizedCode = normalizeBankCode(bankCode);
    final errors = <String>[];
    final checks = [
      validateBankCode(normalizedCode),
      validateBankName(bankName),
      validateCountryCode(countryCode),
      validateAccountName(accountName),
      validateHolderName(holderName),
      validateAccountNumber(accountNumber),
    ];
    for (final error in checks) {
      if (error != null) errors.add(error);
    }
    return errors;
  }

  /// Alias de compatibilidad para [validateBankAccountFields].
  static List<String> validateFields({
    required String bankCode,
    required String bankName,
    String countryCode = '',
    required String accountName,
    String holderName = '',
    String accountNumber = '',
  }) =>
      validateBankAccountFields(
        bankCode: bankCode,
        bankName: bankName,
        countryCode: countryCode,
        accountName: accountName,
        holderName: holderName,
        accountNumber: accountNumber,
      );
}
