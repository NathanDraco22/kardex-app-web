import 'package:kardex_business/src/domain/models/product/product_model.dart';
import 'package:kardex_business/src/domain/models/product_sale_profile/product_sale_profile_model.dart';
import 'package:kardex_business/src/tools/unit_conversion_tool.dart';

/// Resultado de evaluar las condiciones de precio por cantidad de un producto.
final class PriceConditionResolution {
  const PriceConditionResolution({
    required this.priceLevel,
    required this.priceInCents,
    this.appliedCondition,
    this.skippedZeroPriceCondition,
  });

  final int priceLevel;
  final int priceInCents;
  final PriceCondition? appliedCondition;
  final PriceCondition? skippedZeroPriceCondition;

  bool get didApplyCondition => appliedCondition != null;
}

/// Política pura que evalúa tramos de cantidad mínima por producto.
///
/// Las cantidades mínimas de cada [PriceCondition] se expresan en la unidad por
/// defecto del producto (`defaultUnitFactor`) y se comparan contra la cantidad
/// vendida convertida a unidades base (`baseQuantity`).
final class PriceConditionPolicy {
  const PriceConditionPolicy({
    required this.enabled,
    this.maxPriceLevel = 4,
  });

  final bool enabled;
  final int maxPriceLevel;

  static const double _epsilon = 1e-9;

  /// Filtra condiciones inválidas, elimina duplicados por `minQuantity` y
  /// ordena ascendentemente por cantidad mínima.
  ///
  /// El default `6` conserva condiciones ocultas al editar con
  /// `useExtraPrices` apagado. Para resolver precios se pasa el límite activo.
  static List<PriceCondition> normalize(
    List<PriceCondition> conditions, {
    int maxPriceLevel = 6,
  }) {
    final sorted = conditions
        .where(
          (c) =>
              c.minQuantity.isFinite &&
              c.minQuantity > 0 &&
              c.priceLevel >= 1 &&
              c.priceLevel <= maxPriceLevel,
        )
        .toList()
      ..sort((a, b) => a.minQuantity.compareTo(b.minQuantity));

    final unique = <PriceCondition>[];
    for (final condition in sorted) {
      final isDuplicate = unique.any(
        (existing) =>
            (existing.minQuantity - condition.minQuantity).abs() <= _epsilon,
      );
      if (!isDuplicate) {
        unique.add(condition);
      }
    }
    return unique;
  }

  /// Devuelve el precio en centavos del nivel `1..6` en [profile].
  static int priceForLevel(ProductSaleProfileInDb profile, int level) {
    return switch (level) {
      1 => profile.salePrice,
      2 => profile.salePrice2,
      3 => profile.salePrice3,
      4 => profile.salePrice4,
      5 => profile.salePrice5,
      6 => profile.salePrice6,
      _ => profile.salePrice,
    };
  }

  /// Resuelve el nivel de precio aplicable para [baseQuantity].
  ///
  /// Retorna `null` si la política está desactivada o el producto no tiene
  /// condiciones válidas configuradas.
  PriceConditionResolution? resolve({
    required ProductInDbInBranch product,
    required int baseQuantity,
    int fallbackPriceLevel = 1,
  }) {
    if (!enabled) return null;
    final conditions = normalize(
      product.priceConditions,
      maxPriceLevel: maxPriceLevel,
    );
    if (conditions.isEmpty) return null;

    final defaultFactor = UnitConversionTool.ensureSafeFactor(
      product.defaultUnitFactor,
    );

    PriceCondition? bestCondition;
    int bestPrice = 0;
    PriceCondition? skippedZeroCondition;

    for (final condition in conditions) {
      final thresholdBase = condition.minQuantity * defaultFactor;
      if (baseQuantity + _epsilon < thresholdBase) {
        continue;
      }
      final candidatePrice = priceForLevel(
        product.saleProfile,
        condition.priceLevel,
      );
      if (candidatePrice <= 0) {
        skippedZeroCondition = condition;
        continue;
      }
      bestCondition = condition;
      bestPrice = candidatePrice;
      skippedZeroCondition = null;
    }

    if (bestCondition != null) {
      return PriceConditionResolution(
        priceLevel: bestCondition.priceLevel,
        priceInCents: bestPrice,
        appliedCondition: bestCondition,
      );
    }

    final validFallbackLevel =
        fallbackPriceLevel >= 1 && fallbackPriceLevel <= maxPriceLevel
            ? fallbackPriceLevel
            : 1;
    final candidateFallbackPrice = priceForLevel(
      product.saleProfile,
      validFallbackLevel,
    );
    final resolvedFallbackLevel =
        candidateFallbackPrice > 0 ? validFallbackLevel : 1;
    final resolvedFallbackPrice = candidateFallbackPrice > 0
        ? candidateFallbackPrice
        : product.saleProfile.salePrice;

    return PriceConditionResolution(
      priceLevel: resolvedFallbackLevel,
      priceInCents: resolvedFallbackPrice,
      skippedZeroPriceCondition: skippedZeroCondition,
    );
  }
}
