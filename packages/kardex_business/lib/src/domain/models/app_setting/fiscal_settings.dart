import '../common/fiscal_models.dart';

/// Configuración fiscal global del sistema.
class FiscalSettings {
  static const FiscalSettings defaults = FiscalSettings();

  final bool enabled;
  final FiscalCountry country;
  final FiscalRegime regime;
  final bool pricesIncludeTax;
  final Map<String, dynamic> props;

  const FiscalSettings({
    this.enabled = false,
    this.country = FiscalCountry.none,
    this.regime = FiscalRegime.none,
    this.pricesIncludeTax = true,
    this.props = const {},
  });

  factory FiscalSettings.fromJson(Map<String, dynamic> json) {
    return FiscalSettings(
      enabled: json['enabled'] as bool? ?? false,
      country:
          FiscalCountry.tryFromApi(json['country'] as String?) ??
          FiscalCountry.none,
      regime:
          FiscalRegime.tryFromApi(json['regime'] as String?) ??
          FiscalRegime.none,
      pricesIncludeTax: json['pricesIncludeTax'] as bool? ?? true,
      props: json['props'] is Map
          ? Map<String, dynamic>.from(json['props'] as Map)
          : const {},
    );
  }

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'country': country.apiValue,
    'regime': regime.apiValue,
    'pricesIncludeTax': pricesIncludeTax,
    'props': props,
  };

  FiscalSettings copyWith({
    bool? enabled,
    FiscalCountry? country,
    FiscalRegime? regime,
    bool? pricesIncludeTax,
    Map<String, dynamic>? props,
  }) {
    return FiscalSettings(
      enabled: enabled ?? this.enabled,
      country: country ?? this.country,
      regime: regime ?? this.regime,
      pricesIncludeTax: pricesIncludeTax ?? this.pricesIncludeTax,
      props: props ?? this.props,
    );
  }
}

/// PATCH parcial de `fiscal` en `AppSettings`. Solo serializa campos no nulos.
class UpdateFiscalSettings {
  final bool? enabled;
  final FiscalCountry? country;
  final FiscalRegime? regime;
  final bool? pricesIncludeTax;
  final Map<String, dynamic>? props;

  const UpdateFiscalSettings({
    this.enabled,
    this.country,
    this.regime,
    this.pricesIncludeTax,
    this.props,
  });

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    if (enabled != null) data['enabled'] = enabled;
    if (country != null) data['country'] = country!.apiValue;
    if (regime != null) data['regime'] = regime!.apiValue;
    if (pricesIncludeTax != null) {
      data['pricesIncludeTax'] = pricesIncludeTax;
    }
    if (props != null) data['props'] = props;
    return data;
  }

  bool get isEmpty => toJson().isEmpty;
}
