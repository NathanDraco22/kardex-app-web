import 'dart:typed_data';

import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/constants/route_names.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/widgets/dialogs/selectors/branch_selection_dialog.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_state.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/src/tools/uploaders/image_uploader.dart';
import 'currency_settings_dialog.dart';
import 'extra_prices_disable_confirmation_dialog.dart';
import 'fiscal_settings_dialog.dart';
import 'honduras_cai_authorizations_dialog.dart';
import 'price_labels_settings_dialog.dart';
import 'product_name2_label_settings_dialog.dart';
import 'tax_id_label_settings_dialog.dart';
import 'tax_settings_dialog.dart';
import 'widgets/variant_attributes_editor_dialog.dart';

class AppSettingsScreen extends StatelessWidget {
  const AppSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _AppSettingsView();
  }
}

class _AppSettingsView extends StatefulWidget {
  const _AppSettingsView();

  @override
  State<_AppSettingsView> createState() => _AppSettingsViewState();
}

class _AppSettingsViewState extends State<_AppSettingsView> {
  late final TextEditingController _profitMarginController;
  late final TextEditingController _paymentTermController;
  late final TextEditingController _saleUniqueIdLabelController;

  bool _initialized = false;
  String? _companyLogoUrl;
  Uint8List? _pendingCompanyLogoBytes;
  bool _isSavingCompanyLogo = false;
  bool _useDefaultProfitMargin = false;
  bool _useExpirationDates = true;
  bool _useOrders = true;
  bool _useQuotations = true;
  bool _allowNegativeStock = false;
  bool _alertMinStock = true;
  bool _useHoldSales = true;
  bool _useQuickProductSearch = false;
  bool _autoAddProductByCodeInTerminal = true;
  bool _useCashDrawerButton = false;
  bool _useShifts = false;
  bool _chargeConvertedOrdersToShift = false;
  bool _requireShiftForConvertedOrders = false;
  bool _useInvoiceCancellations = false;
  bool _useReceiptCancellations = false;
  bool _allowCancellationsOutsideShift = false;
  bool _useDiscounts = false;
  bool _roundUpInvoiceTotals = false;
  bool _useClientPreferredPrices = true;
  bool _usePriceConditions = false;
  bool _useExtraPrices = false;
  bool _useProductName2 = false;
  bool _useProductVariants = false;
  AppCurrency _currency = AppCurrency.nio;
  AppCurrency _secondaryCurrency = AppCurrency.usd;
  double _exchangeRate = 0.0;
  bool _showInvoiceTotalInSecondaryCurrency = false;
  bool _allowSecondaryCurrencyPayment = false;
  bool _useAbonoReceivedAmount = false;
  bool _useMixedPayments = false;
  bool _useBankAccounts = false;
  bool _confirmPaymentOnOrderConversion = true;
  bool _showInvoiceItemsSummary = false;
  bool _showInvoiceOrderCreator = false;
  bool _showInvoiceReturns = false;
  String _taxIdLabel = 'RUC';
  String _taxName = 'IVA';
  double _taxRate = 15.0;
  ProductFeatureScope _invoiceExpirationAndBatchMode = ProductFeatureScope.none;
  ProductFeatureScope _saleUniqueIdMode = ProductFeatureScope.none;
  PurchaseEntrySettings _purchaseEntries = PurchaseEntrySettings.defaults;

  @override
  void initState() {
    super.initState();
    _profitMarginController = TextEditingController();
    _paymentTermController = TextEditingController();
    _saleUniqueIdLabelController = TextEditingController(text: 'UID');

    final cubit = getIt<AppSettingsCubit>();
    if (cubit.currentSettings != null) {
      _syncWithSettings(cubit.currentSettings!);
    } else if (cubit.state is! AppSettingsLoaded) {
      cubit.loadSettings();
    }
  }

  @override
  void dispose() {
    _profitMarginController.dispose();
    _paymentTermController.dispose();
    _saleUniqueIdLabelController.dispose();
    super.dispose();
  }

  void _syncWithSettings(AppSettingModel settings) {
    if (!_initialized) {
      _useDefaultProfitMargin = settings.useDefaultProfitMargin;
      _profitMarginController.text = settings.defaultProfitMargin.toString();
      _useExpirationDates = settings.useExpirationDates;
      _useOrders = settings.useOrders;
      _useQuotations = settings.useQuotations;
      _allowNegativeStock = settings.allowNegativeStock;
      _alertMinStock = settings.alertMinStock;
      _paymentTermController.text = settings.defaultPaymentTermDays.toString();
      _useHoldSales = settings.useHoldSales;
      _useQuickProductSearch = settings.useQuickProductSearch;
      _autoAddProductByCodeInTerminal = settings.autoAddProductByCodeInTerminal;
      _useCashDrawerButton = settings.useCashDrawerButton;
      _useShifts = settings.useShifts;
      _chargeConvertedOrdersToShift = settings.chargeConvertedOrdersToShift;
      _requireShiftForConvertedOrders = settings.requireShiftForConvertedOrders;
      _useInvoiceCancellations = settings.useInvoiceCancellations;
      _useReceiptCancellations = settings.useReceiptCancellations;
      _allowCancellationsOutsideShift = settings.allowCancellationsOutsideShift;
      _useDiscounts = settings.useDiscounts;
      _roundUpInvoiceTotals = settings.roundUpInvoiceTotals;
      _useClientPreferredPrices = settings.useClientPreferredPrices;
      _usePriceConditions = settings.usePriceConditions;
      _useExtraPrices = settings.useExtraPrices;
      _useProductName2 = settings.useProductName2;
      _useProductVariants = settings.useProductVariants;
      _showInvoiceTotalInSecondaryCurrency = settings.showInvoiceTotalInSecondaryCurrency;
      _allowSecondaryCurrencyPayment = settings.allowSecondaryCurrencyPayment;
      _useAbonoReceivedAmount = settings.useAbonoReceivedAmount;
      _useMixedPayments = settings.useMixedPayments;
      _useBankAccounts = settings.useBankAccounts;
      _confirmPaymentOnOrderConversion = settings.confirmPaymentOnOrderConversion;
      _showInvoiceItemsSummary = settings.showInvoiceItemsSummary;
      _showInvoiceOrderCreator = settings.showInvoiceOrderCreator;
      _showInvoiceReturns = settings.showInvoiceReturns;
      _invoiceExpirationAndBatchMode = settings.invoiceExpirationAndBatchMode;
      _saleUniqueIdMode = settings.saleUniqueIdMode;
      _saleUniqueIdLabelController.text = settings.saleUniqueIdLabel;
      _purchaseEntries = settings.purchaseEntries;
      _initialized = true;
    }

    // La moneda y la tasa se guardan desde su propio diálogo, por lo que
    // siempre deben reflejar el estado vivo del Cubit.
    _currency = settings.currency;
    _secondaryCurrency = settings.secondaryCurrency;
    _exchangeRate = settings.exchangeRate;
    _companyLogoUrl = settings.companyLogoUrl;
    _taxIdLabel = settings.taxIdLabel;
    _taxName = settings.taxName;
    _taxRate = settings.taxRate;
  }

  static const double _fallbackProfitMargin = 20.0;
  static const int _fallbackPaymentTerm = 30;

  double get _profitMarginValue => double.tryParse(_profitMarginController.text.trim()) ?? _fallbackProfitMargin;

  int get _paymentTermValue => int.tryParse(_paymentTermController.text.trim()) ?? _fallbackPaymentTerm;

  String get _saleUniqueIdLabelValue {
    final trimmed = _saleUniqueIdLabelController.text.trim();
    return trimmed.isEmpty ? 'UID' : trimmed;
  }

  /// Fuerza el rebuild del punto ámbar del AppBar al escribir en los campos
  /// numéricos. Se invoca desde `onChanged`, no desde listeners del controller,
  /// para no disparar `setState` cuando `_syncWithSettings` asigna texto durante
  /// el build.
  void _onFieldChanged() {
    if (!mounted) return;
    setState(() {});
  }

  /// Compara solo los parámetros que guarda el botón "Guardar" del AppBar.
  /// Moneda, tasa y logo se guardan de inmediato en su propio flujo.
  bool _hasUnsavedChanges(AppSettingModel settings) {
    return _useDefaultProfitMargin != settings.useDefaultProfitMargin ||
        _profitMarginValue != settings.defaultProfitMargin ||
        _useExpirationDates != settings.useExpirationDates ||
        _useOrders != settings.useOrders ||
        _useQuotations != settings.useQuotations ||
        _allowNegativeStock != settings.allowNegativeStock ||
        _alertMinStock != settings.alertMinStock ||
        _paymentTermValue != settings.defaultPaymentTermDays ||
        _useHoldSales != settings.useHoldSales ||
        _useQuickProductSearch != settings.useQuickProductSearch ||
        _autoAddProductByCodeInTerminal != settings.autoAddProductByCodeInTerminal ||
        _useCashDrawerButton != settings.useCashDrawerButton ||
        _useShifts != settings.useShifts ||
        _chargeConvertedOrdersToShift != settings.chargeConvertedOrdersToShift ||
        _requireShiftForConvertedOrders != settings.requireShiftForConvertedOrders ||
        _useInvoiceCancellations != settings.useInvoiceCancellations ||
        _useReceiptCancellations != settings.useReceiptCancellations ||
        _allowCancellationsOutsideShift != settings.allowCancellationsOutsideShift ||
        _useDiscounts != settings.useDiscounts ||
        _roundUpInvoiceTotals != settings.roundUpInvoiceTotals ||
        _useClientPreferredPrices != settings.useClientPreferredPrices ||
        _usePriceConditions != settings.usePriceConditions ||
        _useExtraPrices != settings.useExtraPrices ||
        _useProductName2 != settings.useProductName2 ||
        _useProductVariants != settings.useProductVariants ||
        _showInvoiceTotalInSecondaryCurrency != settings.showInvoiceTotalInSecondaryCurrency ||
        _allowSecondaryCurrencyPayment != settings.allowSecondaryCurrencyPayment ||
        _useAbonoReceivedAmount != settings.useAbonoReceivedAmount ||
        _useMixedPayments != settings.useMixedPayments ||
        _useBankAccounts != settings.useBankAccounts ||
        _confirmPaymentOnOrderConversion != settings.confirmPaymentOnOrderConversion ||
        _showInvoiceItemsSummary != settings.showInvoiceItemsSummary ||
        _showInvoiceOrderCreator != settings.showInvoiceOrderCreator ||
        _invoiceExpirationAndBatchMode != settings.invoiceExpirationAndBatchMode ||
        _saleUniqueIdMode != settings.saleUniqueIdMode ||
        _saleUniqueIdLabelValue != settings.saleUniqueIdLabel ||
        _purchaseEntries != settings.purchaseEntries;
  }

  /// Construye un PATCH parcial con solo los campos que cambiaron respecto de
  /// [settings]. Evita que dos sesiones de configuración se sobrescriban entre sí.
  UpdateAppSetting _buildChangedUpdate(AppSettingModel settings) {
    final profitMargin = _profitMarginValue;
    final paymentTerm = _paymentTermValue;
    T? changed<T>(T local, T remote) => local == remote ? null : local;

    final currentPurchaseEntries = settings.purchaseEntries;
    final purchaseEntriesUpdate = _purchaseEntries == currentPurchaseEntries
        ? null
        : UpdatePurchaseEntrySettings(
            enabled: changed(
              _purchaseEntries.enabled,
              currentPurchaseEntries.enabled,
            ),
            useBonus: changed(
              _purchaseEntries.useBonus,
              currentPurchaseEntries.useBonus,
            ),
            useInvoiceDiscount: changed(
              _purchaseEntries.useInvoiceDiscount,
              currentPurchaseEntries.useInvoiceDiscount,
            ),
            useAdditionalDiscount: changed(
              _purchaseEntries.useAdditionalDiscount,
              currentPurchaseEntries.useAdditionalDiscount,
            ),
            useSalePriceUpdate: changed(
              _purchaseEntries.useSalePriceUpdate,
              currentPurchaseEntries.useSalePriceUpdate,
            ),
            applyGlobalDiscountsToCost: changed(
              _purchaseEntries.applyGlobalDiscountsToCost,
              currentPurchaseEntries.applyGlobalDiscountsToCost,
            ),
          );

    return UpdateAppSetting(
      useDefaultProfitMargin: changed(_useDefaultProfitMargin, settings.useDefaultProfitMargin),
      defaultProfitMargin: changed(profitMargin, settings.defaultProfitMargin),
      useExpirationDates: changed(_useExpirationDates, settings.useExpirationDates),
      useOrders: changed(_useOrders, settings.useOrders),
      useQuotations: changed(_useQuotations, settings.useQuotations),
      allowNegativeStock: changed(_allowNegativeStock, settings.allowNegativeStock),
      alertMinStock: changed(_alertMinStock, settings.alertMinStock),
      defaultPaymentTermDays: changed(paymentTerm, settings.defaultPaymentTermDays),
      useHoldSales: changed(_useHoldSales, settings.useHoldSales),
      useQuickProductSearch: changed(_useQuickProductSearch, settings.useQuickProductSearch),
      autoAddProductByCodeInTerminal: changed(
        _autoAddProductByCodeInTerminal,
        settings.autoAddProductByCodeInTerminal,
      ),
      useCashDrawerButton: changed(
        _useCashDrawerButton,
        settings.useCashDrawerButton,
      ),
      useShifts: changed(_useShifts, settings.useShifts),
      chargeConvertedOrdersToShift: changed(
        _chargeConvertedOrdersToShift,
        settings.chargeConvertedOrdersToShift,
      ),
      requireShiftForConvertedOrders: changed(
        _requireShiftForConvertedOrders,
        settings.requireShiftForConvertedOrders,
      ),
      useInvoiceCancellations: changed(
        _useInvoiceCancellations,
        settings.useInvoiceCancellations,
      ),
      useReceiptCancellations: changed(
        _useReceiptCancellations,
        settings.useReceiptCancellations,
      ),
      allowCancellationsOutsideShift: changed(
        _allowCancellationsOutsideShift,
        settings.allowCancellationsOutsideShift,
      ),
      useDiscounts: changed(_useDiscounts, settings.useDiscounts),
      roundUpInvoiceTotals: changed(_roundUpInvoiceTotals, settings.roundUpInvoiceTotals),
      useClientPreferredPrices: changed(
        _useClientPreferredPrices,
        settings.useClientPreferredPrices,
      ),
      usePriceConditions: changed(
        _usePriceConditions,
        settings.usePriceConditions,
      ),
      useExtraPrices: changed(
        _useExtraPrices,
        settings.useExtraPrices,
      ),
      useProductName2: changed(
        _useProductName2,
        settings.useProductName2,
      ),
      useProductVariants: changed(
        _useProductVariants,
        settings.useProductVariants,
      ),
      showInvoiceTotalInSecondaryCurrency: changed(
        _showInvoiceTotalInSecondaryCurrency,
        settings.showInvoiceTotalInSecondaryCurrency,
      ),
      allowSecondaryCurrencyPayment: changed(
        _allowSecondaryCurrencyPayment,
        settings.allowSecondaryCurrencyPayment,
      ),
      useAbonoReceivedAmount: changed(
        _useAbonoReceivedAmount,
        settings.useAbonoReceivedAmount,
      ),
      useMixedPayments: changed(
        _useMixedPayments,
        settings.useMixedPayments,
      ),
      useBankAccounts: changed(
        _useBankAccounts,
        settings.useBankAccounts,
      ),
      confirmPaymentOnOrderConversion: changed(
        _confirmPaymentOnOrderConversion,
        settings.confirmPaymentOnOrderConversion,
      ),
      showInvoiceItemsSummary: changed(
        _showInvoiceItemsSummary,
        settings.showInvoiceItemsSummary,
      ),
      showInvoiceOrderCreator: changed(
        _showInvoiceOrderCreator,
        settings.showInvoiceOrderCreator,
      ),
      showInvoiceReturns: changed(
        _showInvoiceReturns,
        settings.showInvoiceReturns,
      ),
      invoiceExpirationAndBatchMode: changed(
        _invoiceExpirationAndBatchMode,
        settings.invoiceExpirationAndBatchMode,
      ),
      saleUniqueIdMode: changed(
        _saleUniqueIdMode,
        settings.saleUniqueIdMode,
      ),
      saleUniqueIdLabel: changed(
        _saleUniqueIdLabelValue,
        settings.saleUniqueIdLabel,
      ),
      purchaseEntries: purchaseEntriesUpdate,
    );
  }

  PurchaseEntrySettings _purchaseEntrySettingsFor({
    bool? enabled,
    bool? useBonus,
    bool? useInvoiceDiscount,
    bool? useAdditionalDiscount,
    bool? useSalePriceUpdate,
    bool? applyGlobalDiscountsToCost,
  }) {
    return _purchaseEntries.copyWith(
      enabled: enabled,
      useBonus: useBonus,
      useInvoiceDiscount: useInvoiceDiscount,
      useAdditionalDiscount: useAdditionalDiscount,
      useSalePriceUpdate: useSalePriceUpdate,
      applyGlobalDiscountsToCost: applyGlobalDiscountsToCost,
    );
  }

  void _applyPurchaseEntryPreset(PurchaseEntrySettings preset) {
    setState(() {
      _purchaseEntries = preset;
    });
  }

  Future<void> _saveSettings() async {
    final cubit = getIt<AppSettingsCubit>();
    final currentSettings = cubit.currentSettings;

    if (currentSettings == null) {
      _showSettingsSnackBar(
        "No hay configuración cargada. Recarga e intenta de nuevo.",
        isError: true,
      );
      return;
    }

    final update = _buildChangedUpdate(currentSettings);
    if (update.toJson().isEmpty) {
      _showSettingsSnackBar("No hay cambios para guardar.");
      return;
    }

    final success = await cubit.updateSettings(update);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Configuraciones guardadas exitosamente"),
            backgroundColor: Colors.teal,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Error al guardar la configuración"),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _openCurrencySettingsDialog() async {
    final policy = getIt<AppSettingsCubit>().policy;
    final saved = await showCurrencySettingsDialog(
      context,
      primaryCurrency: _currency,
      secondaryCurrency: _secondaryCurrency,
      exchangeRate: _exchangeRate,
      allowsCurrencyChange: policy.allowsCurrencyChange,
      lockedCurrencyCode: policy.lockedCurrencyCode,
    );

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Moneda y tasa de cambio actualizadas"),
          backgroundColor: Colors.teal,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openTaxIdLabelSettingsDialog() async {
    final saved = await showTaxIdLabelSettingsDialog(
      context,
      currentLabel: _taxIdLabel,
    );

    if (saved == true && mounted) {
      _showSettingsSnackBar("Etiqueta tributaria actualizada");
    }
  }

  Future<void> _openProductName2LabelSettingsDialog() async {
    final currentLabel = getIt<AppSettingsCubit>().policy.productName2Label;
    final saved = await showProductName2LabelSettingsDialog(
      context,
      currentLabel: currentLabel,
    );

    if (saved == true && mounted) {
      _showSettingsSnackBar("Nombre del campo actualizado");
    }
  }

  Future<void> _onProductVariantsChanged(bool val) async {
    if (!val) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Desactivar variantes de producto'),
          content: const Text(
            'Los productos padres e hijos existentes conservarán sus registros, '
            'pero dejarán de agruparse en el POS y en las búsquedas.\n\n'
            '¿Deseas desactivar las variantes de producto?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Desactivar'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      setState(() => _useProductVariants = false);
      return;
    }

    setState(() => _useProductVariants = true);

    final currentAttributes =
        getIt<AppSettingsCubit>().currentSettings?.variantAttributes ??
            const [];
    if (currentAttributes.isNotEmpty || !mounted) return;

    final shouldConfigure = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Configurar atributos sugeridos'),
        content: const Text(
          'Aún no tienes atributos de variantes configurados (por ejemplo, '
          'Talla o Color). ¿Deseas configurar tus atributos o cargar un preset '
          'ahora?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Más tarde'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Configurar ahora'),
          ),
        ],
      ),
    );
    if (shouldConfigure == true && mounted) {
      await _openVariantAttributesEditorDialog();
    }
  }

  Future<void> _openVariantAttributesEditorDialog() async {
    final cubit = getIt<AppSettingsCubit>();
    final currentAttributes =
        cubit.currentSettings?.variantAttributes ?? const [];
    final result = await showVariantAttributesEditorDialog(
      context,
      initialAttributes: currentAttributes,
    );
    if (result == null || !mounted) return;

    final success = await cubit.updateSettings(
      UpdateAppSetting(variantAttributes: result),
    );
    if (!mounted) return;
    _showSettingsSnackBar(
      success
          ? "Atributos sugeridos actualizados"
          : "No se pudieron guardar los atributos sugeridos",
      isError: !success,
    );
  }

  String _variantAttributesSummary(List<VariantAttributeDefinition> attributes) {
    if (attributes.isEmpty) return "Sin atributos configurados";
    return attributes.map((a) => a.name).join(', ');
  }

  Future<void> _openPriceLabelsSettingsDialog() async {
    final settings = getIt<AppSettingsCubit>().currentSettings;
    if (settings == null) {
      _showSettingsSnackBar(
        "No hay configuración cargada. Recarga e intenta de nuevo.",
        isError: true,
      );
      return;
    }

    final saved = await showPriceLabelsSettingsDialog(
      context,
      currentLabels: settings.priceLabels,
      useExtraPrices: _useExtraPrices,
    );

    if (saved == true && mounted) {
      _showSettingsSnackBar("Nombres de precios actualizados");
    }
  }

  String get _priceLabelsSummary {
    final policy = getIt<AppSettingsCubit>().policy;
    final maxLevel = _useExtraPrices ? 6 : 4;
    return [
      for (var level = 1; level <= maxLevel; level++)
        policy.priceLabelFor(level),
    ].join(' · ');
  }

  Future<void> _onExtraPricesChanged(bool value) async {
    if (!value && _useExtraPrices) {
      final confirmed = await showExtraPricesDisableConfirmationDialog(
        context,
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _useExtraPrices = value);
  }

  Future<void> _openTaxSettingsDialog() async {
    final saved = await showTaxSettingsDialog(
      context,
      currentName: _taxName,
      currentRate: _taxRate,
    );

    if (saved == true && mounted) {
      _showSettingsSnackBar("Configuración de impuesto actualizada");
    }
  }

  Future<void> _openFiscalSettingsDialog(AppSettingModel settings) async {
    final saved = await showFiscalSettingsDialog(context, settings);

    if (saved == true && mounted) {
      _showSettingsSnackBar("Configuración fiscal actualizada");
    }
  }

  Future<void> _openHondurasCaiAuthorizationsDialog() async {
    await showHondurasCaiAuthorizationsDialog(context);
  }

  void _showSettingsSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : Colors.teal,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  ImageProvider? get _companyLogoImageProvider {
    final pendingBytes = _pendingCompanyLogoBytes;
    if (pendingBytes != null && pendingBytes.isNotEmpty) {
      return MemoryImage(pendingBytes);
    }

    final url = (_companyLogoUrl ?? '').trim();
    if (url.isEmpty) return null;

    return CachedNetworkImageProvider(
      url,
      cacheManager: AppImageCacheManager.instance,
      imageRenderMethodForWeb: ImageRenderMethodForWeb.HtmlImage,
    );
  }

  Future<void> _pickCompanyLogo() async {
    if (_isSavingCompanyLogo) return;

    final intent = await showImageSelectorDialog(
      context: context,
      initialImage: _companyLogoImageProvider,
      encodeAsPng: true,
    );

    if (intent == null || !mounted) return;

    switch (intent) {
      case NewImageIntent(:final bytes):
        await _uploadCompanyLogo(bytes);
      case ChangeImageIntent(:final bytes):
        await _uploadCompanyLogo(bytes);
      case DeleteImageIntent():
        await _clearCompanyLogo(confirm: false);
    }
  }

  Future<void> _uploadCompanyLogo(Uint8List bytes) async {
    setState(() {
      _pendingCompanyLogoBytes = bytes;
      _isSavingCompanyLogo = true;
    });

    try {
      final uploadFileName = 'company_logo_${DateTime.now().millisecondsSinceEpoch}.png';
      final url = await ImageUploader.uploadImage(
        bytes: bytes,
        fileName: uploadFileName,
        mediaType: 'image/png',
      );

      final success = await getIt<AppSettingsCubit>().updateSettings(
        UpdateAppSetting(companyLogoUrl: url),
      );

      if (!mounted) return;

      if (success) {
        setState(() => _companyLogoUrl = url);
        _showSettingsSnackBar("Logo de la empresa actualizado");
      } else {
        _showSettingsSnackBar(
          "No se pudo guardar el logo. Inténtalo de nuevo.",
          isError: true,
        );
      }
    } catch (_) {
      if (mounted) {
        _showSettingsSnackBar(
          "No se pudo subir la imagen. Inténtalo de nuevo.",
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _pendingCompanyLogoBytes = null;
          _isSavingCompanyLogo = false;
        });
      }
    }
  }

  Future<void> _removeCompanyLogo() => _clearCompanyLogo(confirm: true);

  Future<void> _clearCompanyLogo({required bool confirm}) async {
    if (confirm) {
      final confirmed = await DialogManager.confirmActionDialog(
        context,
        "¿Quitar el logo de la empresa?",
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _isSavingCompanyLogo = true);

    try {
      final success = await getIt<AppSettingsCubit>().updateSettings(
        const UpdateAppSetting(companyLogoUrl: ""),
      );

      if (!mounted) return;

      if (success) {
        setState(() {
          _companyLogoUrl = "";
          _pendingCompanyLogoBytes = null;
        });
        _showSettingsSnackBar("Logo de la empresa eliminado");
      } else {
        _showSettingsSnackBar(
          "No se pudo quitar el logo. Inténtalo de nuevo.",
          isError: true,
        );
      }
    } catch (_) {
      if (mounted) {
        _showSettingsSnackBar(
          "No se pudo quitar el logo. Inténtalo de nuevo.",
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSavingCompanyLogo = false);
      }
    }
  }

  String _formatExchangeRate(double rate) {
    if (rate <= 0) return '—';
    return NumberFormat('#,##0.####', 'en_US').format(rate);
  }

  Widget _buildCurrencySummaryTile({required bool isSaving}) {
    final policy = getIt<AppSettingsCubit>().policy;
    final isCurrencyLocked = !policy.allowsCurrencyChange;
    final hasRate = _exchangeRate > 0;
    final rateLabel = hasRate
        ? '1 ${_secondaryCurrency.symbol} = ${_currency.symbol}${_formatExchangeRate(_exchangeRate)}'
        : 'Tasa de cambio sin configurar';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.teal.shade100),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: isSaving ? null : _openCurrencySettingsDialog,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.currency_exchange_rounded,
                  color: Colors.teal.shade700,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            "Moneda y tasa de cambio",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: Colors.teal.shade700,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _CurrencyBadge(currency: _currency),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: Colors.grey.shade500,
                        ),
                        _CurrencyBadge(currency: _secondaryCurrency),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      rateLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: hasRate ? Colors.teal.shade900 : Colors.orange.shade800,
                      ),
                    ),
                    if (isCurrencyLocked) ...[
                      const SizedBox(height: 6),
                      Text(
                        "En Honduras SAR la moneda está fijada a Lempiras (HNL).",
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.amber.shade900,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTaxSettingsSummaryTile({required bool isSaving}) {
    final formattedRate = AppTaxLabel.formatRate(_taxRate);
    final preset = AppTaxLabel.tryFromLabel(_taxName);
    final subtitle = preset != null
        ? '${preset.label} ($formattedRate%)  ·  ${preset.countries}'
        : '$_taxName ($formattedRate%)  ·  Personalizado';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.teal.shade100),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: isSaving ? null : _openTaxSettingsDialog,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.percent_rounded,
                  color: Colors.teal.shade700,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            "Impuesto",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: Colors.teal.shade700,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.teal.shade900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFiscalSettingsSummaryTile({
    required bool isSaving,
    required AppSettingModel settings,
    required AppSettingsPolicy policy,
  }) {
    final fiscalPolicy = policy.fiscalPolicy;
    final regimeLabel = fiscalRegimeDisplayLabel(fiscalPolicy.regime);
    final subtitle = fiscalPolicy.isFiscalEnabled
        ? '$regimeLabel  ·  ${fiscalPolicy.pricesIncludeTax ? "Precios con impuesto incluido" : "Precios más impuesto"}'
        : regimeLabel;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.teal.shade100),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: isSaving ? null : () => _openFiscalSettingsDialog(settings),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.account_balance_rounded,
                  color: Colors.teal.shade700,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            "País Fiscal",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: Colors.teal.shade700,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.teal.shade900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHondurasCaiAuthorizationsTile({required bool isSaving}) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.teal.shade100),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: isSaving ? null : _openHondurasCaiAuthorizationsDialog,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.confirmation_number_outlined,
                  color: Colors.teal.shade700,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            "Rangos CAI (Honduras SAR)",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.open_in_new_rounded,
                          size: 18,
                          color: Colors.teal.shade700,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Gestionar autorizaciones CAI, activación y conciliación por sucursal",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.teal.shade900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTaxIdLabelSummaryTile({required bool isSaving}) {
    final preset = AppTaxIdLabel.tryFromLabel(_taxIdLabel);
    final subtitle = preset != null ? '${preset.label}  ·  ${preset.countries}' : '$_taxIdLabel  ·  Personalizado';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.teal.shade100),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: isSaving ? null : _openTaxIdLabelSettingsDialog,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.badge_outlined,
                  color: Colors.teal.shade700,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            "Identificación tributaria",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: Colors.teal.shade700,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.teal.shade900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInvoiceSecondaryTotalSwitch({required bool isSaving}) {
    final hasRate = _exchangeRate > 0;
    final isEnabled = _showInvoiceTotalInSecondaryCurrency;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
            secondary: Icon(
              Icons.receipt_long_rounded,
              color: Colors.teal.shade700,
            ),
            title: Text(
              "Mostrar total de facturas en moneda secundaria (${_secondaryCurrency.code})",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              "Agrega el equivalente en ${_secondaryCurrency.symbol} después del total final en el visor, PDF y ticket.",
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black54,
              ),
            ),
            value: isEnabled,
            onChanged: isSaving
                ? null
                : (value) {
                    setState(() {
                      _showInvoiceTotalInSecondaryCurrency = value;
                    });
                  },
          ),
          if (isEnabled && !hasRate)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: Colors.orange.shade800,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Configura una tasa de cambio mayor que cero para que el total secundario aparezca en las facturas.",
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.orange.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSecondaryPaymentSwitch({required bool isSaving}) {
    final hasRate = _exchangeRate > 0;
    final isEnabled = _allowSecondaryCurrencyPayment;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
            secondary: Icon(
              Icons.currency_exchange_rounded,
              color: Colors.teal.shade700,
            ),
            title: Text(
              "Permitir cobro en moneda secundaria (${_secondaryCurrency.code})",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              "Habilita el selector de ${_secondaryCurrency.code} al cobrar facturas y registrar abonos.",
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black54,
              ),
            ),
            value: isEnabled,
            onChanged: isSaving
                ? null
                : (value) {
                    setState(() {
                      _allowSecondaryCurrencyPayment = value;
                    });
                  },
          ),
          if (isEnabled && !hasRate)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: Colors.orange.shade800,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Configura una tasa de cambio mayor que cero para poder recibir pagos en ${_secondaryCurrency.code}.",
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.orange.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInvoiceDisplaySection({required bool isSaving}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(
          icon: Icons.receipt_long_rounded,
          title: "Visualización en Facturas",
          subtitle: "Controla qué datos opcionales se muestran en visor, PDF y ticket térmico",
        ),
        const SizedBox(height: 8),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                title: const Text(
                  "Mostrar resumen de ítems en facturas",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  "Muestra el total de ítems y la cantidad total en el visor, PDF y ticket térmico.",
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
                value: _showInvoiceItemsSummary,
                onChanged: isSaving
                    ? null
                    : (value) {
                        setState(() {
                          _showInvoiceItemsSummary = value;
                        });
                      },
              ),
              const Divider(height: 1),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                title: const Text(
                  "Mostrar creador de orden o cotización en facturas",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  "Muestra quién creó y quién facturó la orden o cotización de origen en el visor, PDF y ticket térmico.",
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
                value: _showInvoiceOrderCreator,
                onChanged: isSaving
                    ? null
                    : (value) {
                        setState(() {
                          _showInvoiceOrderCreator = value;
                        });
                      },
              ),
              const Divider(height: 1),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                title: const Text(
                  "Mostrar devoluciones y notas de crédito en factura",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  "Incluye devoluciones confirmadas, notas de crédito aprobadas y el total neto en el PDF y ticket térmico de facturas estándar.",
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
                value: _showInvoiceReturns,
                onChanged: isSaving
                    ? null
                    : (value) {
                        setState(() {
                          _showInvoiceReturns = value;
                        });
                      },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProductFeatureScopeTile({
    required String title,
    required String subtitle,
    required ProductFeatureScope value,
    required bool enabled,
    required ValueChanged<ProductFeatureScope> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          Text(subtitle, style: const TextStyle(fontSize: 13, color: Colors.black54)),
          SegmentedButton<ProductFeatureScope>(
            segments: ProductFeatureScope.values
                .map(
                  (scope) => ButtonSegment<ProductFeatureScope>(
                    value: scope,
                    label: Text(scope.label),
                  ),
                )
                .toList(),
            selected: {value},
            onSelectionChanged: enabled ? (selection) => onChanged(selection.first) : null,
          ),
        ],
      ),
    );
  }

  Widget _buildCompanyLogoCard({required bool isSaving}) {
    final hasLogo = (_companyLogoUrl ?? '').trim().isNotEmpty || _pendingCompanyLogoBytes != null;
    final isBusy = _isSavingCompanyLogo;
    final isDisabled = isSaving || isBusy;

    final preview = Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 140,
          height: 140,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: CompanyLogo(
            imageUrl: _companyLogoUrl,
            localBytes: _pendingCompanyLogoBytes,
            fit: BoxFit.contain,
            borderRadius: BorderRadius.circular(10),
            fallback: Center(
              child: Icon(
                Icons.business_rounded,
                size: 42,
                color: Colors.grey.shade400,
              ),
            ),
            placeholder: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
        if (isBusy)
          Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              color: Colors.black45,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Center(
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2.5,
              ),
            ),
          ),
      ],
    );

    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.tonalIcon(
          onPressed: isDisabled ? null : _pickCompanyLogo,
          icon: Icon(
            hasLogo ? Icons.swap_horiz_rounded : Icons.upload_rounded,
            size: 18,
          ),
          label: Text(hasLogo ? "Cambiar imagen" : "Subir imagen"),
        ),
        if (hasLogo)
          TextButton.icon(
            onPressed: isDisabled ? null : _removeCompanyLogo,
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text("Quitar"),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
          ),
      ],
    );

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Logo de la empresa",
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          "Se mostrará en el inicio y en el selector de sucursales. Es solo estético: no se usa en facturas, tickets ni reportes.",
          style: TextStyle(
            fontSize: 13,
            height: 1.35,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 12),
        actions,
      ],
    );

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 560;
            if (isNarrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  preview,
                  const SizedBox(height: 14),
                  info,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                preview,
                const SizedBox(width: 18),
                Expanded(child: info),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appSettingsCubit = getIt<AppSettingsCubit>();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Configuraciones del Sistema",
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          BlocBuilder<AppSettingsCubit, AppSettingsState>(
            bloc: appSettingsCubit,
            builder: (context, state) {
              final currentSettings = appSettingsCubit.currentSettings;
              final hasUnsavedChanges = currentSettings != null && _hasUnsavedChanges(currentSettings);
              return IconButton(
                icon: const Icon(Icons.refresh_rounded),
                tooltip: "Recargar",
                onPressed: hasUnsavedChanges
                    ? null
                    : () {
                        setState(() {
                          _initialized = false;
                        });
                        appSettingsCubit.loadSettings();
                      },
              );
            },
          ),
          BlocBuilder<AppSettingsCubit, AppSettingsState>(
            bloc: appSettingsCubit,
            builder: (context, state) {
              final isBusy = state is AppSettingsSaving || _isSavingCompanyLogo;
              final currentSettings = appSettingsCubit.currentSettings;
              final hasUnsavedChanges = currentSettings != null && _hasUnsavedChanges(currentSettings);

              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: SizedBox(
                  height: 48,
                  child: TertiaryMenuButton(
                    foregroundColor: hasUnsavedChanges ? Colors.amber : Colors.white,
                    tooltip: "Guardar configuraciones",
                    onPressed: isBusy || state is AppSettingsLoading || state is AppSettingsInitial
                        ? null
                        : _saveSettings,
                    icon: isBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_rounded, size: 18),
                    label: Text(isBusy ? "Guardando..." : "Guardar"),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<AppSettingsCubit, AppSettingsState>(
        bloc: appSettingsCubit,
        listener: (context, state) {
          if (state is AppSettingsLoaded) {
            _syncWithSettings(state.settings);
          } else if (state is AppSettingsError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.redAccent,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is AppSettingsLoading && !_initialized) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is AppSettingsError && !_initialized) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: Colors.redAccent,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      state.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () {
                        setState(() => _initialized = false);
                        getIt<AppSettingsCubit>().loadSettings();
                      },
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text("Reintentar"),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is AppSettingsLoaded) {
            _syncWithSettings(state.settings);
          }

          final isSaving = state is AppSettingsSaving || _isSavingCompanyLogo;
          final cubit = getIt<AppSettingsCubit>();
          final currentSettings =
              cubit.currentSettings ?? AppSettingModel.defaults;
          final policy = cubit.policy;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                children: [
                  _buildSectionHeader(
                    icon: Icons.business_rounded,
                    title: "Identidad de la empresa",
                    subtitle: "Imagen corporativa para el inicio y el selector de sucursales",
                  ),
                  const SizedBox(height: 8),
                  _buildCompanyLogoCard(isSaving: isSaving),
                  const SizedBox(height: 24),
                  _buildCurrencySummaryTile(isSaving: isSaving),
                  const SizedBox(height: 12),
                  _buildTaxIdLabelSummaryTile(isSaving: isSaving),
                  const SizedBox(height: 12),
                  _buildTaxSettingsSummaryTile(isSaving: isSaving),
                  const SizedBox(height: 12),
                  _buildFiscalSettingsSummaryTile(
                    isSaving: isSaving,
                    settings: currentSettings,
                    policy: policy,
                  ),
                  if (policy.fiscalPolicy.regime ==
                      FiscalRegime.hondurasSar) ...[
                    const SizedBox(height: 12),
                    _buildHondurasCaiAuthorizationsTile(isSaving: isSaving),
                  ],
                  const SizedBox(height: 12),
                  _buildInvoiceSecondaryTotalSwitch(isSaving: isSaving),
                  const SizedBox(height: 12),
                  _buildSecondaryPaymentSwitch(isSaving: isSaving),
                  const SizedBox(height: 24),
                  _buildInvoiceDisplaySection(isSaving: isSaving),
                  const SizedBox(height: 24),
                  _buildSectionHeader(
                    icon: Icons.trending_up_rounded,
                    title: "Margen de Ganancia Comercial",
                    subtitle: "Parámetros para cálculo sugerido de precios de venta",
                  ),
                  const SizedBox(height: 8),
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              "Usar porcentaje de margen por defecto",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: const Text(
                              "Calcula automáticamente el precio de venta a partir del costo promedio al catalogar productos",
                              style: TextStyle(fontSize: 13, color: Colors.black54),
                            ),
                            value: _useDefaultProfitMargin,
                            onChanged: isSaving
                                ? null
                                : (val) {
                                    setState(() {
                                      _useDefaultProfitMargin = val;
                                    });
                                  },
                          ),
                          if (_useDefaultProfitMargin) ...[
                            const Divider(height: 24),
                            TextFormField(
                              controller: _profitMarginController,
                              enabled: !isSaving,
                              onChanged: (_) => _onFieldChanged(),
                              keyboardType: const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: [const DecimalTextInputFormatter()],
                              decoration: InputDecoration(
                                labelText: "Porcentaje de margen por defecto (%)",
                                hintText: "Ej. 20.0",
                                prefixIcon: const Icon(Icons.percent_rounded),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                helperText: "Margen aplicado para calcular el precio de venta sugerido",
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildSectionHeader(
                    icon: Icons.dashboard_customize_rounded,
                    title: "Módulos y Operaciones",
                    subtitle: "Habilita o deshabilita funciones en el sistema",
                  ),
                  const SizedBox(height: 8),
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: [
                        SwitchListTile(
                          title: const Text(
                            "Control de fechas de vencimiento",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Habilita el seguimiento de lotes y alertas de caducidad en inventario",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _useExpirationDates,
                          onChanged: isSaving ? null : (val) => setState(() => _useExpirationDates = val),
                        ),
                        const Divider(height: 1),
                        _buildProductFeatureScopeTile(
                          title: "Fecha de Vencimiento y Lote en facturas",
                          subtitle:
                              "Muestra campos opcionales de vencimiento (MM/yy) y lote debajo de la cantidad al facturar. Son informativos.",
                          value: _invoiceExpirationAndBatchMode,
                          enabled: !isSaving,
                          onChanged: (val) => setState(() => _invoiceExpirationAndBatchMode = val),
                        ),
                        const Divider(height: 1),
                        _buildProductFeatureScopeTile(
                          title: "Identificador único en ventas",
                          subtitle:
                              "Habilita un campo de texto libre (ej. UID, IMEI, Serie) por producto en ventas. En 'Todos' solo aplica a productos inventariables.",
                          value: _saleUniqueIdMode,
                          enabled: !isSaving,
                          onChanged: (val) => setState(() => _saleUniqueIdMode = val),
                        ),
                        if (_saleUniqueIdMode != ProductFeatureScope.none)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            child: TextField(
                              controller: _saleUniqueIdLabelController,
                              enabled: !isSaving,
                              maxLength: 32,
                              onChanged: (_) => _onFieldChanged(),
                              decoration: const InputDecoration(
                                labelText: "Nombre del identificador único",
                                hintText: "Ej. UID, IMEI, Serie",
                                helperText: "Etiqueta visible en captura, visor e impresión (por defecto: UID)",
                                border: OutlineInputBorder(),
                                isDense: true,
                                counterText: "",
                              ),
                            ),
                          ),
                        const Divider(height: 1),
                        SwitchListTile(
                          secondary: const Icon(
                            Icons.shopping_cart_outlined,
                            color: Colors.indigo,
                          ),
                          title: const Text(
                            "Entradas por Compra a Proveedor",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Habilita el registro de compras con revisión previa, bonificación, descuentos y actualización opcional de precios de venta",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _purchaseEntries.enabled,
                          onChanged: isSaving
                              ? null
                              : (val) => setState(() {
                                    _purchaseEntries =
                                        _purchaseEntrySettingsFor(enabled: val);
                                  }),
                        ),
                        if (_purchaseEntries.enabled) ...[
                          const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(48, 8, 16, 4),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: isSaving
                                      ? null
                                      : () => _applyPurchaseEntryPreset(
                                            PurchaseEntrySettings.pharmacyPreset,
                                          ),
                                  icon: const Icon(
                                    Icons.local_pharmacy_outlined,
                                    size: 18,
                                  ),
                                  label: const Text("Preset Farmacia"),
                                ),
                                OutlinedButton.icon(
                                  onPressed: isSaving
                                      ? null
                                      : () => _applyPurchaseEntryPreset(
                                            PurchaseEntrySettings.standardPreset,
                                          ),
                                  icon: const Icon(
                                    Icons.storefront_outlined,
                                    size: 18,
                                  ),
                                  label: const Text("Preset Estándar"),
                                ),
                              ],
                            ),
                          ),
                          SwitchListTile(
                            contentPadding: const EdgeInsets.fromLTRB(48, 4, 16, 4),
                            title: const Text(
                              "Permitir bonificación",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: const Text(
                              "Captura cantidades bonificadas por el proveedor y las reparte en el costo unitario",
                              style: TextStyle(fontSize: 13, color: Colors.black54),
                            ),
                            value: _purchaseEntries.useBonus,
                            onChanged: isSaving
                                ? null
                                : (val) => setState(() {
                                      _purchaseEntries =
                                          _purchaseEntrySettingsFor(
                                        useBonus: val,
                                      );
                                    }),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            contentPadding: const EdgeInsets.fromLTRB(48, 4, 16, 4),
                            title: const Text(
                              "Permitir descuento en factura",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: const Text(
                              "Habilita un porcentaje de descuento global sobre el subtotal de la compra",
                              style: TextStyle(fontSize: 13, color: Colors.black54),
                            ),
                            value: _purchaseEntries.useInvoiceDiscount,
                            onChanged: isSaving
                                ? null
                                : (val) => setState(() {
                                      _purchaseEntries =
                                          _purchaseEntrySettingsFor(
                                        useInvoiceDiscount: val,
                                      );
                                    }),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            contentPadding: const EdgeInsets.fromLTRB(48, 4, 16, 4),
                            title: const Text(
                              "Permitir descuento adicional / pronto pago",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: const Text(
                              "Habilita un segundo porcentaje en cascada después del descuento de factura",
                              style: TextStyle(fontSize: 13, color: Colors.black54),
                            ),
                            value: _purchaseEntries.useAdditionalDiscount,
                            onChanged: isSaving
                                ? null
                                : (val) => setState(() {
                                      _purchaseEntries =
                                          _purchaseEntrySettingsFor(
                                        useAdditionalDiscount: val,
                                      );
                                    }),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            contentPadding: const EdgeInsets.fromLTRB(48, 4, 16, 4),
                            title: const Text(
                              "Aplicar descuentos globales al costo de inventario",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: const Text(
                              "Si está activo, los descuentos de factura y pronto pago reducen el costo unitario que entra al inventario. Si no, solo reducen el total financiero",
                              style: TextStyle(fontSize: 13, color: Colors.black54),
                            ),
                            value: _purchaseEntries.applyGlobalDiscountsToCost,
                            onChanged: isSaving ||
                                    (!_purchaseEntries.useInvoiceDiscount &&
                                        !_purchaseEntries.useAdditionalDiscount)
                                ? null
                                : (val) => setState(() {
                                      _purchaseEntries =
                                          _purchaseEntrySettingsFor(
                                        applyGlobalDiscountsToCost: val,
                                      );
                                    }),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            contentPadding: const EdgeInsets.fromLTRB(48, 4, 16, 4),
                            title: const Text(
                              "Permitir actualizar precio de venta",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: const Text(
                              "Muestra el precio de venta por nivel en la compra y lo aplica al aprobarla",
                              style: TextStyle(fontSize: 13, color: Colors.black54),
                            ),
                            value: _purchaseEntries.useSalePriceUpdate,
                            onChanged: isSaving
                                ? null
                                : (val) => setState(() {
                                      _purchaseEntries =
                                          _purchaseEntrySettingsFor(
                                        useSalePriceUpdate: val,
                                      );
                                    }),
                          ),
                        ],
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text(
                            "Módulo de órdenes / pedidos",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Permite crear, autorizar y facturar órdenes en el área comercial",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _useOrders,
                          onChanged: isSaving ? null : (val) => setState(() => _useOrders = val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text(
                            "Módulo de cotizaciones y proformas",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Permite generar presupuestos y proformas sin afectar inventario ni generar cuentas por cobrar",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _useQuotations,
                          onChanged: isSaving ? null : (val) => setState(() => _useQuotations = val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          secondary: const Icon(Icons.flash_on_rounded, color: Colors.amber),
                          title: const Text(
                            "Búsqueda rápida de productos",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Abre el buscador con botones de agregar y quitar cantidad al agregar productos en móvil (facturas, órdenes y cotizaciones)",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _useQuickProductSearch,
                          onChanged: isSaving ? null : (val) => setState(() => _useQuickProductSearch = val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          secondary: const Icon(Icons.qr_code_scanner_rounded, color: Colors.teal),
                          title: const Text(
                            "Auto Agregar con Código en Terminal de Venta",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Agrega el producto al carrito cuando lo escrito o escaneado coincide exactamente con su código. Si se desactiva, el producto debe seleccionarse de la lista de resultados (Enter con un único resultado sigue agregando).",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _autoAddProductByCodeInTerminal,
                          onChanged: isSaving ? null : (val) => setState(() => _autoAddProductByCodeInTerminal = val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          secondary: const Icon(Icons.point_of_sale_outlined, color: Colors.teal),
                          title: const Text(
                            "Botón Abrir Caja en Terminal de Venta",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Muestra un botón para abrir el cajón de dinero enviando un trabajo de impresión mínimo al driver (útil en PWA con modo kiosko).",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _useCashDrawerButton,
                          onChanged: isSaving ? null : (val) => setState(() => _useCashDrawerButton = val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text(
                            "Ventas en espera (Hold Sales)",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Permite pausar carritos en terminal de venta para atender a otros clientes",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _useHoldSales,
                          onChanged: isSaving ? null : (val) => setState(() => _useHoldSales = val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text(
                            "Activar Control de Caja y Turnos",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Al activarlo, facturar, cobrar y registrar movimientos exige un turno abierto. Apagado, los movimientos de caja operan sin turno, anclados a la sucursal y al usuario.",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _useShifts,
                          onChanged: isSaving ? null : (val) => setState(() => _useShifts = val),
                        ),
                        if (_useShifts) ...[
                          const Divider(height: 1),
                          SwitchListTile(
                            contentPadding: const EdgeInsets.fromLTRB(32, 4, 16, 4),
                            title: const Text(
                              "Cargar a caja órdenes y cotizaciones convertidas a facturas",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: const Text(
                              "Al facturar una orden o cotización, si el usuario tiene un turno abierto en la sucursal se carga a su caja; si no tiene turno activo, se factura sin asignar turno",
                              style: TextStyle(fontSize: 13, color: Colors.black54),
                            ),
                            value: _chargeConvertedOrdersToShift,
                            onChanged: isSaving ? null : (val) => setState(() => _chargeConvertedOrdersToShift = val),
                          ),
                          if (_chargeConvertedOrdersToShift) ...[
                            const Divider(height: 1),
                            SwitchListTile(
                              contentPadding: const EdgeInsets.fromLTRB(48, 4, 16, 4),
                              title: const Text(
                                "Exigir turno abierto para facturar órdenes y cotizaciones",
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: const Text(
                                "Obliga a tener un turno de caja abierto en la sucursal antes de convertir una orden o cotización a factura",
                                style: TextStyle(fontSize: 13, color: Colors.black54),
                              ),
                              value: _requireShiftForConvertedOrders,
                              onChanged: isSaving
                                  ? null
                                  : (val) => setState(() => _requireShiftForConvertedOrders = val),
                            ),
                          ],
                        ],
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text(
                            "Descuentos en Facturación",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Habilita descuentos por producto y por factura total (porcentaje o monto) en POS y facturación",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _useDiscounts,
                          onChanged: isSaving ? null : (val) => setState(() => _useDiscounts = val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text(
                            "Redondear a la Alta en Facturas",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            policy.useFiscal
                                ? "Desactivado automáticamente mientras haya un régimen fiscal activo."
                                : "Redondea el subtotal de cada línea hacia arriba y los descuentos hacia abajo para que subtotal y total queden en números enteros. Solo aplica a facturas nuevas; no modifica órdenes ni cotizaciones.",
                            style: const TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: policy.useFiscal ? false : _roundUpInvoiceTotals,
                          onChanged: (isSaving || policy.useFiscal)
                              ? null
                              : (val) => setState(() => _roundUpInvoiceTotals = val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text(
                            "Precios Preferenciales para Clientes",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Muestra el nivel de precio en el alta de clientes y aplica ese precio al seleccionar el cliente en terminal de venta, facturación, órdenes y cotizaciones. Con 'Sin Preferencia' el carrito conserva sus precios actuales.",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _useClientPreferredPrices,
                          onChanged: isSaving ? null : (val) => setState(() => _useClientPreferredPrices = val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text(
                            "Condiciones de Precios",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Permite definir reglas por cantidad mínima en cada producto para cambiar automáticamente el nivel de precio al vender (solo aplica si el cliente no tiene precio preferencial).",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _usePriceConditions,
                          onChanged: isSaving ? null : (val) => setState(() => _usePriceConditions = val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          secondary: const Icon(
                            Icons.sell_outlined,
                            color: Colors.teal,
                          ),
                          title: const Text(
                            "Habilitar Precios Extra (Precio 5 y 6)",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Activa dos niveles de precio adicionales por producto. Está pensada para mantenerse encendida; al desactivarla se advierte sobre las líneas existentes.",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _useExtraPrices,
                          onChanged: isSaving ? null : _onExtraPricesChanged,
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(
                            Icons.label_outline,
                            color: Colors.teal,
                          ),
                          title: const Text(
                            "Nombre de los Precios",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            _priceLabelsSummary,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black54,
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: isSaving ? null : _openPriceLabelsSettingsDialog,
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          secondary: const Icon(
                            Icons.abc_rounded,
                            color: Colors.teal,
                          ),
                          title: const Text(
                            "Mostrar campo de segundo nombre en productos",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Solo muestra un campo adicional (ej. Nombre Químico) en el alta y edición de productos. El nombre de la etiqueta es configurable.",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _useProductName2,
                          onChanged: isSaving
                              ? null
                              : (val) => setState(() => _useProductName2 = val),
                        ),
                        if (_useProductName2) ...[
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(
                              Icons.label_outline,
                              color: Colors.teal,
                            ),
                            title: const Text(
                              "Nombre del campo",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              "Se mostrará como: ${appSettingsCubit.policy.productName2Label}",
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.black54,
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: isSaving
                                ? null
                                : _openProductName2LabelSettingsDialog,
                          ),
                        ],
                        const Divider(height: 1),
                        SwitchListTile(
                          secondary: const Icon(
                            Icons.style_outlined,
                            color: Colors.teal,
                          ),
                          title: const Text(
                            "Variantes de producto",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Permite agrupar variantes (ej. Talla, Color) bajo un producto padre con sus propios precios, SKU y existencias.",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _useProductVariants,
                          onChanged: isSaving
                              ? null
                              : _onProductVariantsChanged,
                        ),
                        if (_useProductVariants) ...[
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(
                              Icons.tune_rounded,
                              color: Colors.teal,
                            ),
                            title: const Text(
                              "Configurar atributos sugeridos",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              _variantAttributesSummary(
                                appSettingsCubit.currentSettings?.variantAttributes ??
                                    const [],
                              ),
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.black54,
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: isSaving
                                ? null
                                : _openVariantAttributesEditorDialog,
                          ),
                        ],
                        const Divider(height: 1),
                        SwitchListTile(
                          secondary: const Icon(
                            Icons.payments_outlined,
                            color: Colors.teal,
                          ),
                          title: const Text(
                            "Capturar dinero recibido y cambio en abonos",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Muestra el campo 'Dinero Recibido' en el abono rápido y calcula el cambio contra el monto abonado. Si está desactivado, se mantiene el abono de un solo monto.",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _useAbonoReceivedAmount,
                          onChanged: isSaving ? null : (val) => setState(() => _useAbonoReceivedAmount = val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          secondary: const Icon(
                            Icons.call_split_rounded,
                            color: Colors.teal,
                          ),
                          title: const Text(
                            "Pagos combinados en Terminal de Ventas",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            policy.useFiscal
                                ? "No disponible mientras el régimen fiscal esté activo."
                                : "Permite cobrar una venta combinando Efectivo, Tarjeta y Transferencia desde el Terminal POS.",
                            style: const TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: policy.useFiscal ? false : _useMixedPayments,
                          onChanged: (isSaving || policy.useFiscal)
                              ? null
                              : (val) => setState(() => _useMixedPayments = val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          secondary: const Icon(
                            Icons.account_balance_outlined,
                            color: Colors.teal,
                          ),
                          title: const Text(
                            "Usar cuentas bancarias",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Permite asociar pagos con tarjeta y transferencia a una cuenta bancaria específica del negocio.",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _useBankAccounts,
                          onChanged: isSaving
                              ? null
                              : (val) => setState(() => _useBankAccounts = val),
                        ),
                        if (_useBankAccounts || appSettingsCubit.policy.useBankAccounts) ...[
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(
                              Icons.account_balance_wallet_outlined,
                              color: Colors.teal,
                            ),
                            title: const Text(
                              "Gestionar Cuentas Bancarias",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: const Text(
                              "Crea, edita o desactiva las cuentas bancarias disponibles en caja",
                              style: TextStyle(fontSize: 13, color: Colors.black54),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: isSaving
                                ? null
                                : () => context.pushNamed(RouteNames.bankAccounts),
                          ),
                        ],
                        const Divider(height: 1),
                        SwitchListTile(
                          secondary: const Icon(
                            Icons.receipt_long_outlined,
                            color: Colors.teal,
                          ),
                          title: const Text(
                            "Confirmar pago y cambio al facturar cotizaciones/órdenes",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Si está activo, solicita método de pago, monto recibido y cambio al convertir cotizaciones u órdenes de contado. Si se desactiva, solo pide deslizar para confirmar.",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _confirmPaymentOnOrderConversion,
                          onChanged: isSaving
                              ? null
                              : (val) => setState(() => _confirmPaymentOnOrderConversion = val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text(
                            "Solicitudes de Anulación de Facturas",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Muestra el módulo de solicitudes de anulación de facturas y permite solicitarlas desde el visor",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _useInvoiceCancellations,
                          onChanged: isSaving ? null : (val) => setState(() => _useInvoiceCancellations = val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text(
                            "Solicitudes de Anulación de Recibos",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Muestra el módulo de solicitudes de anulación de recibos y permite solicitarlas desde el visor",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _useReceiptCancellations,
                          onChanged: isSaving ? null : (val) => setState(() => _useReceiptCancellations = val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text(
                            "Permitir Anular Facturas y Recibos Fuera de Turno",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            "Permite solicitar y aprobar la anulación de facturas y recibos de turnos ya cerrados. Los arqueos cerrados conservan sus totales, pero los reportes vivos de la fecha cambian y el reembolso de efectivo no se registra automáticamente.",
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          value: _allowCancellationsOutsideShift,
                          onChanged: isSaving ? null : (val) => setState(() => _allowCancellationsOutsideShift = val),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildSectionHeader(
                    icon: Icons.shield_outlined,
                    title: "Reglas de Inventario y Crédito",
                    subtitle: "Restricciones de stock y plazos para clientes",
                  ),
                  const SizedBox(height: 8),
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              "Permitir facturación con stock negativo",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: const Text(
                              "Permite generar facturas de venta aun si no hay existencias registradas en la sucursal",
                              style: TextStyle(fontSize: 13, color: Colors.black54),
                            ),
                            value: _allowNegativeStock,
                            onChanged: isSaving ? null : (val) => setState(() => _allowNegativeStock = val),
                          ),
                          const Divider(height: 16),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              "Alertas de stock mínimo",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: const Text(
                              "Resalta en amarillo o rojo los productos que alcancen el límite mínimo",
                              style: TextStyle(fontSize: 13, color: Colors.black54),
                            ),
                            value: _alertMinStock,
                            onChanged: isSaving ? null : (val) => setState(() => _alertMinStock = val),
                          ),
                          const Divider(height: 24),
                          TextFormField(
                            controller: _paymentTermController,
                            enabled: !isSaving,
                            onChanged: (_) => _onFieldChanged(),
                            keyboardType: TextInputType.number,
                            inputFormatters: [IntegerTextInputFormatter()],
                            decoration: InputDecoration(
                              labelText: "Plazo de crédito predeterminado (días)",
                              hintText: "Ej. 30",
                              prefixIcon: const Icon(Icons.calendar_month_rounded),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              helperText: "Días de gracia asignados automáticamente a facturas de crédito",
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Builder(
                    builder: (context) {
                      final authUser = getIt<AuthCubit>().user;
                      final bool isRootOrAdmin =
                          authUser != null &&
                          (authUser.id == 'root' ||
                              authUser.username.toLowerCase() == 'root' ||
                              authUser.role == 'Admin');

                      if (!isRootOrAdmin) {
                        return const SizedBox.shrink();
                      }
                      if (!context.isDesktop()) {
                        return const SizedBox.shrink();
                      }

                      final currentBranch = getIt<AuthCubit>().currentBranch;
                      final branchName = currentBranch?.name ?? "Sin sucursal seleccionada";

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 16),
                          const Divider(),
                          const SizedBox(height: 16),
                          _buildSectionHeader(
                            icon: Icons.shield_outlined,
                            title: "Zona de Peligro (Solo Desktop / Root)",
                            subtitle: "Acciones irreversibles que impactan el inventario y auditoría",
                          ),
                          const SizedBox(height: 12),
                          Material(
                            color: const Color(0xFFFEF2F2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(
                                color: Color(0xFFFCA5A5),
                                width: 1.2,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              leading: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade100,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.restart_alt_rounded,
                                  color: Colors.red.shade800,
                                  size: 26,
                                ),
                              ),
                              title: const Text(
                                "Reiniciar Inventario a 0",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: Color(0xFF991B1B),
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Text(
                                  "Genera un ajuste de salida automático que vacía las existencias físicas de la sucursal ($branchName). Irreversible.",
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Colors.red.shade900.withValues(alpha: 0.85),
                                  ),
                                ),
                              ),
                              trailing: FilledButton.tonal(
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.red.shade700,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                ),
                                onPressed: () async {
                                  BranchInDb? target = currentBranch;
                                  if (target == null) {
                                    final allBranches = context.read<BranchesRepository>().branches;
                                    if (allBranches.isNotEmpty) {
                                      final selected = await showBranchSelectionDialog(
                                        context,
                                        allBranches,
                                        currentBranchId: getIt<AuthCubit>().currentBranchId,
                                      );
                                      if (selected == null) return;
                                      target = selected;
                                    }
                                  }

                                  if (target == null) {
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text("No hay sucursales disponibles."),
                                        backgroundColor: Colors.redAccent,
                                      ),
                                    );
                                    return;
                                  }

                                  if (!context.mounted) return;
                                  final result = await showResetInventoryDangerDialog(
                                    context,
                                    branch: target,
                                  );
                                  if (result != null && context.mounted) {
                                    showDialog<void>(
                                      context: context,
                                      builder: (dCtx) => AlertDialog(
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        icon: const Icon(
                                          Icons.check_circle_rounded,
                                          color: Colors.teal,
                                          size: 44,
                                        ),
                                        title: const Text(
                                          "Inventario Reiniciado",
                                          style: TextStyle(fontWeight: FontWeight.bold),
                                        ),
                                        content: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              result.message,
                                              style: const TextStyle(fontSize: 14),
                                            ),
                                            const SizedBox(height: 12),
                                            if (result.docNumber.isNotEmpty)
                                              Text(
                                                "• Comprobante: ${result.docNumber}",
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                              ),
                                            Text(
                                              "• Productos ajustados: ${result.adjustedProductsCount}",
                                              style: const TextStyle(fontSize: 13),
                                            ),
                                            Text(
                                              "• Unidades descargadas: ${result.totalQuantityRemoved}",
                                              style: const TextStyle(fontSize: 13),
                                            ),
                                          ],
                                        ),
                                        actions: [
                                          FilledButton(
                                            onPressed: () => Navigator.of(dCtx).pop(),
                                            child: const Text("Entendido"),
                                          ),
                                        ],
                                      ),
                                    );
                                  }
                                },
                                child: const Text(
                                  "Reiniciar a 0",
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: Theme.of(context).colorScheme.primary,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CurrencyBadge extends StatelessWidget {
  const _CurrencyBadge({required this.currency});

  final AppCurrency currency;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Text(
        "${currency.symbol}  ${currency.displayName}",
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
