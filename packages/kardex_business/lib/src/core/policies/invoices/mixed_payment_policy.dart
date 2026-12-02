import 'package:kardex_business/src/domain/models/common/mixed_payment_part.dart';
import 'package:kardex_business/src/domain/models/common/sale_item_model.dart';

/// Resultado puro de validar una distribución de pago combinado.
class MixedPaymentDecision {
  final bool allowed;
  final String? reason;
  final PaymentType resolvedMethod;
  final int totalAssigned;
  final int remainingAmount;
  final int changeAmount;

  const MixedPaymentDecision({
    required this.allowed,
    this.reason,
    required this.resolvedMethod,
    required this.totalAssigned,
    required this.remainingAmount,
    required this.changeAmount,
  });
}

/// Política pura para validar pagos combinados en Terminal de Ventas.
///
/// Solo permite `cash`, `card` y `transfer` (nunca `credit`). Si únicamente hay
/// 1 método con monto > 0, lo normaliza al método simple correspondiente.
class MixedPaymentPolicy {
  const MixedPaymentPolicy._();

  static const Set<PaymentType> allowedMethods = {
    PaymentType.cash,
    PaymentType.card,
    PaymentType.transfer,
  };

  static MixedPaymentDecision evaluate({
    required int total,
    required List<MixedPaymentPart> parts,
  }) {
    final activeParts = parts.where((p) => p.amount > 0).toList();
    final totalAssigned = activeParts.fold<int>(0, (sum, p) => sum + p.amount);
    final remaining = total > totalAssigned ? total - totalAssigned : 0;
    final excess = totalAssigned > total ? totalAssigned - total : 0;

    if (activeParts.isEmpty) {
      return MixedPaymentDecision(
        allowed: false,
        reason: 'Ingresa al menos un monto de pago.',
        resolvedMethod: PaymentType.mixed,
        totalAssigned: 0,
        remainingAmount: total,
        changeAmount: 0,
      );
    }

    final seen = <PaymentType>{};
    for (final part in activeParts) {
      if (!allowedMethods.contains(part.method)) {
        return MixedPaymentDecision(
          allowed: false,
          reason: 'Método no permitido en pago combinado.',
          resolvedMethod: PaymentType.mixed,
          totalAssigned: totalAssigned,
          remainingAmount: remaining,
          changeAmount: 0,
        );
      }
      if (!seen.add(part.method)) {
        return MixedPaymentDecision(
          allowed: false,
          reason: 'No se puede repetir un método en pago combinado.',
          resolvedMethod: PaymentType.mixed,
          totalAssigned: totalAssigned,
          remainingAmount: remaining,
          changeAmount: 0,
        );
      }
    }

    if (totalAssigned < total) {
      return MixedPaymentDecision(
        allowed: false,
        reason: 'Falta por cubrir el total de la factura.',
        resolvedMethod: PaymentType.mixed,
        totalAssigned: totalAssigned,
        remainingAmount: remaining,
        changeAmount: 0,
      );
    }

    if (excess > 0) {
      final cashParts = activeParts.where((p) => p.method == PaymentType.cash);
      if (cashParts.isEmpty || cashParts.first.amount <= excess) {
        return MixedPaymentDecision(
          allowed: false,
          reason:
              'Solo el efectivo puede exceder el total para entregar cambio.',
          resolvedMethod: PaymentType.mixed,
          totalAssigned: totalAssigned,
          remainingAmount: 0,
          changeAmount: 0,
        );
      }
    }

    if (activeParts.length == 1) {
      return MixedPaymentDecision(
        allowed: true,
        resolvedMethod: activeParts.first.method,
        totalAssigned: totalAssigned,
        remainingAmount: 0,
        changeAmount: excess,
      );
    }

    return MixedPaymentDecision(
      allowed: true,
      resolvedMethod: PaymentType.mixed,
      totalAssigned: totalAssigned,
      remainingAmount: 0,
      changeAmount: excess,
    );
  }
}
