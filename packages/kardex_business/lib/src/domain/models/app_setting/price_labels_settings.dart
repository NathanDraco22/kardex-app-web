/// Nombres visuales de los niveles de precio (`Precio 1..6`).
///
/// Son solo etiquetas de interfaz: no modifican cálculos ni nombres de campos
/// en la base de datos. El límite de [maxLength] caracteres se valida en el
/// diálogo de configuración y se aplica de forma defensiva al leer JSON.
class PriceLabelsSettings {
  const PriceLabelsSettings({
    this.price1 = 'Precio 1',
    this.price2 = 'Precio 2',
    this.price3 = 'Precio 3',
    this.price4 = 'Precio 4',
    this.price5 = 'Precio 5',
    this.price6 = 'Precio 6',
  });

  static const int maxLength = 8;

  static const PriceLabelsSettings defaults = PriceLabelsSettings();

  final String price1;
  final String price2;
  final String price3;
  final String price4;
  final String price5;
  final String price6;

  List<String> get asList => [
    price1,
    price2,
    price3,
    price4,
    price5,
    price6,
  ];

  /// Devuelve la etiqueta del nivel `1..6`.
  ///
  /// Si el nivel está fuera de rango o el valor está vacío, usa el default
  /// `Precio N`. También trunca valores corruptos que excedan [maxLength].
  String labelFor(int level) {
    if (level < 1 || level > 6) return 'Precio $level';
    return normalizeValue(asList[level - 1], level);
  }

  /// Normaliza una etiqueta para un nivel concreto.
  ///
  /// Recorta espacios, restaura el default si queda vacía y trunca a
  /// [maxLength] caracteres.
  static String normalizeValue(String? raw, int level) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return 'Precio $level';
    if (value.length <= maxLength) return value;
    return value.substring(0, maxLength);
  }

  factory PriceLabelsSettings.fromJson(Map<String, dynamic> json) {
    return PriceLabelsSettings(
      price1: normalizeValue(json['price1'] as String?, 1),
      price2: normalizeValue(json['price2'] as String?, 2),
      price3: normalizeValue(json['price3'] as String?, 3),
      price4: normalizeValue(json['price4'] as String?, 4),
      price5: normalizeValue(json['price5'] as String?, 5),
      price6: normalizeValue(json['price6'] as String?, 6),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'price1': price1,
      'price2': price2,
      'price3': price3,
      'price4': price4,
      'price5': price5,
      'price6': price6,
    };
  }

  PriceLabelsSettings copyWith({
    String? price1,
    String? price2,
    String? price3,
    String? price4,
    String? price5,
    String? price6,
  }) {
    return PriceLabelsSettings(
      price1: price1 ?? this.price1,
      price2: price2 ?? this.price2,
      price3: price3 ?? this.price3,
      price4: price4 ?? this.price4,
      price5: price5 ?? this.price5,
      price6: price6 ?? this.price6,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is PriceLabelsSettings &&
        other.price1 == price1 &&
        other.price2 == price2 &&
        other.price3 == price3 &&
        other.price4 == price4 &&
        other.price5 == price5 &&
        other.price6 == price6;
  }

  @override
  int get hashCode =>
      Object.hash(price1, price2, price3, price4, price5, price6);

  @override
  String toString() {
    return 'PriceLabelsSettings(price1: $price1, price2: $price2, '
        'price3: $price3, price4: $price4, price5: $price5, '
        'price6: $price6)';
  }
}
