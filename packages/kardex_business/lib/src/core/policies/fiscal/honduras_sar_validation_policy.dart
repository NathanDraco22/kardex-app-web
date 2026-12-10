import 'honduras_sar_models.dart';

/// Umbral SAR (en centavos) sobre el cual consumidor final exige identificación.
const int kHondurasFinalConsumerIdThresholdCents = 1000000;

/// Resultado de validación pura para reglas fiscales de Honduras SAR.
class HondurasValidationResult {
  final bool allowed;
  final String? reason;

  const HondurasValidationResult({required this.allowed, this.reason});
}

/// Política pura de validación de comprador para facturación Honduras SAR.
class HondurasSarValidationPolicy {
  static final RegExp _rtnPattern = RegExp(r'^\d{14}$');

  /// Valida datos fiscales del comprador según tipo y umbral SAR.
  static HondurasValidationResult validateBuyer({
    required HondurasBuyerType buyerType,
    required int totalCents,
    required String buyerName,
    HondurasBuyerIdType buyerIdType = HondurasBuyerIdType.none,
    String buyerIdNumber = '',
    String exemptPurchaseOrder = '',
    String exoneratedRegistry = '',
    String sagRegistry = '',
  }) {
    final name = buyerName.trim();
    final upperName = name.toUpperCase();
    final isGenericName =
        name.isEmpty ||
        upperName == 'CONSUMIDOR FINAL' ||
        upperName == 'SIN CLIENTE';
    final idNumber = buyerIdNumber.trim();

    switch (buyerType) {
      case HondurasBuyerType.finalConsumer:
        if (totalCents > kHondurasFinalConsumerIdThresholdCents) {
          if (isGenericName) {
            return const HondurasValidationResult(
              allowed: false,
              reason:
                  'Para consumidor final con monto mayor a L 10,000.00 '
                  'se requiere el nombre real del comprador.',
            );
          }
          if (buyerIdType == HondurasBuyerIdType.none) {
            return const HondurasValidationResult(
              allowed: false,
              reason:
                  'Para consumidor final con monto mayor a L 10,000.00 '
                  'se requiere un tipo de identificación válido '
                  '(DNI, PASAPORTE, CARNET_RESIDENTE o RTN).',
            );
          }
          if (idNumber.isEmpty) {
            return const HondurasValidationResult(
              allowed: false,
              reason:
                  'Para consumidor final con monto mayor a L 10,000.00 '
                  'se requiere el número de identificación.',
            );
          }
        }
        return const HondurasValidationResult(allowed: true);

      case HondurasBuyerType.taxpayer:
        if (isGenericName) {
          return const HondurasValidationResult(
            allowed: false,
            reason:
                'Para contribuyente (con RTN) se requiere la razón social '
                'o nombre real del comprador.',
          );
        }
        if (!_rtnPattern.hasMatch(idNumber)) {
          return const HondurasValidationResult(
            allowed: false,
            reason:
                'El RTN del contribuyente debe contener exactamente '
                '14 dígitos numéricos.',
          );
        }
        return const HondurasValidationResult(allowed: true);

      case HondurasBuyerType.exonerated:
        if (isGenericName) {
          return const HondurasValidationResult(
            allowed: false,
            reason:
                'Para comprador exonerado se requiere el nombre real o razón '
                'social (distinto de CONSUMIDOR FINAL o SIN CLIENTE).',
          );
        }
        if (idNumber.isEmpty) {
          return const HondurasValidationResult(
            allowed: false,
            reason:
                'Para comprador exonerado se requiere el RTN o número de '
                'identificación.',
          );
        }
        final hasExoneratedDoc =
            exemptPurchaseOrder.trim().isNotEmpty ||
            exoneratedRegistry.trim().isNotEmpty ||
            sagRegistry.trim().isNotEmpty;
        if (!hasExoneratedDoc) {
          return const HondurasValidationResult(
            allowed: false,
            reason:
                'Para comprador exonerado se requiere al menos uno de: '
                'orden de compra exenta, registro de exonerado o '
                'registro SAG.',
          );
        }
        return const HondurasValidationResult(allowed: true);
    }
  }
}
