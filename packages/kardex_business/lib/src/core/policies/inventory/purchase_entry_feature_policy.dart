import 'package:kardex_business/src/domain/models/app_setting/purchase_entry_settings.dart';

const String purchaseEntriesDisabledReason = 'PURCHASE_ENTRIES_DISABLED';
const String purchaseEntryBonusNotAllowedReason = 'BONUS_NOT_ALLOWED';
const String purchaseEntryInvoiceDiscountNotAllowedReason =
    'INVOICE_DISCOUNT_NOT_ALLOWED';
const String purchaseEntryAdditionalDiscountNotAllowedReason =
    'ADDITIONAL_DISCOUNT_NOT_ALLOWED';
const String purchaseEntrySalePriceUpdateNotAllowedReason =
    'SALE_PRICE_UPDATE_NOT_ALLOWED';

/// Resultado puro de una validación de funcionalidad de compras.
class PurchaseEntryPolicyDecision {
  final bool allowed;
  final String? reason;

  const PurchaseEntryPolicyDecision({required this.allowed, this.reason});

  const PurchaseEntryPolicyDecision.allowed()
      : allowed = true,
        reason = null;

  const PurchaseEntryPolicyDecision.denied(String this.reason)
      : allowed = false;
}

/// Decide qué datos del módulo de compras están permitidos por settings.
///
/// Es pura: recibe la configuración ya resuelta. `settings == null` produce
/// los defaults conservadores de [PurchaseEntrySettings] (módulo apagado).
class PurchaseEntryFeaturePolicy {
  final PurchaseEntrySettings _settings;

  PurchaseEntryFeaturePolicy([PurchaseEntrySettings? settings])
      : _settings = settings ?? PurchaseEntrySettings.defaults;

  PurchaseEntrySettings get settings => _settings;

  bool get isEnabled => _settings.enabled;
  bool get allowsBonus => _settings.useBonus;
  bool get allowsInvoiceDiscount => _settings.useInvoiceDiscount;
  bool get allowsAdditionalDiscount => _settings.useAdditionalDiscount;
  bool get allowsSalePriceUpdate => _settings.useSalePriceUpdate;
  bool get appliesGlobalDiscountsToCost =>
      _settings.applyGlobalDiscountsToCost;

  PurchaseEntryPolicyDecision moduleDecision() {
    if (!isEnabled) {
      return const PurchaseEntryPolicyDecision.denied(
        purchaseEntriesDisabledReason,
      );
    }
    return const PurchaseEntryPolicyDecision.allowed();
  }

  PurchaseEntryPolicyDecision bonusDecision({required bool requested}) {
    if (requested && !allowsBonus) {
      return const PurchaseEntryPolicyDecision.denied(
        purchaseEntryBonusNotAllowedReason,
      );
    }
    return const PurchaseEntryPolicyDecision.allowed();
  }

  PurchaseEntryPolicyDecision invoiceDiscountDecision({
    required bool requested,
  }) {
    if (requested && !allowsInvoiceDiscount) {
      return const PurchaseEntryPolicyDecision.denied(
        purchaseEntryInvoiceDiscountNotAllowedReason,
      );
    }
    return const PurchaseEntryPolicyDecision.allowed();
  }

  PurchaseEntryPolicyDecision additionalDiscountDecision({
    required bool requested,
  }) {
    if (requested && !allowsAdditionalDiscount) {
      return const PurchaseEntryPolicyDecision.denied(
        purchaseEntryAdditionalDiscountNotAllowedReason,
      );
    }
    return const PurchaseEntryPolicyDecision.allowed();
  }

  PurchaseEntryPolicyDecision salePriceUpdateDecision({
    required bool requested,
  }) {
    if (requested && !allowsSalePriceUpdate) {
      return const PurchaseEntryPolicyDecision.denied(
        purchaseEntrySalePriceUpdateNotAllowedReason,
      );
    }
    return const PurchaseEntryPolicyDecision.allowed();
  }

  PurchaseEntryPolicyDecision validateLine({
    int bonusQuantity = 0,
    int? updatedSalePrice,
  }) {
    final decisions = [
      moduleDecision(),
      bonusDecision(requested: bonusQuantity > 0),
      salePriceUpdateDecision(
        requested: updatedSalePrice != null && updatedSalePrice > 0,
      ),
    ];
    return decisions.firstWhere(
      (decision) => !decision.allowed,
      orElse: () => const PurchaseEntryPolicyDecision.allowed(),
    );
  }

  PurchaseEntryPolicyDecision validateHeader({
    num invoiceDiscountPercent = 0,
    num additionalDiscountPercent = 0,
  }) {
    final decisions = [
      moduleDecision(),
      invoiceDiscountDecision(requested: invoiceDiscountPercent > 0),
      additionalDiscountDecision(requested: additionalDiscountPercent > 0),
    ];
    return decisions.firstWhere(
      (decision) => !decision.allowed,
      orElse: () => const PurchaseEntryPolicyDecision.allowed(),
    );
  }
}
