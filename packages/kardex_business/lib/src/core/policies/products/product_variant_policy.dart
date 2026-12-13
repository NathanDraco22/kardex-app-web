import 'package:kardex_business/src/domain/models/product/product_model.dart';
import 'package:kardex_business/src/domain/models/product/product_type.dart';

/// Rango `(min, max)` de precios (en centavos) de las variantes activas.
final class VariantPriceRange {
  final int minPrice;
  final int maxPrice;

  const VariantPriceRange({
    required this.minPrice,
    required this.maxPrice,
  });

  bool get isSinglePrice => minPrice == maxPrice;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VariantPriceRange &&
        other.minPrice == minPrice &&
        other.maxPrice == maxPrice;
  }

  @override
  int get hashCode => Object.hash(minPrice, maxPrice);
}

/// Reglas puras de producto padre/hijos para variantes.
///
/// No conoce Flutter ni realiza I/O: valida invariantes, genera nombres/códigos
/// deterministas y calcula agregados del padre a partir de sus variantes.
abstract final class ProductVariantPolicy {
  static const int maxVariantAxes = 2;
  static const int maxVariantsPerRequest = 100;
  static const int maxChildrenPerParent = 200;

  static const String parentVariantOperationMessage =
      'No se puede operar directamente sobre un producto padre; '
      'seleccione una variante.';

  /// Normaliza y valida entre 1 y 2 ejes sin duplicados (case-insensitive).
  static List<String> normalizeVariantAxes(Iterable<String> axes) {
    final normalized = <String>[];
    final seen = <String>{};

    for (final rawAxis in axes) {
      final axis = rawAxis.trim();
      if (axis.isEmpty) {
        throw ArgumentError('Los ejes de variante no pueden estar vacíos.');
      }
      if (axis.length > 32) {
        throw ArgumentError(
          'Cada eje de variante puede tener como máximo 32 caracteres.',
        );
      }
      final key = axis.toLowerCase();
      if (!seen.add(key)) {
        throw ArgumentError("El eje de variante '$axis' está duplicado.");
      }
      normalized.add(axis);
    }

    if (normalized.isEmpty) {
      throw ArgumentError(
        'El producto padre debe definir al menos un eje de variante.',
      );
    }
    if (normalized.length > maxVariantAxes) {
      throw ArgumentError(
        'Solo se permiten hasta $maxVariantAxes ejes de variante.',
      );
    }
    return List<String>.unmodifiable(normalized);
  }

  /// Valida las invariantes del padre y devuelve sus ejes normalizados.
  static List<String> validateVariantParent(BaseProduct product) {
    if (product.productType != ProductType.item) {
      throw ArgumentError(
        'Solo los productos inventariables (item) pueden tener variantes.',
      );
    }
    if (!product.isVariantParent) {
      throw ArgumentError(
        'El producto padre debe tener isVariantParent en true.',
      );
    }
    if (product.parentId != null) {
      throw ArgumentError(
        'Un producto padre no puede tener parentId: no se permiten nietos.',
      );
    }
    if (product.variantAttributes.isNotEmpty) {
      throw ArgumentError(
        'El producto padre no debe tener variantAttributes.',
      );
    }
    return normalizeVariantAxes(product.variantAxes);
  }

  /// Valida que los atributos del hijo cubran exactamente los ejes del padre.
  static Map<String, String> validateVariantChild(
    Iterable<String> parentAxes,
    Map<String, String> attributes,
  ) {
    final axes = normalizeVariantAxes(parentAxes);
    final axisByKey = {for (final axis in axes) axis.toLowerCase(): axis};
    final normalized = <String, String>{};
    final seenKeys = <String>{};
    final unknownKeys = <String>[];

    for (final entry in attributes.entries) {
      final key = entry.key.trim();
      final lowerKey = key.toLowerCase();
      if (!seenKeys.add(lowerKey)) {
        throw ArgumentError("El atributo '$key' está duplicado en la variante.");
      }
      final canonicalAxis = axisByKey[lowerKey];
      if (canonicalAxis == null) {
        unknownKeys.add(key);
        continue;
      }
      final value = entry.value.trim();
      if (value.isEmpty) {
        throw ArgumentError(
          "El atributo '$canonicalAxis' no puede estar vacío.",
        );
      }
      normalized[canonicalAxis] = value;
    }

    if (unknownKeys.isNotEmpty) {
      throw ArgumentError(
        'Los atributos de la variante no coinciden con los ejes del '
        'producto padre: ${unknownKeys.join(', ')}.',
      );
    }

    final missingAxes = [
      for (final axis in axes)
        if (!normalized.containsKey(axis)) axis,
    ];
    if (missingAxes.isNotEmpty) {
      throw ArgumentError(
        'Faltan atributos de la variante para los ejes: '
        '${missingAxes.join(', ')}.',
      );
    }

    return Map<String, String>.unmodifiable({
      for (final axis in axes) axis: normalized[axis]!,
    });
  }

  /// Clave canónica e insensible a mayúsculas para una combinación.
  static String combinationKey(Map<String, String> attributes) {
    final parts = attributes.entries
        .map(
          (e) =>
              '${e.key.trim().toLowerCase()}\x1f${e.value.trim().toLowerCase()}',
        )
        .toList()
      ..sort();
    return parts.join('\x1e');
  }

  /// Rechaza combinaciones repetidas dentro de un lote de entrada.
  static void validateNoDuplicateCombinations(
    Iterable<Map<String, String>> combinations,
  ) {
    final seen = <String>{};
    for (final attributes in combinations) {
      final key = combinationKey(attributes);
      if (!seen.add(key)) {
        final formatted = attributes.entries
            .map((e) => '${e.key.trim()}: ${e.value.trim()}')
            .join(' / ');
        throw ArgumentError(
          'La combinación de variantes está duplicada: $formatted.',
        );
      }
    }
  }

  /// Genera `Padre - Valor1 / Valor2` respetando el orden de los ejes.
  static String buildVariantName(
    String parentName,
    Iterable<String> axes,
    Map<String, String> attributes,
  ) {
    final normalizedParent = parentName.trim();
    final normalizedAxes = axes
        .map((a) => a.trim())
        .where((a) => a.isNotEmpty)
        .toList();
    if (normalizedAxes.isEmpty || attributes.isEmpty) {
      return normalizedParent;
    }

    final values = <String>[];
    for (final axis in normalizedAxes) {
      String? rawValue = attributes[axis];
      if (rawValue == null) {
        final lowerAxis = axis.toLowerCase();
        for (final entry in attributes.entries) {
          if (entry.key.trim().toLowerCase() == lowerAxis) {
            rawValue = entry.value;
            break;
          }
        }
      }
      final trimmed = rawValue?.trim() ?? '';
      if (trimmed.isNotEmpty) {
        values.add(trimmed);
      }
    }

    if (values.isEmpty) return normalizedParent;
    if (normalizedParent.isEmpty) return values.join(' / ');
    return '$normalizedParent - ${values.join(' / ')}';
  }

  /// Genera un código sugerido ASCII en mayúsculas y libre de colisiones.
  static String buildVariantCode({
    required String parentCode,
    required Iterable<String> axes,
    required Map<String, String> attributes,
    Iterable<String> existingCodes = const [],
    String parentName = '',
  }) {
    final baseSource = parentCode.trim().isNotEmpty
        ? parentCode.trim()
        : parentName.trim();
    final baseSlug = _slugAscii(baseSource);
    final base = baseSlug.isEmpty ? 'VAR' : baseSlug;

    final normalizedAxes = axes
        .map((a) => a.trim())
        .where((a) => a.isNotEmpty)
        .toList();
    final segments = <String>[];
    for (final axis in normalizedAxes) {
      String? rawValue = attributes[axis];
      if (rawValue == null) {
        final lowerAxis = axis.toLowerCase();
        for (final entry in attributes.entries) {
          if (entry.key.trim().toLowerCase() == lowerAxis) {
            rawValue = entry.value;
            break;
          }
        }
      }
      if (rawValue == null) continue;
      final segment = _shortAxisSegment(rawValue);
      if (segment.isNotEmpty) {
        segments.add(segment);
      }
    }

    final candidate = [base, ...segments].join('-');
    final usedCodes = existingCodes
        .map((c) => c.trim().toUpperCase())
        .where((c) => c.isNotEmpty)
        .toSet();
    if (!usedCodes.contains(candidate)) {
      return candidate;
    }

    var suffix = 2;
    while (usedCodes.contains('$candidate-$suffix')) {
      suffix++;
    }
    return '$candidate-$suffix';
  }

  /// Suma el stock disponible (`availableStock`) de hijos activos y no borrados.
  static int computeParentTotalStock(Iterable<ProductInDbInBranch> children) {
    var total = 0;
    for (final child in children) {
      if (!child.isActive || child.isDeleted) continue;
      total += child.account.availableStock;
    }
    return total;
  }

  /// Retorna el rango `(min, max)` de precios positivos del nivel `1..6`,
  /// o `null` si ninguna variante activa tiene precio positivo en ese nivel.
  static VariantPriceRange? computeParentPriceRange(
    Iterable<ProductInDbInBranch> children, {
    int priceLevel = 1,
  }) {
    if (priceLevel < 1 || priceLevel > 6) {
      throw ArgumentError('El nivel de precio debe estar entre 1 y 6.');
    }

    int? minPrice;
    int? maxPrice;
    for (final child in children) {
      if (!child.isActive || child.isDeleted) continue;
      final price = _priceForLevel(child, priceLevel);
      if (price <= 0) continue;
      if (minPrice == null || price < minPrice) minPrice = price;
      if (maxPrice == null || price > maxPrice) maxPrice = price;
    }

    if (minPrice == null || maxPrice == null) return null;
    return VariantPriceRange(minPrice: minPrice, maxPrice: maxPrice);
  }

  /// Indica si el producto puede seleccionarse directamente en una operación
  /// transaccional (venta, compra, ajuste, transferencia).
  static bool isSelectableForTransaction(BaseProduct product) {
    return !product.isVariantParent;
  }

  static int _priceForLevel(ProductInDbInBranch product, int level) {
    final profile = product.saleProfile;
    return switch (level) {
      1 => profile.salePrice,
      2 => profile.salePrice2,
      3 => profile.salePrice3,
      4 => profile.salePrice4,
      5 => profile.salePrice5,
      6 => profile.salePrice6,
      _ => 0,
    };
  }

  static String _slugAscii(String value) {
    final ascii = _removeDiacritics(value);
    return ascii
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '')
        .toUpperCase();
  }

  static String _shortAxisSegment(String value, {int maxLength = 3}) {
    final slug = _slugAscii(value).replaceAll('-', '');
    return slug.length <= maxLength ? slug : slug.substring(0, maxLength);
  }

  static String _removeDiacritics(String input) {
    const replacements = {
      'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', 'ã': 'a', 'å': 'a',
      'Á': 'A', 'À': 'A', 'Ä': 'A', 'Â': 'A', 'Ã': 'A', 'Å': 'A',
      'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
      'É': 'E', 'È': 'E', 'Ë': 'E', 'Ê': 'E',
      'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i',
      'Í': 'I', 'Ì': 'I', 'Ï': 'I', 'Î': 'I',
      'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o', 'õ': 'o',
      'Ó': 'O', 'Ò': 'O', 'Ö': 'O', 'Ô': 'O', 'Õ': 'O',
      'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u',
      'Ú': 'U', 'Ù': 'U', 'Ü': 'U', 'Û': 'U',
      'ñ': 'n', 'Ñ': 'N', 'ç': 'c', 'Ç': 'C',
    };
    final buffer = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final char = input[i];
      buffer.write(replacements[char] ?? char);
    }
    return buffer.toString();
  }
}
