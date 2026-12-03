import 'package:kardex_business/src/core/policies/clients/client_price_preference_policy.dart';
import 'package:kardex_business/src/core/policies/commercial/price_condition_policy.dart';
import 'package:kardex_business/src/domain/models/client/client_model.dart';
import 'package:kardex_business/src/domain/models/product/product_model.dart';

/// Origen que determinó el precio final de una línea comercial.
enum SalePriceSource {
  manual,
  clientPreference,
  priceCondition,
  defaultLevel,
  unchanged,
}

/// Resultado unificado de resolución de precio para una línea de venta.
final class SalePriceResolution {
  const SalePriceResolution({
    required this.priceLevel,
    required this.priceInCents,
    required this.source,
    this.appliedCondition,
    this.skippedZeroPriceCondition,
  });

  final int priceLevel;
  final int priceInCents;
  final SalePriceSource source;
  final PriceCondition? appliedCondition;
  final PriceCondition? skippedZeroPriceCondition;

  bool get isConditionApplied =>
      source == SalePriceSource.priceCondition && appliedCondition != null;

  bool get shouldApply =>
      source != SalePriceSource.unchanged && source != SalePriceSource.manual;
}

/// Resuelve el nivel y monto de precio de una línea comercial coordinando:
/// 1. Override manual del vendedor.
/// 2. Preferencia de precio del cliente ([ClientPricePreferencePolicy]).
/// 3. Condiciones por cantidad mínima del producto ([PriceConditionPolicy]).
/// 4. Nivel de precio por defecto (solo cuando la política aplica y no hay
///    tramo alcanzado; si la función está apagada o el producto no tiene
///    condiciones, devuelve [SalePriceSource.unchanged]).
final class SalePriceResolver {
  const SalePriceResolver({
    required this.useClientPreferredPrices,
    required this.usePriceConditions,
    this.maxPriceLevel = 4,
  });

  final bool useClientPreferredPrices;
  final bool usePriceConditions;
  final int maxPriceLevel;

  PriceConditionPolicy get priceConditionPolicy => PriceConditionPolicy(
        enabled: usePriceConditions,
        maxPriceLevel: maxPriceLevel,
      );

  ClientPricePreferencePolicy clientPreferenceFor(ClientInDb? client) =>
      ClientPricePreferencePolicy(
        client: client,
        enabled: useClientPreferredPrices,
        maxPriceLevel: maxPriceLevel,
      );

  SalePriceResolution resolve({
    required ProductInDbInBranch product,
    required int baseQuantity,
    ClientInDb? client,
    bool? hasClientPricePreferenceOverride,
    int fallbackPriceLevel = 1,
    bool isManualOverride = false,
    int? currentPriceLevel,
    int? currentPriceInCents,
  }) {
    final safeFallbackLevel =
        fallbackPriceLevel >= 1 && fallbackPriceLevel <= maxPriceLevel
            ? fallbackPriceLevel
            : 1;
    final candidateFallbackPrice = PriceConditionPolicy.priceForLevel(
      product.saleProfile,
      safeFallbackLevel,
    );
    final effectiveFallbackLevel =
        candidateFallbackPrice > 0 ? safeFallbackLevel : 1;
    final effectiveFallbackPrice = candidateFallbackPrice > 0
        ? candidateFallbackPrice
        : product.saleProfile.salePrice;

    if (isManualOverride) {
      return SalePriceResolution(
        priceLevel: currentPriceLevel ?? 0,
        priceInCents: currentPriceInCents ?? effectiveFallbackPrice,
        source: SalePriceSource.manual,
      );
    }

    final preferredLevel =
        client != null ? clientPreferenceFor(client).preferredPriceLevel : null;
    if (preferredLevel != null) {
      final clientPrice = PriceConditionPolicy.priceForLevel(
        product.saleProfile,
        preferredLevel,
      );
      return SalePriceResolution(
        priceLevel: clientPrice > 0 ? preferredLevel : 1,
        priceInCents:
            clientPrice > 0 ? clientPrice : product.saleProfile.salePrice,
        source: SalePriceSource.clientPreference,
      );
    }

    if (hasClientPricePreferenceOverride == true) {
      return SalePriceResolution(
        priceLevel: currentPriceLevel ?? effectiveFallbackLevel,
        priceInCents: currentPriceInCents ?? effectiveFallbackPrice,
        source: SalePriceSource.unchanged,
      );
    }

    final conditionResolution = priceConditionPolicy.resolve(
      product: product,
      baseQuantity: baseQuantity,
      fallbackPriceLevel: effectiveFallbackLevel,
    );
    if (conditionResolution != null) {
      return SalePriceResolution(
        priceLevel: conditionResolution.priceLevel,
        priceInCents: conditionResolution.priceInCents,
        source: conditionResolution.didApplyCondition
            ? SalePriceSource.priceCondition
            : SalePriceSource.defaultLevel,
        appliedCondition: conditionResolution.appliedCondition,
        skippedZeroPriceCondition:
            conditionResolution.skippedZeroPriceCondition,
      );
    }

    return SalePriceResolution(
      priceLevel: currentPriceLevel ?? effectiveFallbackLevel,
      priceInCents: currentPriceInCents ?? effectiveFallbackPrice,
      source: SalePriceSource.unchanged,
    );
  }
}
