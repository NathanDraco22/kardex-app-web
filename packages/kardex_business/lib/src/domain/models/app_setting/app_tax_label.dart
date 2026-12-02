/// Presets de nombres de impuesto al consumo/valor agregado enfocados en
/// México, Centroamérica y Colombia.
enum AppTaxLabel {
  iva(
    label: 'IVA',
    countries: 'México, Nicaragua, Guatemala, El Salvador, Costa Rica, Colombia',
    defaultRate: 15.0,
  ),
  isv(
    label: 'ISV',
    countries: 'Honduras',
    defaultRate: 15.0,
  ),
  itbms(
    label: 'ITBMS',
    countries: 'Panamá',
    defaultRate: 7.0,
  );

  const AppTaxLabel({
    required this.label,
    required this.countries,
    required this.defaultRate,
  });

  final String label;
  final String countries;
  final double defaultRate;

  /// Busca un preset que coincida (insensible a mayúsculas) o retorna `null` si
  /// es un nombre personalizado.
  static AppTaxLabel? tryFromLabel(String? value) {
    final normalized = value?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) return null;
    for (final preset in AppTaxLabel.values) {
      if (preset.label.toLowerCase() == normalized) {
        return preset;
      }
    }
    return null;
  }

  /// Normaliza el nombre del impuesto aplicando `'IVA'` como fallback si viene
  /// vacío.
  static String normalizeName(String? value, {String fallback = 'IVA'}) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return fallback;
    return trimmed;
  }

  /// Normaliza el porcentaje de impuesto dentro de `0..100` (`15.0` por
  /// defecto).
  static double normalizeRate(num? value, {double fallback = 15.0}) {
    if (value == null || value.isNaN || value.isInfinite) return fallback;
    return value.toDouble().clamp(0.0, 100.0);
  }

  /// Formatea el porcentaje sin ceros innecesarios (ej. `15`, `7`, `16.5`).
  static String formatRate(double rate) {
    final clamped = rate.clamp(0.0, 100.0);
    return clamped.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }
}
