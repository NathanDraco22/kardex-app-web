/// Atributo sugerido para construir variantes de producto en la UI.
///
/// Los valores son solo sugerencias: cada variante guarda su propio texto en
/// `Product.variantAttributes`, por lo que editar o eliminar estos presets
/// nunca altera productos ya creados.
class VariantAttributeDefinition {
  final String name;
  final List<String> values;

  const VariantAttributeDefinition({
    required this.name,
    this.values = const [],
  });

  factory VariantAttributeDefinition.fromJson(Map<String, dynamic> json) {
    final rawValues = json['values'];
    final parsedValues = rawValues is List
        ? rawValues
              .whereType<String>()
              .map((v) => v.trim())
              .where((v) => v.isNotEmpty)
              .toList(growable: false)
        : const <String>[];
    return VariantAttributeDefinition(
      name: (json['name'] as String? ?? '').trim(),
      values: parsedValues,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name.trim(),
      'values': values.map((v) => v.trim()).where((v) => v.isNotEmpty).toList(),
    };
  }

  VariantAttributeDefinition copyWith({
    String? name,
    List<String>? values,
  }) {
    return VariantAttributeDefinition(
      name: name ?? this.name,
      values: values ?? this.values,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! VariantAttributeDefinition) return false;
    if (other.name != name || other.values.length != values.length) {
      return false;
    }
    for (var i = 0; i < values.length; i++) {
      if (other.values[i] != values[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(name, Object.hashAll(values));
}
