import 'package:kardex_business/src/core/policies/clients/client_price_preference_policy.dart';
import 'package:kardex_business/src/core/policies/commercial/price_condition_policy.dart';
import 'package:kardex_business/src/core/policies/commercial/sale_price_resolver.dart';
import 'package:kardex_business/src/core/policies/fiscal/fiscal_policy.dart';
import 'package:kardex_business/src/core/policies/receipts/abono_payment_policy.dart';
import 'package:kardex_business/src/domain/models/app_setting/app_currency.dart';
import 'package:kardex_business/src/domain/models/app_setting/app_setting_model.dart';
import 'package:kardex_business/src/domain/models/app_setting/app_tax_id_label.dart';
import 'package:kardex_business/src/domain/models/app_setting/app_tax_label.dart';
import 'package:kardex_business/src/domain/models/app_setting/fiscal_settings.dart';
import 'package:kardex_business/src/domain/models/app_setting/price_labels_settings.dart';
import 'package:kardex_business/src/domain/models/app_setting/product_feature_scope.dart';
import 'package:kardex_business/src/domain/models/app_setting/purchase_entry_settings.dart';
import 'package:kardex_business/src/domain/models/app_setting/variant_attribute_definition.dart';
import 'package:kardex_business/src/domain/models/client/client_model.dart';
import 'package:kardex_business/src/domain/models/invoice/invoice_model.dart';
import 'package:kardex_business/src/domain/models/product/product_model.dart';

import 'converted_order_shift_policy.dart';
import 'secondary_currency_availability.dart';
import 'secondary_currency_display.dart';
import 'secondary_currency_payment_terms.dart';
import 'suggested_price.dart';

/// Política de decisiones derivadas de la configuración global del negocio.
///
/// El objeto es puro: no hace I/O, no conoce Flutter ni mantiene estado. El
/// `AppSettingsCubit` lo construye a partir de `currentSettings` y lo expone
/// como `policy`.
///
/// Convención de retorno:
/// - una decisión binaria devuelve `bool`;
/// - varias decisiones excluyentes devuelven un `enum`;
/// - un resultado que puede existir o no devuelve un objeto opcional;
/// - un resultado compuesto que siempre existe devuelve un objeto respuesta.
final class AppSettingsPolicy {
  const AppSettingsPolicy([this.settings = AppSettingModel.defaults]);

  final AppSettingModel settings;

  // ── Datos base ───────────────────────────────────────────────────────────

  AppCurrency get currency => settings.currency;
  AppCurrency get secondaryCurrency => settings.secondaryCurrency;
  double get exchangeRate => settings.exchangeRate;
  int get defaultPaymentTermDays => settings.defaultPaymentTermDays;

  String get taxIdLabel {
    final value = settings.taxIdLabel.trim();
    return value.isEmpty ? 'RUC' : value;
  }

  String get taxName => AppTaxLabel.normalizeName(settings.taxName);

  double get taxRate => AppTaxLabel.normalizeRate(settings.taxRate);

  String get formattedTaxLabel =>
      '$taxName (${AppTaxLabel.formatRate(taxRate)}%)';

  ProductFeatureScope get invoiceExpirationAndBatchMode =>
      settings.invoiceExpirationAndBatchMode;
  ProductFeatureScope get saleUniqueIdMode => settings.saleUniqueIdMode;

  /// La Terminal de Venta no está disponible mientras el UID esté activo.
  bool get canUseSaleTerminal => saleUniqueIdMode == ProductFeatureScope.none;

  String get saleUniqueIdLabel {
    final value = settings.saleUniqueIdLabel.trim();
    return value.isEmpty ? 'UID' : value;
  }

  // ── Banderas simples ────────────────────────────────────────────────────

  bool get useExpirationDates => settings.useExpirationDates;
  bool get useOrders => settings.useOrders;
  bool get useQuotations => settings.useQuotations;
  bool get allowNegativeStock => settings.allowNegativeStock;
  bool get alertMinStock => settings.alertMinStock;
  bool get useHoldSales => settings.useHoldSales;
  bool get useQuickProductSearch => settings.useQuickProductSearch;
  bool get autoAddProductByCodeInTerminal =>
      settings.autoAddProductByCodeInTerminal;
  bool get useShifts => settings.useShifts;
  bool get chargeConvertedOrdersToShift =>
      settings.chargeConvertedOrdersToShift;
  bool get requireShiftForConvertedOrders =>
      settings.requireShiftForConvertedOrders;
  bool get useInvoiceCancellations => settings.useInvoiceCancellations;
  bool get useReceiptCancellations => settings.useReceiptCancellations;
  bool get allowCancellationsOutsideShift =>
      settings.allowCancellationsOutsideShift;
  bool get useDiscounts => settings.useDiscounts;
  bool get roundUpInvoiceTotals =>
      useFiscal ? false : settings.roundUpInvoiceTotals;
  bool get useClientPreferredPrices => settings.useClientPreferredPrices;
  bool get usePriceConditions => settings.usePriceConditions;
  bool get useExtraPrices => settings.useExtraPrices;

  // ── Segundo nombre de producto ──────────────────────────────────────────

  /// Solo controla si el campo `name2` se muestra en los formularios de
  /// producto. No altera datos, búsquedas ni impresiones.
  bool get showProductName2Field => settings.useProductName2;

  /// Etiqueta visual configurable del campo `name2` (máximo 16 caracteres).
  String get productName2Label =>
      AppSettingModel.normalizeProductName2Label(settings.productName2Label);

  // ── Variantes de producto ───────────────────────────────────────────────

  bool get useProductVariants => settings.useProductVariants;

  List<VariantAttributeDefinition> get variantAttributes =>
      settings.variantAttributes;

  /// Nivel máximo de precio activo: 6 con precios extra, 4 sin ellos.
  int get maxPriceLevel => useExtraPrices ? 6 : 4;

  /// Niveles de precio que la UI debe ofrecer.
  List<int> get activePriceLevels =>
      List<int>.unmodifiable([for (var i = 1; i <= maxPriceLevel; i++) i]);

  /// Etiquetas visuales configuradas para los niveles de precio.
  PriceLabelsSettings get priceLabels => settings.priceLabels;

  /// Etiqueta visual del nivel `1..6`.
  String priceLabelFor(int level) => settings.priceLabels.labelFor(level);
  bool get useDefaultProfitMargin => settings.useDefaultProfitMargin;
  double get defaultProfitMargin => settings.defaultProfitMargin;
  bool get showInvoiceItemsSummary => settings.showInvoiceItemsSummary;
  bool get showInvoiceOrderCreator => settings.showInvoiceOrderCreator;
  bool get showInvoiceReturns => settings.showInvoiceReturns;
  bool get showInvoiceTotalInSecondaryCurrency =>
      settings.showInvoiceTotalInSecondaryCurrency;
  bool get allowSecondaryCurrencyPayment =>
      settings.allowSecondaryCurrencyPayment;
  bool get useAbonoReceivedAmount => settings.useAbonoReceivedAmount;
  bool get useMixedPayments =>
      fiscalPolicy.allowsMixedPayments && settings.useMixedPayments;
  bool get allowsDevolutions => fiscalPolicy.allowsDevolutions;
  String? get lockedCurrencyCode => fiscalPolicy.lockedCurrencyCode;
  bool get allowsCurrencyChange => fiscalPolicy.allowsCurrencyChange;
  bool get useBankAccounts => settings.useBankAccounts;
  bool get useCashDrawerButton => settings.useCashDrawerButton;
  bool get confirmPaymentOnOrderConversion =>
      settings.confirmPaymentOnOrderConversion;

  // ── Entrada por Compra a Proveedor ──────────────────────────────────────

  /// Configuración anidada del módulo de compras. Nunca es `null`: el modelo
  /// aplica los defaults conservadores cuando el backend no envía el objeto.
  PurchaseEntrySettings get purchaseEntries => settings.purchaseEntries;

  bool get usePurchaseEntries => purchaseEntries.enabled;

  // ── Configuración Fiscal ────────────────────────────────────────────────

  FiscalSettings get fiscal => settings.fiscal;

  FiscalPolicy get fiscalPolicy => FiscalPolicy(settings.fiscal);

  bool get useFiscal => fiscalPolicy.isFiscalEnabled;

  /// Política de captura del abono rápido. La bandera decide si se usa el
  /// modo histórico de un monto o el modo de abono + dinero recibido.
  AbonoPaymentPolicy get abonoPaymentPolicy =>
      AbonoPaymentPolicy(useReceivedAmount: useAbonoReceivedAmount);

  /// Preferencia de precio del cliente según la bandera global.
  ClientPricePreferencePolicy clientPricePreferenceFor(ClientInDb? client) =>
      ClientPricePreferencePolicy(
        client: client,
        enabled: useClientPreferredPrices,
        maxPriceLevel: maxPriceLevel,
      );

  /// Política de condiciones de precios por cantidad mínima.
  PriceConditionPolicy get priceConditionPolicy =>
      PriceConditionPolicy(
        enabled: usePriceConditions,
        maxPriceLevel: maxPriceLevel,
      );

  /// Coordinador unificado de precio comercial (manual > cliente > condición > base).
  SalePriceResolver get salePriceResolver => SalePriceResolver(
        useClientPreferredPrices: useClientPreferredPrices,
        usePriceConditions: usePriceConditions,
        maxPriceLevel: maxPriceLevel,
      );

  // ── Decisiones binarias derivadas ───────────────────────────────────────

  bool get hasExchangeRate => exchangeRate > 0;

  bool get hasCompanyLogo => companyLogoUrl != null;

  /// La tasa de cambio es visible cuando al menos una función de moneda
  /// secundaria está activa y las monedas son distintas.
  bool get showsExchangeRateStatus =>
      secondaryCurrency != currency &&
      (allowSecondaryCurrencyPayment || showInvoiceTotalInSecondaryCurrency);

  bool get showProductExpirationAndBatchToggle =>
      invoiceExpirationAndBatchMode == ProductFeatureScope.some;

  bool get showProductUniqueIdToggle =>
      saleUniqueIdMode == ProductFeatureScope.some;

  bool shouldCaptureExpirationAndBatch(BaseProduct product) {
    if (!product.tracksInventory) return false;
    return switch (invoiceExpirationAndBatchMode) {
      ProductFeatureScope.none => false,
      ProductFeatureScope.all => true,
      ProductFeatureScope.some => product.trackExpirationAndBatchInInvoice,
    };
  }

  bool shouldCaptureUniqueId(BaseProduct product) {
    if (!product.tracksInventory) return false;
    return switch (saleUniqueIdMode) {
      ProductFeatureScope.none => false,
      ProductFeatureScope.all => true,
      ProductFeatureScope.some => product.trackUniqueIdInSale,
    };
  }

  /// La función de cobro está activa aunque falte la tasa (para mostrar la
  /// advertencia correspondiente).
  bool get offersSecondaryCurrencyPayment =>
      paymentAvailability.isFeatureEnabled;

  // ── Varias salidas: enum ────────────────────────────────────────────────

  ConvertedOrderShiftPolicy get convertedOrderShiftPolicy {
    if (!useShifts || !chargeConvertedOrdersToShift) {
      return ConvertedOrderShiftPolicy.never;
    }
    return requireShiftForConvertedOrders
        ? ConvertedOrderShiftPolicy.required
        : ConvertedOrderShiftPolicy.optional;
  }

  SecondaryCurrencyAvailability get paymentAvailability =>
      _secondaryCurrencyAvailability(enabled: allowSecondaryCurrencyPayment);

  SecondaryCurrencyAvailability get invoiceDisplayAvailability =>
      _secondaryCurrencyAvailability(
        enabled: showInvoiceTotalInSecondaryCurrency,
      );

  SecondaryCurrencyAvailability _secondaryCurrencyAvailability({
    required bool enabled,
  }) {
    if (!enabled) {
      return SecondaryCurrencyAvailability.disabled;
    }
    if (secondaryCurrency == currency) {
      return SecondaryCurrencyAvailability.sameCurrency;
    }
    if (!hasExchangeRate) {
      return SecondaryCurrencyAvailability.missingExchangeRate;
    }
    return SecondaryCurrencyAvailability.available;
  }

  // ── Existe o no: objetos opcionales ─────────────────────────────────────

  SecondaryCurrencyPaymentTerms? get secondaryCurrencyPaymentTerms {
    if (!paymentAvailability.isAvailable) {
      return null;
    }
    return SecondaryCurrencyPaymentTerms(
      primaryCurrency: currency,
      secondaryCurrency: secondaryCurrency,
      exchangeRate: exchangeRate,
    );
  }

  SecondaryCurrencyDisplay? get invoiceSecondaryCurrencyDisplay {
    if (!invoiceDisplayAvailability.isAvailable) {
      return null;
    }
    return SecondaryCurrencyDisplay(
      primaryCurrency: currency,
      secondaryCurrency: secondaryCurrency,
      exchangeRate: exchangeRate,
    );
  }

  SuggestedPrice? suggestedPriceFor({
    required int costInCents,
    int unitFactor = 1,
  }) {
    if (!useDefaultProfitMargin || costInCents <= 0) {
      return null;
    }
    final factor = unitFactor <= 0 ? 1 : unitFactor;
    final priceInCents = (costInCents * (1 + defaultProfitMargin / 100))
        .round();
    return SuggestedPrice(
      costInCents: costInCents,
      priceInCents: priceInCents,
      marginPercent: defaultProfitMargin,
      unitFactor: factor,
    );
  }

  String? get companyLogoUrl {
    final value = settings.companyLogoUrl?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  AppTaxIdLabel? get taxIdLabelPreset => AppTaxIdLabel.tryFromLabel(taxIdLabel);

  // ── Objeto respuesta ────────────────────────────────────────────────────

  InvoiceDisplayConfig get invoiceDisplayConfig => InvoiceDisplayConfig(
    showItemsSummary: showInvoiceItemsSummary,
    showOrderCreator: showInvoiceOrderCreator,
    showReturns: showInvoiceReturns,
    showExpirationAndBatch:
        invoiceExpirationAndBatchMode != ProductFeatureScope.none,
    showUniqueId: saleUniqueIdMode != ProductFeatureScope.none,
    saleUniqueIdLabel: saleUniqueIdLabel,
  );
}
