import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/cubits/shift/shift_cubit.dart';
import 'package:kardex_app_front/src/core/access_manager.dart';
import 'package:kardex_app_front/src/core/terminal_draft_manager.dart';
import 'package:kardex_app_front/widgets/dialogs/dialog_manager.dart';
import 'package:kardex_app_front/src/modules/commercial/shared/invoice_totals_recalculator.dart';
import 'package:kardex_app_front/widgets/dialogs/models/commercial_product_result.dart';
import 'package:kardex_app_front/widgets/variants/variant_quantity_selection.dart';
import 'package:kardex_business/kardex_business.dart';

class SaleTerminalViewController extends ChangeNotifier with InvoiceTotalsRecalculator {
  final FocusNode searchFocusNode = FocusNode();

  /// Controla si las acciones automáticas (agregar producto, limpiar carrito, etc.)
  /// deben reenfocar el buscador. Se activa únicamente en Web / Desktop para evitar
  /// desplegar el teclado en pantalla en dispositivos móviles y tablets.
  bool autoFocusSearch = false;

  String description = '';

  String? currentDraftId;

  List<CommercialProductResult> items = [];

  @override
  List<CommercialProductResult> get invoiceItems => items;

  @override
  bool get invoiceRoundingEnabled => InvoiceRounding.isEnabled;

  ClientInDb? _selectedClient;

  ClientInDb? get selectedClient => _selectedClient;

  int _selectedPriceLevel = 1;
  bool _priceLevelFromClientPreference = false;

  int get selectedPriceLevel => _selectedPriceLevel;

  PaymentType selectedPaymentType = PaymentType.cash;

  bool _isWholesale = false;

  bool get isWholesale => _isWholesale;

  set isWholesale(bool value) {
    _isWholesale = value;
    notifyListeners();
  }

  set selectedClient(ClientInDb? value) {
    final canCredit = AccessManager().hasCurrentCapability(
      RoleCapability.allowCreditInvoicing,
    );
    final hasCredit = (value?.isCreditActive ?? false) && canCredit;
    selectedPaymentType = hasCredit ? PaymentType.credit : PaymentType.cash;
    _selectedClient = value;
    final preferredPriceLevel = _preferredPriceLevelFor(value);
    if (preferredPriceLevel != null) {
      _priceLevelFromClientPreference = true;
      _selectedPriceLevel = preferredPriceLevel;
      final resolver = getIt<AppSettingsCubit>().policy.salePriceResolver;
      items = items.map((item) {
        if (item.selectedPriceLevel == 0) return item;
        final resolution = resolver.resolve(
          product: item.product,
          baseQuantity: item.baseQuantity,
          client: value,
          fallbackPriceLevel: preferredPriceLevel,
          currentPriceLevel: item.selectedPriceLevel,
          currentPriceInCents: item.newPrice,
        );
        return item.copyWith(
          newPrice: resolution.priceInCents,
          selectedPriceLevel: resolution.priceLevel,
          isManualPriceOverride: false,
        );
      }).toList();
    } else if (value == null && _priceLevelFromClientPreference) {
      _priceLevelFromClientPreference = false;
      _selectedPriceLevel = 1;
      for (final item in items) {
        if (item.selectedPriceLevel == 0 || item.isManualPriceOverride) continue;
        _resetItemToConditionOrBase(item, client: null, fallbackLevel: 1);
      }
    } else {
      for (final item in items) {
        _applyPriceConditionsToItem(item);
      }
    }
    recalculateInvoiceTotals();
    notifyListeners();
  }

  void _resetItemToConditionOrBase(
    CommercialProductResult item, {
    required ClientInDb? client,
    required int fallbackLevel,
  }) {
    if (getIt.isRegistered<AppSettingsCubit>()) {
      final appSettings = getIt<AppSettingsCubit>();
      if (appSettings.currentSettings != null) {
        final resolution = appSettings.policy.salePriceResolver.resolve(
          product: item.product,
          baseQuantity: item.baseQuantity,
          client: client,
          fallbackPriceLevel: fallbackLevel,
          currentPriceLevel: item.selectedPriceLevel,
          currentPriceInCents: item.newPrice,
        );
        if (resolution.shouldApply) {
          item.applySalePriceResolution(resolution);
          return;
        }
      }
    }
    final fallbackPrice = PriceConditionPolicy.priceForLevel(
      item.product.saleProfile,
      fallbackLevel,
    );
    item.applySalePriceResolution(
      SalePriceResolution(
        priceLevel: fallbackPrice > 0 ? fallbackLevel : 1,
        priceInCents: fallbackPrice > 0 ? fallbackPrice : item.product.saleProfile.salePrice,
        source: SalePriceSource.defaultLevel,
      ),
    );
  }

  bool get hasClientPricePreference => _preferredPriceLevelFor(_selectedClient) != null;

  void _applyPriceConditionsToItem(CommercialProductResult item) {
    if (!getIt.isRegistered<AppSettingsCubit>()) return;
    final appSettings = getIt<AppSettingsCubit>();
    if (appSettings.currentSettings == null) return;

    final resolution = appSettings.policy.salePriceResolver.resolve(
      product: item.product,
      baseQuantity: item.baseQuantity,
      client: _selectedClient,
      fallbackPriceLevel: selectedPriceLevel,
      isManualOverride: item.isManualPriceOverride || item.selectedPriceLevel == 0,
      currentPriceLevel: item.selectedPriceLevel,
      currentPriceInCents: item.newPrice,
    );
    if (resolution.shouldApply) {
      item.applySalePriceResolution(resolution);
    }
  }

  /// Resuelve la preferencia del cliente sin acoplar el controlador a la
  /// configuración global cuando aún no está registrada (tests unitarios) o
  /// todavía no se cargaron los ajustes.
  int? _preferredPriceLevelFor(ClientInDb? client) {
    if (!getIt.isRegistered<AppSettingsCubit>()) return null;

    final appSettings = getIt<AppSettingsCubit>();
    if (appSettings.currentSettings == null) return null;

    return appSettings.policy.clientPricePreferenceFor(client).preferredPriceLevel;
  }

  /// Nivel máximo de precio activo según la configuración global.
  int get _maxPriceLevel {
    if (!getIt.isRegistered<AppSettingsCubit>()) return 4;
    return getIt<AppSettingsCubit>().policy.maxPriceLevel;
  }

  set selectedPriceLevel(int value) {
    final maxLevel = _maxPriceLevel;
    final safeValue = value >= 1 && value <= maxLevel ? value : 1;
    _priceLevelFromClientPreference = false;
    _selectedPriceLevel = safeValue;
    items = items.map((item) {
      if (item.selectedPriceLevel == 0) return item;
      final candidatePrice = PriceConditionPolicy.priceForLevel(
        item.product.saleProfile,
        safeValue,
      );
      final resolvedLevel = candidatePrice > 0 ? safeValue : 1;
      final resolvedPrice = candidatePrice > 0 ? candidatePrice : item.product.saleProfile.salePrice;
      return item.copyWith(
        newPrice: resolvedPrice,
        selectedPriceLevel: resolvedLevel,
        isManualPriceOverride: false,
      );
    }).toList();
    recalculateInvoiceTotals();
    notifyListeners();
  }

  bool get hasZeroPriceItems => items.any((item) => item.newPrice <= 0);

  bool get hasItemsWithZeroBaseQuantity => items.any((item) => item.baseQuantity <= 0);

  int get totalItems => items.length;

  int get totalQuantity => items.fold(0, (previousValue, element) => previousValue + element.quantity.round());

  @override
  DiscountType? invoiceDiscountType;
  @override
  int invoiceDiscountValue = 0;

  void setInvoiceDiscount(DiscountType? type, int value) {
    if (type == null || value <= 0) {
      invoiceDiscountType = null;
      invoiceDiscountValue = 0;
    } else {
      invoiceDiscountType = type;
      invoiceDiscountValue = type == DiscountType.percentage ? value.clamp(0, 100) : value.clamp(0, itemsNetTotal);
    }
    recalculateInvoiceTotals();
    notifyListeners();
  }

  void clearInvoiceDiscount() {
    if (invoiceDiscountType == null && invoiceDiscountValue == 0) return;
    invoiceDiscountType = null;
    invoiceDiscountValue = 0;
    recalculateInvoiceTotals();
    notifyListeners();
  }

  void addItem(CommercialProductResult item) {
    item.roundUpLineTotals = true;
    final existingIndex = items.indexWhere((i) => i.product.id == item.product.id);
    if (existingIndex != -1) {
      items[existingIndex] = item;
    } else {
      items = [...items, item];
    }
    recalculateInvoiceTotals();
    notifyListeners();
  }

  void quickAddItem(CommercialProductResult item) {
    item.roundUpLineTotals = true;
    final existingIndex = items.indexWhere((i) => i.product.id == item.product.id);
    if (existingIndex != -1) {
      final existing = items[existingIndex];
      if (!existing.product.tracksInventory) {
        existing.roundUpLineTotals = true;
        existing.quantity += 1.0;
        _applyPriceConditionsToItem(existing);
        recalculateInvoiceTotals();
        notifyListeners();
        return;
      }
      final maxQuantity = existing.product.account.availableStock / existing.conversionFactor;
      if (existing.quantity + 1.0 <= maxQuantity) {
        existing.roundUpLineTotals = true;
        existing.quantity += 1.0;
        _applyPriceConditionsToItem(existing);
        recalculateInvoiceTotals();
        notifyListeners();
      }
      return;
    }
    _applyPriceConditionsToItem(item);
    items = [...items, item];
    recalculateInvoiceTotals();
    notifyListeners();
  }

  bool quickAddProduct(BuildContext context, ProductInDbInBranch product) {
    if (product.isVariantParent) {
      DialogManager.showInfoDialog(
        context,
        ProductVariantPolicy.parentVariantOperationMessage,
      );
      requestSearchFocus();
      return false;
    }

    final result = CommercialProductResult(
      product: product,
      defaultPriceLevel: selectedPriceLevel,
      preferredUnitType: isWholesale ? 'max' : 'min',
    );
    result.quantity = 1.0;

    if (product.tracksInventory) {
      final existingIndex = items.indexWhere((i) => i.product.id == product.id);
      if (existingIndex != -1) {
        final existing = items[existingIndex];
        final maxQuantity = existing.product.account.availableStock / existing.conversionFactor;
        if (existing.quantity + 1.0 > maxQuantity) {
          DialogManager.showInfoDialog(context, "No hay más stock disponible para este producto");
          requestSearchFocus();
          return false;
        }
      } else {
        if (product.account.availableStock < result.baseQuantity) {
          DialogManager.showInfoDialog(context, "No hay stock disponible para este producto");
          requestSearchFocus();
          return false;
        }
      }
    }

    quickAddItem(result);
    requestSearchFocus();
    return true;
  }

  void addVariantSelections(
    List<VariantQuantitySelection> selections, {
    bool allowNegativeStock = false,
  }) {
    if (selections.isEmpty) return;
    for (final selection in selections) {
      final variant = selection.product;
      final addedQty = selection.quantity.toDouble();
      if (addedQty <= 0) continue;

      final existingIndex = items.indexWhere((i) => i.product.id == variant.id);
      if (existingIndex != -1) {
        final existing = items[existingIndex];
        final deltaInExistingUnit = existing.conversionFactor > 1
            ? addedQty / existing.conversionFactor
            : addedQty;
        final targetQty = existing.quantity + deltaInExistingUnit;
        if (!allowNegativeStock && variant.tracksInventory) {
          final maxQty = variant.account.availableStock / existing.conversionFactor;
          existing.quantity = targetQty > maxQty ? maxQty : targetQty;
        } else {
          existing.quantity = targetQty;
        }
        existing.roundUpLineTotals = true;
        _applyPriceConditionsToItem(existing);
      } else {
        final result = CommercialProductResult(
          product: variant,
          defaultPriceLevel: selection.priceLevel,
          preferredUnitType: 'min',
        )
          ..selectedUnitIndex = 0
          ..selectedUnitName = variant.unitName
          ..conversionFactor = 1
          ..quantity = addedQty
          ..selectedPriceLevel = selection.priceLevel
          ..newPrice = selection.unitPrice
          ..roundUpLineTotals = true;
        _applyPriceConditionsToItem(result);
        items = [...items, result];
      }
    }
    recalculateInvoiceTotals();
    notifyListeners();
  }

  void updateItem(CommercialProductResult oldItem, CommercialProductResult newItem) {
    final index = items.indexOf(oldItem);
    if (index == -1) return;
    newItem.roundUpLineTotals = true;
    items[index] = newItem;
    recalculateInvoiceTotals();
    notifyListeners();
  }

  void removeItem(CommercialProductResult item) {
    items.remove(item);
    recalculateInvoiceTotals();
    notifyListeners();
  }

  void incrementItemQuantity(CommercialProductResult item) {
    if (item.product.tracksInventory) {
      final maxQuantity = item.product.account.availableStock / item.conversionFactor;
      if (item.quantity + 1.0 > maxQuantity) return;
    }
    item.quantity += 1.0;
    _applyPriceConditionsToItem(item);
    recalculateInvoiceTotals();
    notifyListeners();
  }

  /// Decrementa la cantidad de [item] en 1.0 hasta llegar a 0.0; si ya estaba
  /// en 0.0 (o menor), elimina el ítem del carrito.
  void decrementItemQuantity(CommercialProductResult item) {
    if (item.quantity > 1.0) {
      item.quantity -= 1.0;
      _applyPriceConditionsToItem(item);
      recalculateInvoiceTotals();
      notifyListeners();
      return;
    }
    if (item.quantity > 0.0) {
      item.quantity = 0.0;
      _applyPriceConditionsToItem(item);
      recalculateInvoiceTotals();
      notifyListeners();
      return;
    }
    removeItem(item);
  }

  void refresh() {
    recalculateInvoiceTotals();
    notifyListeners();
  }

  void requestSearchFocus({bool force = false}) {
    if (!force && !autoFocusSearch) return;
    if (searchFocusNode.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!searchFocusNode.hasFocus && searchFocusNode.canRequestFocus) {
        searchFocusNode.requestFocus();
      }
    });
  }

  void clear() {
    description = '';
    currentDraftId = null;
    items = [];
    invoiceDiscountType = null;
    invoiceDiscountValue = 0;
    _selectedClient = null;
    _priceLevelFromClientPreference = false;
    _selectedPriceLevel = 1;
    selectedPaymentType = PaymentType.cash;
    resetInvoiceTotals();
    notifyListeners();
    requestSearchFocus();
  }

  CreateHoldSale exportToDraft({
    required String branchId,
    UserInfo? createdBy,
  }) {
    recalculateInvoiceTotals();
    return CreateHoldSale(
      branchId: branchId,
      client: selectedClient,
      selectedPriceLevel: selectedPriceLevel,
      isWholesale: isWholesale,
      description: description,
      selectedPaymentType: selectedPaymentType,
      items: items.map((i) => i.toHoldSaleItem()).toList(),
      discountType: invoiceDiscountType,
      discountValue: invoiceDiscountValue,
      totalQuantity: totalQuantity,
      totalAmount: totalAmount,
      createdBy: createdBy,
    );
  }

  void loadFromDraft(HoldSaleInDb draft) {
    final maxLevel = _maxPriceLevel;
    currentDraftId = draft.id;
    _selectedClient = draft.client;
    _selectedPriceLevel = draft.selectedPriceLevel >= 1 && draft.selectedPriceLevel <= maxLevel
        ? draft.selectedPriceLevel
        : 1;
    _isWholesale = draft.isWholesale;
    description = draft.description;
    final canCredit = AccessManager().hasCurrentCapability(
      RoleCapability.allowCreditInvoicing,
    );
    selectedPaymentType = (!canCredit && draft.selectedPaymentType == PaymentType.credit)
        ? PaymentType.cash
        : draft.selectedPaymentType;
    items = draft.items.map((i) {
      final item = i.toCommercialProductResult();
      item.roundUpLineTotals = true;
      // Si el borrador usaba un nivel 5/6 que ya no está activo, se ignora y
      // el ítem vuelve al precio base para no seguir vendiendo con un nivel
      // oculto. El documento original del borrador no se modifica.
      if (item.selectedPriceLevel < 1 || item.selectedPriceLevel > maxLevel) {
        item.selectedPriceLevel = 1;
        item.newPrice = item.product.saleProfile.salePrice;
      }
      return item;
    }).toList();
    invoiceDiscountType = draft.discountType;
    invoiceDiscountValue = draft.discountValue;
    recalculateInvoiceTotals();
    notifyListeners();
    requestSearchFocus();
  }

  @override
  void dispose() {
    searchFocusNode.dispose();
    super.dispose();
  }

  List<SaleItem> createSaleItemFromCommercial() {
    recalculateInvoiceTotals();
    final saleItems = items.map((commercial) {
      final product = commercial.product;
      return SaleItem(
        product: ProductItem.fromJson({
          ...product.toJson(),
          'unitName': commercial.selectedUnitName.isNotEmpty ? commercial.selectedUnitName : product.unitName,
        }),
        selectedPrice: commercial.selectedPriceLevel,
        cost: product.account.averageCost,
        price: commercial.newPrice,
        quantity: commercial.baseQuantity,
        discountType: commercial.effectiveDiscountType,
        discountPercentage: commercial.discountPercent,
        totalDiscount: commercial.totalDiscount,
        subTotal: commercial.subTotal,
        total: commercial.total,
        conversionFactor: commercial.conversionFactor,
        priceUnitFactor: product.priceUnitFactor,
        selectedUnitName: commercial.selectedUnitName.isNotEmpty ? commercial.selectedUnitName : product.unitName,
        standardUnitName: product.defaultUnitName,
        standardUnitFactor: product.defaultUnitFactor,
        expirationDate: commercial.expirationDate,
        batchCode: commercial.batchCode,
        uniqueId: commercial.uniqueId,
        taxCategory: product.taxCategory.toSaleTaxCategory(),
        taxRate: product.customTaxRate ?? 0.0,
      );
    }).toList();

    return saleItems;
  }

  CreateInvoice? generateCreateInvoice() {
    final saleItems = createSaleItemFromCommercial();
    if (saleItems.isEmpty) return null;

    int totalCost = 0;
    for (final item in saleItems) {
      totalCost += item.lineCost;
    }

    final authState = getIt<AuthCubit>().state;
    if (authState is! Authenticated) throw Exception("User or branch not found");
    final currentUser = authState.session.user;
    final currentBranch = authState.branch;

    final currentClient = selectedClient;
    final String clientId;
    final ClientInfo clientInfo;
    if (currentClient == null) {
      clientId = kSaleClientId;
      clientInfo = ClientInfo(name: "Sin Cliente", group: "");
    } else {
      clientId = currentClient.id;
      clientInfo = ClientInfo(
        name: currentClient.name,
        group: currentClient.group,
        address: currentClient.address,
        cardId: currentClient.cardId,
        location: currentClient.location,
        phone: currentClient.phone,
        email: currentClient.email,
      );
    }

    return CreateInvoice(
      branchId: currentBranch.id,
      clientId: clientId,
      clientInfo: clientInfo,
      docNumber: "",
      description: description,
      saleItems: saleItems,
      status: InvoiceStatus.open,
      paymentType: selectedPaymentType,
      bankReference: "",
      amountPaid: 0,
      discountType: invoiceDiscountType,
      discountValue: invoiceDiscountValue,
      itemDiscounts: itemDiscounts,
      invoiceDiscount: invoiceDiscountAmount,
      totalCost: totalCost,
      total: totalAmount,
      createdBy: UserInfo(
        id: currentUser.id,
        name: currentUser.username,
      ),
      shiftId: getIt.isRegistered<ShiftCubit>() ? getIt<ShiftCubit>().activeShiftId : null,
    );
  }
}
