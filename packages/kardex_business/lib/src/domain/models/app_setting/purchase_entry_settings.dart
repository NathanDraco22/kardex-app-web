/// Configuración del módulo "Entrada por Compra a Proveedor".
///
/// Espeja `PurchaseEntrySettings` del backend. Los defaults son conservadores:
/// el módulo nace apagado y las funciones opcionales (bonificación, descuentos
/// globales) también. La actualización de precio de venta y la aplicación de
/// descuentos globales al costo quedan activas por defecto.
class PurchaseEntrySettings {
  final bool enabled;
  final bool useBonus;
  final bool useInvoiceDiscount;
  final bool useAdditionalDiscount;
  final bool useSalePriceUpdate;
  final bool applyGlobalDiscountsToCost;

  const PurchaseEntrySettings({
    this.enabled = false,
    this.useBonus = false,
    this.useInvoiceDiscount = false,
    this.useAdditionalDiscount = false,
    this.useSalePriceUpdate = true,
    this.applyGlobalDiscountsToCost = true,
  });

  static const PurchaseEntrySettings defaults = PurchaseEntrySettings();

  factory PurchaseEntrySettings.fromJson(Map<String, dynamic> json) {
    return PurchaseEntrySettings(
      enabled: json['enabled'] as bool? ?? false,
      useBonus: json['useBonus'] as bool? ?? false,
      useInvoiceDiscount: json['useInvoiceDiscount'] as bool? ?? false,
      useAdditionalDiscount: json['useAdditionalDiscount'] as bool? ?? false,
      useSalePriceUpdate: json['useSalePriceUpdate'] as bool? ?? true,
      applyGlobalDiscountsToCost:
          json['applyGlobalDiscountsToCost'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'useBonus': useBonus,
      'useInvoiceDiscount': useInvoiceDiscount,
      'useAdditionalDiscount': useAdditionalDiscount,
      'useSalePriceUpdate': useSalePriceUpdate,
      'applyGlobalDiscountsToCost': applyGlobalDiscountsToCost,
    };
  }

  PurchaseEntrySettings copyWith({
    bool? enabled,
    bool? useBonus,
    bool? useInvoiceDiscount,
    bool? useAdditionalDiscount,
    bool? useSalePriceUpdate,
    bool? applyGlobalDiscountsToCost,
  }) {
    return PurchaseEntrySettings(
      enabled: enabled ?? this.enabled,
      useBonus: useBonus ?? this.useBonus,
      useInvoiceDiscount: useInvoiceDiscount ?? this.useInvoiceDiscount,
      useAdditionalDiscount: useAdditionalDiscount ?? this.useAdditionalDiscount,
      useSalePriceUpdate: useSalePriceUpdate ?? this.useSalePriceUpdate,
      applyGlobalDiscountsToCost:
          applyGlobalDiscountsToCost ?? this.applyGlobalDiscountsToCost,
    );
  }

  /// Preset de farmacia: activa todas las funciones de captura y aplica los
  /// descuentos globales al costo de inventario.
  static const PurchaseEntrySettings pharmacyPreset = PurchaseEntrySettings(
    enabled: true,
    useBonus: true,
    useInvoiceDiscount: true,
    useAdditionalDiscount: true,
    useSalePriceUpdate: true,
    applyGlobalDiscountsToCost: true,
  );

  /// Preset estándar: compra básica sin bonificación ni descuentos globales.
  static const PurchaseEntrySettings standardPreset = PurchaseEntrySettings(
    enabled: true,
    useBonus: false,
    useInvoiceDiscount: false,
    useAdditionalDiscount: false,
    useSalePriceUpdate: true,
    applyGlobalDiscountsToCost: false,
  );

  @override
  bool operator ==(Object other) {
    return other is PurchaseEntrySettings &&
        other.enabled == enabled &&
        other.useBonus == useBonus &&
        other.useInvoiceDiscount == useInvoiceDiscount &&
        other.useAdditionalDiscount == useAdditionalDiscount &&
        other.useSalePriceUpdate == useSalePriceUpdate &&
        other.applyGlobalDiscountsToCost == applyGlobalDiscountsToCost;
  }

  @override
  int get hashCode => Object.hash(
    enabled,
    useBonus,
    useInvoiceDiscount,
    useAdditionalDiscount,
    useSalePriceUpdate,
    applyGlobalDiscountsToCost,
  );

  @override
  String toString() {
    return 'PurchaseEntrySettings(enabled: $enabled, useBonus: $useBonus, '
        'useInvoiceDiscount: $useInvoiceDiscount, '
        'useAdditionalDiscount: $useAdditionalDiscount, '
        'useSalePriceUpdate: $useSalePriceUpdate, '
        'applyGlobalDiscountsToCost: $applyGlobalDiscountsToCost)';
  }
}

/// PATCH parcial de `purchaseEntries`. Solo serializa los campos enviados.
class UpdatePurchaseEntrySettings {
  final bool? enabled;
  final bool? useBonus;
  final bool? useInvoiceDiscount;
  final bool? useAdditionalDiscount;
  final bool? useSalePriceUpdate;
  final bool? applyGlobalDiscountsToCost;

  const UpdatePurchaseEntrySettings({
    this.enabled,
    this.useBonus,
    this.useInvoiceDiscount,
    this.useAdditionalDiscount,
    this.useSalePriceUpdate,
    this.applyGlobalDiscountsToCost,
  });

  factory UpdatePurchaseEntrySettings.fromJson(Map<String, dynamic> json) {
    return UpdatePurchaseEntrySettings(
      enabled: json['enabled'] as bool?,
      useBonus: json['useBonus'] as bool?,
      useInvoiceDiscount: json['useInvoiceDiscount'] as bool?,
      useAdditionalDiscount: json['useAdditionalDiscount'] as bool?,
      useSalePriceUpdate: json['useSalePriceUpdate'] as bool?,
      applyGlobalDiscountsToCost:
          json['applyGlobalDiscountsToCost'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    if (enabled != null) data['enabled'] = enabled;
    if (useBonus != null) data['useBonus'] = useBonus;
    if (useInvoiceDiscount != null) {
      data['useInvoiceDiscount'] = useInvoiceDiscount;
    }
    if (useAdditionalDiscount != null) {
      data['useAdditionalDiscount'] = useAdditionalDiscount;
    }
    if (useSalePriceUpdate != null) {
      data['useSalePriceUpdate'] = useSalePriceUpdate;
    }
    if (applyGlobalDiscountsToCost != null) {
      data['applyGlobalDiscountsToCost'] = applyGlobalDiscountsToCost;
    }
    return data;
  }

  bool get isEmpty => toJson().isEmpty;
}
