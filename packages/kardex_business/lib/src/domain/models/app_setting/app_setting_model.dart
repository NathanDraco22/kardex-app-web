import 'app_currency.dart';
import 'app_tax_id_label.dart';
import 'app_tax_label.dart';
import 'fiscal_settings.dart';
import 'price_labels_settings.dart';
import 'product_feature_scope.dart';
import 'purchase_entry_settings.dart';
import 'variant_attribute_definition.dart';

class AppSettingModel {
  /// Configuración de respaldo cuando todavía no se cargaron los ajustes.
  ///
  /// Todos los valores provienen del constructor para no duplicar defaults.
  static const AppSettingModel defaults = AppSettingModel(
    id: 'Default',
    createdAt: 0,
  );

  final String id;
  final bool useDefaultProfitMargin;
  final double defaultProfitMargin;
  final bool useExpirationDates;
  final bool useOrders;
  final bool useQuotations;
  final bool allowNegativeStock;
  final bool alertMinStock;
  final int defaultPaymentTermDays;
  final bool useHoldSales;
  final bool useQuickProductSearch;
  final bool autoAddProductByCodeInTerminal;
  final bool useCashDrawerButton;
  final bool useShifts;
  final bool chargeConvertedOrdersToShift;
  final bool requireShiftForConvertedOrders;
  final bool useInvoiceCancellations;
  final bool useReceiptCancellations;
  final bool allowCancellationsOutsideShift;
  final bool useDiscounts;
  final bool roundUpInvoiceTotals;
  final bool useClientPreferredPrices;
  final bool usePriceConditions;
  final bool useExtraPrices;
  final bool useProductName2;
  final String productName2Label;
  final bool useProductVariants;
  final List<VariantAttributeDefinition> variantAttributes;
  final PriceLabelsSettings priceLabels;
  final AppCurrency currency;
  final AppCurrency secondaryCurrency;
  final double exchangeRate;
  final bool showInvoiceTotalInSecondaryCurrency;
  final bool allowSecondaryCurrencyPayment;
  final bool useAbonoReceivedAmount;
  final bool useMixedPayments;
  final bool useBankAccounts;
  final bool confirmPaymentOnOrderConversion;
  final bool showInvoiceItemsSummary;
  final bool showInvoiceOrderCreator;
  final bool showInvoiceReturns;
  final String? companyLogoUrl;
  final String taxIdLabel;
  final String taxName;
  final double taxRate;
  final ProductFeatureScope invoiceExpirationAndBatchMode;
  final ProductFeatureScope saleUniqueIdMode;
  final String saleUniqueIdLabel;
  final PurchaseEntrySettings purchaseEntries;
  final FiscalSettings fiscal;
  final int createdAt;
  final int? updatedAt;

  const AppSettingModel({
    required this.id,
    this.useDefaultProfitMargin = false,
    this.defaultProfitMargin = 20.0,
    this.useExpirationDates = true,
    this.useOrders = true,
    this.useQuotations = true,
    this.allowNegativeStock = false,
    this.alertMinStock = true,
    this.defaultPaymentTermDays = 30,
    this.useHoldSales = true,
    this.useQuickProductSearch = false,
    this.autoAddProductByCodeInTerminal = true,
    this.useCashDrawerButton = false,
    this.useShifts = false,
    this.chargeConvertedOrdersToShift = false,
    this.requireShiftForConvertedOrders = false,
    this.useInvoiceCancellations = false,
    this.useReceiptCancellations = false,
    this.allowCancellationsOutsideShift = false,
    this.useDiscounts = false,
    this.roundUpInvoiceTotals = false,
    this.useClientPreferredPrices = true,
    this.usePriceConditions = false,
    this.useExtraPrices = false,
    this.useProductName2 = false,
    this.productName2Label = 'Nombre 2',
    this.useProductVariants = false,
    this.variantAttributes = const [],
    this.priceLabels = PriceLabelsSettings.defaults,
    this.currency = AppCurrency.nio,
    this.secondaryCurrency = AppCurrency.usd,
    this.exchangeRate = 0.0,
    this.showInvoiceTotalInSecondaryCurrency = false,
    this.allowSecondaryCurrencyPayment = false,
    this.useAbonoReceivedAmount = false,
    this.useMixedPayments = false,
    this.useBankAccounts = false,
    this.confirmPaymentOnOrderConversion = true,
    this.showInvoiceItemsSummary = false,
    this.showInvoiceOrderCreator = false,
    this.showInvoiceReturns = false,
    this.companyLogoUrl,
    this.taxIdLabel = 'RUC',
    this.taxName = 'IVA',
    this.taxRate = 15.0,
    this.invoiceExpirationAndBatchMode = ProductFeatureScope.none,
    this.saleUniqueIdMode = ProductFeatureScope.none,
    this.saleUniqueIdLabel = 'UID',
    this.purchaseEntries = PurchaseEntrySettings.defaults,
    this.fiscal = FiscalSettings.defaults,
    required this.createdAt,
    this.updatedAt,
  });

  factory AppSettingModel.fromJson(Map<String, dynamic> json) {
    return AppSettingModel(
      id: json['id'] as String? ?? 'Default',
      useDefaultProfitMargin: json['useDefaultProfitMargin'] as bool? ?? false,
      defaultProfitMargin:
          (json['defaultProfitMargin'] as num?)?.toDouble() ?? 20.0,
      useExpirationDates: json['useExpirationDates'] as bool? ?? true,
      useOrders: json['useOrders'] as bool? ?? true,
      useQuotations: json['useQuotations'] as bool? ?? true,
      allowNegativeStock: json['allowNegativeStock'] as bool? ?? false,
      alertMinStock: json['alertMinStock'] as bool? ?? true,
      defaultPaymentTermDays: json['defaultPaymentTermDays'] as int? ?? 30,
      useHoldSales: json['useHoldSales'] as bool? ?? true,
      useQuickProductSearch: json['useQuickProductSearch'] as bool? ?? false,
      autoAddProductByCodeInTerminal:
          json['autoAddProductByCodeInTerminal'] as bool? ?? true,
      useCashDrawerButton:
          json['useCashDrawerButton'] as bool? ?? false,
      useShifts: json['useShifts'] as bool? ?? false,
      chargeConvertedOrdersToShift:
          json['chargeConvertedOrdersToShift'] as bool? ?? false,
      requireShiftForConvertedOrders:
          json['requireShiftForConvertedOrders'] as bool? ?? false,
      useInvoiceCancellations:
          json['useInvoiceCancellations'] as bool? ?? false,
      useReceiptCancellations:
          json['useReceiptCancellations'] as bool? ?? false,
      allowCancellationsOutsideShift:
          json['allowCancellationsOutsideShift'] as bool? ?? false,
      useDiscounts: json['useDiscounts'] as bool? ?? false,
      roundUpInvoiceTotals: json['roundUpInvoiceTotals'] as bool? ?? false,
      useClientPreferredPrices:
          json['useClientPreferredPrices'] as bool? ?? true,
      usePriceConditions: json['usePriceConditions'] as bool? ?? false,
      useExtraPrices: json['useExtraPrices'] as bool? ?? false,
      useProductName2: json['useProductName2'] as bool? ?? false,
      productName2Label:
          normalizeProductName2Label(json['productName2Label'] as String?),
      priceLabels: json['priceLabels'] is Map<String, dynamic>
          ? PriceLabelsSettings.fromJson(
              json['priceLabels'] as Map<String, dynamic>,
            )
          : PriceLabelsSettings.defaults,
      currency: AppCurrency.fromCode(json['currency'] as String?),
      secondaryCurrency: AppCurrency.fromCode(
        json['secondaryCurrency'] as String?,
        fallback: AppCurrency.usd,
      ),
      exchangeRate: (json['exchangeRate'] as num?)?.toDouble() ?? 0.0,
      showInvoiceTotalInSecondaryCurrency:
          json['showInvoiceTotalInSecondaryCurrency'] as bool? ?? false,
      allowSecondaryCurrencyPayment:
          json['allowSecondaryCurrencyPayment'] as bool? ?? false,
      useAbonoReceivedAmount: json['useAbonoReceivedAmount'] as bool? ?? false,
      useMixedPayments: json['useMixedPayments'] as bool? ?? false,
      useBankAccounts: json['useBankAccounts'] as bool? ?? false,
      confirmPaymentOnOrderConversion:
          json['confirmPaymentOnOrderConversion'] as bool? ?? true,
      showInvoiceItemsSummary:
          json['showInvoiceItemsSummary'] as bool? ?? false,
      showInvoiceOrderCreator:
          json['showInvoiceOrderCreator'] as bool? ?? false,
      showInvoiceReturns: json['showInvoiceReturns'] as bool? ?? false,
      companyLogoUrl: json['companyLogoUrl'] as String?,
      taxIdLabel: AppTaxIdLabel.normalize(json['taxIdLabel'] as String?),
      taxName: AppTaxLabel.normalizeName(json['taxName'] as String?),
      taxRate: AppTaxLabel.normalizeRate(json['taxRate'] as num?),
      invoiceExpirationAndBatchMode: ProductFeatureScope.fromApi(
        json['invoiceExpirationAndBatchMode'] as String?,
      ),
      saleUniqueIdMode: ProductFeatureScope.fromApi(
        json['saleUniqueIdMode'] as String?,
      ),
      saleUniqueIdLabel: _normalizeUniqueIdLabel(
        json['saleUniqueIdLabel'] as String?,
      ),
      purchaseEntries: json['purchaseEntries'] is Map<String, dynamic>
          ? PurchaseEntrySettings.fromJson(
              json['purchaseEntries'] as Map<String, dynamic>,
            )
          : PurchaseEntrySettings.defaults,
      fiscal: json['fiscal'] is Map
          ? FiscalSettings.fromJson(
              Map<String, dynamic>.from(json['fiscal'] as Map),
            )
          : FiscalSettings.defaults,
      useProductVariants: json['useProductVariants'] as bool? ?? false,
      variantAttributes: json['variantAttributes'] is List
          ? (json['variantAttributes'] as List)
                .whereType<Map>()
                .map(
                  (e) => VariantAttributeDefinition.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList(growable: false)
          : const [],
      createdAt: json['createdAt'] as int? ?? 0,
      updatedAt: json['updatedAt'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'useDefaultProfitMargin': useDefaultProfitMargin,
      'defaultProfitMargin': defaultProfitMargin,
      'useExpirationDates': useExpirationDates,
      'useOrders': useOrders,
      'useQuotations': useQuotations,
      'allowNegativeStock': allowNegativeStock,
      'alertMinStock': alertMinStock,
      'defaultPaymentTermDays': defaultPaymentTermDays,
      'useHoldSales': useHoldSales,
      'useQuickProductSearch': useQuickProductSearch,
      'autoAddProductByCodeInTerminal': autoAddProductByCodeInTerminal,
      'useCashDrawerButton': useCashDrawerButton,
      'useShifts': useShifts,
      'chargeConvertedOrdersToShift': chargeConvertedOrdersToShift,
      'requireShiftForConvertedOrders': requireShiftForConvertedOrders,
      'useInvoiceCancellations': useInvoiceCancellations,
      'useReceiptCancellations': useReceiptCancellations,
      'allowCancellationsOutsideShift': allowCancellationsOutsideShift,
      'useDiscounts': useDiscounts,
      'roundUpInvoiceTotals': roundUpInvoiceTotals,
      'useClientPreferredPrices': useClientPreferredPrices,
      'usePriceConditions': usePriceConditions,
      'useExtraPrices': useExtraPrices,
      'useProductName2': useProductName2,
      'productName2Label': productName2Label,
      'useProductVariants': useProductVariants,
      'variantAttributes': variantAttributes.map((e) => e.toJson()).toList(),
      'priceLabels': priceLabels.toJson(),
      'currency': currency.code,
      'secondaryCurrency': secondaryCurrency.code,
      'exchangeRate': exchangeRate,
      'showInvoiceTotalInSecondaryCurrency':
          showInvoiceTotalInSecondaryCurrency,
      'allowSecondaryCurrencyPayment': allowSecondaryCurrencyPayment,
      'useAbonoReceivedAmount': useAbonoReceivedAmount,
      'useMixedPayments': useMixedPayments,
      'useBankAccounts': useBankAccounts,
      'confirmPaymentOnOrderConversion': confirmPaymentOnOrderConversion,
      'showInvoiceItemsSummary': showInvoiceItemsSummary,
      'showInvoiceOrderCreator': showInvoiceOrderCreator,
      'showInvoiceReturns': showInvoiceReturns,
      'companyLogoUrl': companyLogoUrl,
      'taxIdLabel': taxIdLabel,
      'taxName': taxName,
      'taxRate': taxRate,
      'invoiceExpirationAndBatchMode': invoiceExpirationAndBatchMode.apiValue,
      'saleUniqueIdMode': saleUniqueIdMode.apiValue,
      'saleUniqueIdLabel': saleUniqueIdLabel,
      'purchaseEntries': purchaseEntries.toJson(),
      'fiscal': fiscal.toJson(),
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  AppSettingModel copyWith({
    String? id,
    bool? useDefaultProfitMargin,
    double? defaultProfitMargin,
    bool? useExpirationDates,
    bool? useOrders,
    bool? useQuotations,
    bool? allowNegativeStock,
    bool? alertMinStock,
    int? defaultPaymentTermDays,
    bool? useHoldSales,
    bool? useQuickProductSearch,
    bool? autoAddProductByCodeInTerminal,
    bool? useCashDrawerButton,
    bool? useShifts,
    bool? chargeConvertedOrdersToShift,
    bool? requireShiftForConvertedOrders,
    bool? useInvoiceCancellations,
    bool? useReceiptCancellations,
    bool? allowCancellationsOutsideShift,
    bool? useDiscounts,
    bool? roundUpInvoiceTotals,
    bool? useClientPreferredPrices,
    bool? usePriceConditions,
    bool? useExtraPrices,
    bool? useProductName2,
    String? productName2Label,
    bool? useProductVariants,
    List<VariantAttributeDefinition>? variantAttributes,
    PriceLabelsSettings? priceLabels,
    AppCurrency? currency,
    AppCurrency? secondaryCurrency,
    double? exchangeRate,
    bool? showInvoiceTotalInSecondaryCurrency,
    bool? allowSecondaryCurrencyPayment,
    bool? useAbonoReceivedAmount,
    bool? useMixedPayments,
    bool? useBankAccounts,
    bool? confirmPaymentOnOrderConversion,
    bool? showInvoiceItemsSummary,
    bool? showInvoiceOrderCreator,
    bool? showInvoiceReturns,
    String? companyLogoUrl,
    String? taxIdLabel,
    String? taxName,
    double? taxRate,
    ProductFeatureScope? invoiceExpirationAndBatchMode,
    ProductFeatureScope? saleUniqueIdMode,
    String? saleUniqueIdLabel,
    PurchaseEntrySettings? purchaseEntries,
    FiscalSettings? fiscal,
    int? createdAt,
    int? updatedAt,
  }) {
    return AppSettingModel(
      id: id ?? this.id,
      useDefaultProfitMargin:
          useDefaultProfitMargin ?? this.useDefaultProfitMargin,
      defaultProfitMargin: defaultProfitMargin ?? this.defaultProfitMargin,
      useExpirationDates: useExpirationDates ?? this.useExpirationDates,
      useOrders: useOrders ?? this.useOrders,
      useQuotations: useQuotations ?? this.useQuotations,
      allowNegativeStock: allowNegativeStock ?? this.allowNegativeStock,
      alertMinStock: alertMinStock ?? this.alertMinStock,
      defaultPaymentTermDays:
          defaultPaymentTermDays ?? this.defaultPaymentTermDays,
      useHoldSales: useHoldSales ?? this.useHoldSales,
      useQuickProductSearch:
          useQuickProductSearch ?? this.useQuickProductSearch,
      autoAddProductByCodeInTerminal:
          autoAddProductByCodeInTerminal ?? this.autoAddProductByCodeInTerminal,
      useCashDrawerButton:
          useCashDrawerButton ?? this.useCashDrawerButton,
      useShifts: useShifts ?? this.useShifts,
      chargeConvertedOrdersToShift:
          chargeConvertedOrdersToShift ?? this.chargeConvertedOrdersToShift,
      requireShiftForConvertedOrders:
          requireShiftForConvertedOrders ?? this.requireShiftForConvertedOrders,
      useInvoiceCancellations:
          useInvoiceCancellations ?? this.useInvoiceCancellations,
      useReceiptCancellations:
          useReceiptCancellations ?? this.useReceiptCancellations,
      allowCancellationsOutsideShift:
          allowCancellationsOutsideShift ?? this.allowCancellationsOutsideShift,
      useDiscounts: useDiscounts ?? this.useDiscounts,
      roundUpInvoiceTotals: roundUpInvoiceTotals ?? this.roundUpInvoiceTotals,
      useClientPreferredPrices:
          useClientPreferredPrices ?? this.useClientPreferredPrices,
      usePriceConditions: usePriceConditions ?? this.usePriceConditions,
      useExtraPrices: useExtraPrices ?? this.useExtraPrices,
      useProductName2: useProductName2 ?? this.useProductName2,
      productName2Label: productName2Label == null
          ? this.productName2Label
          : normalizeProductName2Label(productName2Label),
      useProductVariants: useProductVariants ?? this.useProductVariants,
      variantAttributes: variantAttributes ?? this.variantAttributes,
      priceLabels: priceLabels ?? this.priceLabels,
      currency: currency ?? this.currency,
      secondaryCurrency: secondaryCurrency ?? this.secondaryCurrency,
      exchangeRate: exchangeRate ?? this.exchangeRate,
      showInvoiceTotalInSecondaryCurrency:
          showInvoiceTotalInSecondaryCurrency ??
          this.showInvoiceTotalInSecondaryCurrency,
      allowSecondaryCurrencyPayment:
          allowSecondaryCurrencyPayment ?? this.allowSecondaryCurrencyPayment,
      useAbonoReceivedAmount:
          useAbonoReceivedAmount ?? this.useAbonoReceivedAmount,
      useMixedPayments: useMixedPayments ?? this.useMixedPayments,
      useBankAccounts: useBankAccounts ?? this.useBankAccounts,
      confirmPaymentOnOrderConversion:
          confirmPaymentOnOrderConversion ??
          this.confirmPaymentOnOrderConversion,
      showInvoiceItemsSummary:
          showInvoiceItemsSummary ?? this.showInvoiceItemsSummary,
      showInvoiceOrderCreator:
          showInvoiceOrderCreator ?? this.showInvoiceOrderCreator,
      showInvoiceReturns: showInvoiceReturns ?? this.showInvoiceReturns,
      companyLogoUrl: companyLogoUrl ?? this.companyLogoUrl,
      taxIdLabel: taxIdLabel ?? this.taxIdLabel,
      taxName: taxName ?? this.taxName,
      taxRate: taxRate ?? this.taxRate,
      invoiceExpirationAndBatchMode:
          invoiceExpirationAndBatchMode ?? this.invoiceExpirationAndBatchMode,
      saleUniqueIdMode: saleUniqueIdMode ?? this.saleUniqueIdMode,
      saleUniqueIdLabel: saleUniqueIdLabel ?? this.saleUniqueIdLabel,
      purchaseEntries: purchaseEntries ?? this.purchaseEntries,
      fiscal: fiscal ?? this.fiscal,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static String _normalizeUniqueIdLabel(String? raw) {
    final trimmed = raw?.trim() ?? '';
    return trimmed.isEmpty ? 'UID' : trimmed;
  }

  /// Normaliza la etiqueta visual del segundo nombre de producto.
  ///
  /// Recorta espacios, aplica el fallback "Nombre 2" cuando queda vacía y
  /// limita la longitud a 16 caracteres.
  static String normalizeProductName2Label(String? raw) {
    final trimmed = raw?.trim() ?? '';
    final label = trimmed.isEmpty ? 'Nombre 2' : trimmed;
    return label.length <= 16 ? label : label.substring(0, 16);
  }
}

class UpdateAppSetting {
  final bool? useDefaultProfitMargin;
  final double? defaultProfitMargin;
  final bool? useExpirationDates;
  final bool? useOrders;
  final bool? useQuotations;
  final bool? allowNegativeStock;
  final bool? alertMinStock;
  final int? defaultPaymentTermDays;
  final bool? useHoldSales;
  final bool? useQuickProductSearch;
  final bool? autoAddProductByCodeInTerminal;
  final bool? useCashDrawerButton;
  final bool? useShifts;
  final bool? chargeConvertedOrdersToShift;
  final bool? requireShiftForConvertedOrders;
  final bool? useInvoiceCancellations;
  final bool? useReceiptCancellations;
  final bool? allowCancellationsOutsideShift;
  final bool? useDiscounts;
  final bool? roundUpInvoiceTotals;
  final bool? useClientPreferredPrices;
  final bool? usePriceConditions;
  final bool? useExtraPrices;
  final bool? useProductName2;
  final String? productName2Label;
  final bool? useProductVariants;
  final List<VariantAttributeDefinition>? variantAttributes;
  final PriceLabelsSettings? priceLabels;
  final AppCurrency? currency;
  final AppCurrency? secondaryCurrency;
  final double? exchangeRate;
  final bool? showInvoiceTotalInSecondaryCurrency;
  final bool? allowSecondaryCurrencyPayment;
  final bool? useAbonoReceivedAmount;
  final bool? useMixedPayments;
  final bool? useBankAccounts;
  final bool? confirmPaymentOnOrderConversion;
  final bool? showInvoiceItemsSummary;
  final bool? showInvoiceOrderCreator;
  final bool? showInvoiceReturns;
  final String? companyLogoUrl;
  final String? taxIdLabel;
  final String? taxName;
  final double? taxRate;
  final ProductFeatureScope? invoiceExpirationAndBatchMode;
  final ProductFeatureScope? saleUniqueIdMode;
  final String? saleUniqueIdLabel;
  final UpdatePurchaseEntrySettings? purchaseEntries;
  final UpdateFiscalSettings? fiscal;

  const UpdateAppSetting({
    this.useDefaultProfitMargin,
    this.defaultProfitMargin,
    this.useExpirationDates,
    this.useOrders,
    this.useQuotations,
    this.allowNegativeStock,
    this.alertMinStock,
    this.defaultPaymentTermDays,
    this.useHoldSales,
    this.useQuickProductSearch,
    this.autoAddProductByCodeInTerminal,
    this.useCashDrawerButton,
    this.useShifts,
    this.chargeConvertedOrdersToShift,
    this.requireShiftForConvertedOrders,
    this.useInvoiceCancellations,
    this.useReceiptCancellations,
    this.allowCancellationsOutsideShift,
    this.useDiscounts,
    this.roundUpInvoiceTotals,
    this.useClientPreferredPrices,
    this.usePriceConditions,
    this.useExtraPrices,
    this.useProductName2,
    this.productName2Label,
    this.useProductVariants,
    this.variantAttributes,
    this.priceLabels,
    this.currency,
    this.secondaryCurrency,
    this.exchangeRate,
    this.showInvoiceTotalInSecondaryCurrency,
    this.allowSecondaryCurrencyPayment,
    this.useAbonoReceivedAmount,
    this.useMixedPayments,
    this.useBankAccounts,
    this.confirmPaymentOnOrderConversion,
    this.showInvoiceItemsSummary,
    this.showInvoiceOrderCreator,
    this.showInvoiceReturns,
    this.companyLogoUrl,
    this.taxIdLabel,
    this.taxName,
    this.taxRate,
    this.invoiceExpirationAndBatchMode,
    this.saleUniqueIdMode,
    this.saleUniqueIdLabel,
    this.purchaseEntries,
    this.fiscal,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    if (useDefaultProfitMargin != null) {
      data['useDefaultProfitMargin'] = useDefaultProfitMargin;
    }
    if (defaultProfitMargin != null) {
      data['defaultProfitMargin'] = defaultProfitMargin;
    }
    if (useExpirationDates != null) {
      data['useExpirationDates'] = useExpirationDates;
    }
    if (useOrders != null) {
      data['useOrders'] = useOrders;
    }
    if (useQuotations != null) {
      data['useQuotations'] = useQuotations;
    }
    if (allowNegativeStock != null) {
      data['allowNegativeStock'] = allowNegativeStock;
    }
    if (alertMinStock != null) {
      data['alertMinStock'] = alertMinStock;
    }
    if (defaultPaymentTermDays != null) {
      data['defaultPaymentTermDays'] = defaultPaymentTermDays;
    }
    if (useHoldSales != null) {
      data['useHoldSales'] = useHoldSales;
    }
    if (useQuickProductSearch != null) {
      data['useQuickProductSearch'] = useQuickProductSearch;
    }
    if (autoAddProductByCodeInTerminal != null) {
      data['autoAddProductByCodeInTerminal'] = autoAddProductByCodeInTerminal;
    }
    if (useCashDrawerButton != null) {
      data['useCashDrawerButton'] = useCashDrawerButton;
    }
    if (useShifts != null) {
      data['useShifts'] = useShifts;
    }
    if (chargeConvertedOrdersToShift != null) {
      data['chargeConvertedOrdersToShift'] = chargeConvertedOrdersToShift;
    }
    if (requireShiftForConvertedOrders != null) {
      data['requireShiftForConvertedOrders'] = requireShiftForConvertedOrders;
    }
    if (useInvoiceCancellations != null) {
      data['useInvoiceCancellations'] = useInvoiceCancellations;
    }
    if (useReceiptCancellations != null) {
      data['useReceiptCancellations'] = useReceiptCancellations;
    }
    if (allowCancellationsOutsideShift != null) {
      data['allowCancellationsOutsideShift'] = allowCancellationsOutsideShift;
    }
    if (useDiscounts != null) {
      data['useDiscounts'] = useDiscounts;
    }
    if (roundUpInvoiceTotals != null) {
      data['roundUpInvoiceTotals'] = roundUpInvoiceTotals;
    }
    if (useClientPreferredPrices != null) {
      data['useClientPreferredPrices'] = useClientPreferredPrices;
    }
    if (usePriceConditions != null) {
      data['usePriceConditions'] = usePriceConditions;
    }
    if (useExtraPrices != null) {
      data['useExtraPrices'] = useExtraPrices;
    }
    if (useProductName2 != null) {
      data['useProductName2'] = useProductName2;
    }
    if (productName2Label != null) {
      data['productName2Label'] =
          AppSettingModel.normalizeProductName2Label(productName2Label);
    }
    if (useProductVariants != null) {
      data['useProductVariants'] = useProductVariants;
    }
    if (variantAttributes != null) {
      data['variantAttributes'] =
          variantAttributes!.map((e) => e.toJson()).toList();
    }
    if (priceLabels != null) {
      data['priceLabels'] = priceLabels!.toJson();
    }
    if (currency != null) {
      data['currency'] = currency!.code;
    }
    if (secondaryCurrency != null) {
      data['secondaryCurrency'] = secondaryCurrency!.code;
    }
    if (exchangeRate != null) {
      data['exchangeRate'] = exchangeRate;
    }
    if (showInvoiceTotalInSecondaryCurrency != null) {
      data['showInvoiceTotalInSecondaryCurrency'] =
          showInvoiceTotalInSecondaryCurrency;
    }
    if (allowSecondaryCurrencyPayment != null) {
      data['allowSecondaryCurrencyPayment'] = allowSecondaryCurrencyPayment;
    }
    if (useAbonoReceivedAmount != null) {
      data['useAbonoReceivedAmount'] = useAbonoReceivedAmount;
    }
    if (useMixedPayments != null) {
      data['useMixedPayments'] = useMixedPayments;
    }
    if (useBankAccounts != null) {
      data['useBankAccounts'] = useBankAccounts;
    }
    if (confirmPaymentOnOrderConversion != null) {
      data['confirmPaymentOnOrderConversion'] = confirmPaymentOnOrderConversion;
    }
    if (showInvoiceItemsSummary != null) {
      data['showInvoiceItemsSummary'] = showInvoiceItemsSummary;
    }
    if (showInvoiceOrderCreator != null) {
      data['showInvoiceOrderCreator'] = showInvoiceOrderCreator;
    }
    if (showInvoiceReturns != null) {
      data['showInvoiceReturns'] = showInvoiceReturns;
    }
    if (companyLogoUrl != null) {
      data['companyLogoUrl'] = companyLogoUrl;
    }
    if (taxIdLabel != null && taxIdLabel!.trim().isNotEmpty) {
      data['taxIdLabel'] = taxIdLabel!.trim();
    }
    if (taxName != null && taxName!.trim().isNotEmpty) {
      data['taxName'] = taxName!.trim();
    }
    if (taxRate != null) {
      data['taxRate'] = AppTaxLabel.normalizeRate(taxRate);
    }
    if (invoiceExpirationAndBatchMode != null) {
      data['invoiceExpirationAndBatchMode'] =
          invoiceExpirationAndBatchMode!.apiValue;
    }
    if (saleUniqueIdMode != null) {
      data['saleUniqueIdMode'] = saleUniqueIdMode!.apiValue;
    }
    if (saleUniqueIdLabel != null && saleUniqueIdLabel!.trim().isNotEmpty) {
      data['saleUniqueIdLabel'] = saleUniqueIdLabel!.trim();
    }
    if (purchaseEntries != null) {
      final purchaseEntriesJson = purchaseEntries!.toJson();
      if (purchaseEntriesJson.isNotEmpty) {
        data['purchaseEntries'] = purchaseEntriesJson;
      }
    }
    if (fiscal != null) {
      final fiscalJson = fiscal!.toJson();
      if (fiscalJson.isNotEmpty) {
        data['fiscal'] = fiscalJson;
      }
    }
    return data;
  }
}
