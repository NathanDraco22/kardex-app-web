/// Resultado tipado del cálculo de porcentaje de ganancia en relación al costo.
class ProfitMarginOnCost {
  /// Porcentaje `(utility / cost) * 100`, o `null` cuando [cost] es `<= 0` y hay utilidad distinta de cero.
  final double? percentage;

  /// `true` cuando `utility >= 0`.
  final bool isNonNegative;

  /// `true` cuando el porcentaje pudo calcularse.
  bool get isCalculable => percentage != null;

  const ProfitMarginOnCost({
    required this.percentage,
    required this.isNonNegative,
  });

  /// Formatea el porcentaje con [decimals] decimales (ej. `42.50%`), o `—` si no es calculable.
  String format({int decimals = 2}) {
    final value = percentage;
    if (value == null) return '—';
    return '${value.toStringAsFixed(decimals)}%';
  }
}

/// Política pura para calcular la rentabilidad en porcentaje respecto al costo.
class ProfitMarginPolicy {
  const ProfitMarginPolicy._();

  /// Calcula `(utility / cost) * 100` usando montos en centavos.
  ///
  /// Si [cost] y [utility] son ambos `0`, retorna `0.0%`.
  /// Si [cost] es `<= 0` y [utility]` != 0`, retorna `percentage: null` para evitar división por cero.
  static ProfitMarginOnCost calculateOnCost({
    required int cost,
    required int utility,
  }) {
    if (cost == 0 && utility == 0) {
      return const ProfitMarginOnCost(
        percentage: 0.0,
        isNonNegative: true,
      );
    }
    if (cost <= 0) {
      return ProfitMarginOnCost(
        percentage: null,
        isNonNegative: utility >= 0,
      );
    }
    final percentage = (utility / cost) * 100.0;
    return ProfitMarginOnCost(
      percentage: percentage,
      isNonNegative: utility >= 0,
    );
  }
}
