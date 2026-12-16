import 'package:kardex_business/src/tools/unit_conversion_tool.dart';

/// Resultado de presentación de una cantidad base en una unidad comercial.
class UnitDisplayValue {
  const UnitDisplayValue({
    required this.quantityText,
    required this.unitName,
    required this.usedStandardFallback,
  });

  final String quantityText;
  final String unitName;
  final bool usedStandardFallback;
}

/// Resultado de desglose de stock en unidades mayoristas y unidades sueltas.
class WholesaleStockBreakdown {
  const WholesaleStockBreakdown({
    required this.wholesaleQuantity,
    required this.wholesaleUnitName,
    required this.looseQuantityText,
    required this.looseUnitName,
    required this.baseStock,
    required this.baseUnitName,
    required this.hasBreakdown,
  });

  final int wholesaleQuantity;
  final String wholesaleUnitName;
  final String looseQuantityText;
  final String looseUnitName;
  final int baseStock;
  final String baseUnitName;
  final bool hasBreakdown;

  String get primaryText {
    if (!hasBreakdown) {
      return '$baseStock $baseUnitName'.trim();
    }
    final sign = baseStock < 0 ? '-' : '';
    final absWholesale = wholesaleQuantity.abs();
    final hasWholesale = absWholesale > 0;
    final hasLoose = looseQuantityText.isNotEmpty && looseQuantityText != '0';

    if (hasWholesale && hasLoose) {
      final op = baseStock < 0 ? '-' : '+';
      return '$sign$absWholesale $wholesaleUnitName $op $looseQuantityText $looseUnitName'.trim();
    }
    if (hasWholesale) {
      return '$sign$absWholesale $wholesaleUnitName'.trim();
    }
    if (hasLoose) {
      return '$sign$looseQuantityText $looseUnitName'.trim();
    }
    return '0 $looseUnitName'.trim();
  }

  /// Texto secundario con el total en la unidad base (solo cuando hay conversión mayorista).
  String? get totalBaseText {
    if (!hasBreakdown || wholesaleQuantity == 0) return null;
    return 'Total: $baseStock $baseUnitName'.trim();
  }
}

/// Decide en qué unidad mostrar una cantidad base.
///
/// Reglas:
/// - La unidad estándar admite fracciones (Libra, Litro, Metro, Caja).
/// - Las unidades superiores solo se muestran enteras. Si la cantidad base no
///   es divisible por su factor, se muestra en la unidad estándar.
/// - Si faltan metadatos (documentos viejos), se conserva el fallback decimal
///   en la unidad seleccionada.
class UnitDisplayFormatter {
  static const int _maxDecimals = 6;

  static UnitDisplayValue formatUnitQuantity({
    required int baseQuantity,
    required int conversionFactor,
    String? selectedUnitName,
    String? standardUnitName,
    int? standardUnitFactor,
  }) {
    final safeFactor = UnitConversionTool.ensureSafeFactor(conversionFactor);
    final selectedName = _resolveUnitName(selectedUnitName, standardUnitName);
    final resolvedStandardFactor =
        standardUnitFactor != null && standardUnitFactor > 0
        ? standardUnitFactor
        : null;
    final standardName = _resolveUnitName(standardUnitName, selectedName);

    if (baseQuantity == 0) {
      return UnitDisplayValue(
        quantityText: '0',
        unitName: selectedName,
        usedStandardFallback: false,
      );
    }

    final isSuperiorUnit =
        resolvedStandardFactor != null && safeFactor > resolvedStandardFactor;

    if (isSuperiorUnit) {
      if (baseQuantity % safeFactor == 0) {
        return UnitDisplayValue(
          quantityText: _format(baseQuantity ~/ safeFactor),
          unitName: selectedName,
          usedStandardFallback: false,
        );
      }
      return UnitDisplayValue(
        quantityText: _format(baseQuantity / resolvedStandardFactor),
        unitName: standardName,
        usedStandardFallback: true,
      );
    }

    return UnitDisplayValue(
      quantityText: _format(baseQuantity / safeFactor),
      unitName: selectedName,
      usedStandardFallback: false,
    );
  }

  /// Desglosa [baseQuantity] en unidades mayoristas enteras y unidades sueltas.
  ///
  /// Si [wholesaleUnitFactor] <= 1 o su nombre coincide con [baseUnitName],
  /// retorna `hasBreakdown = false` sin alterar la presentación normal.
  static WholesaleStockBreakdown formatWholesaleBreakdown({
    required int baseQuantity,
    required String baseUnitName,
    required String wholesaleUnitName,
    required int wholesaleUnitFactor,
    String? standardUnitName,
    int? standardUnitFactor,
  }) {
    final safeBaseName = baseUnitName.trim();
    final safeWholesaleName = wholesaleUnitName.trim();
    final hasValidWholesale =
        wholesaleUnitFactor > 1 &&
        safeWholesaleName.isNotEmpty &&
        safeWholesaleName.toLowerCase() != safeBaseName.toLowerCase();

    if (!hasValidWholesale) {
      return WholesaleStockBreakdown(
        wholesaleQuantity: 0,
        wholesaleUnitName: safeWholesaleName,
        looseQuantityText: _format(baseQuantity),
        looseUnitName: safeBaseName,
        baseStock: baseQuantity,
        baseUnitName: safeBaseName,
        hasBreakdown: false,
      );
    }

    final absStock = baseQuantity.abs();
    final wholesaleQty = absStock ~/ wholesaleUnitFactor;
    final remainderBase = absStock % wholesaleUnitFactor;

    final resolvedStandardFactor =
        standardUnitFactor != null &&
                standardUnitFactor > 1 &&
                standardUnitFactor < wholesaleUnitFactor
            ? standardUnitFactor
            : 1;
    final looseName = resolvedStandardFactor > 1
        ? _resolveUnitName(standardUnitName, safeBaseName)
        : safeBaseName;
    final looseText = remainderBase == 0
        ? '0'
        : _format(remainderBase / resolvedStandardFactor);

    final displayWholesaleName = _stripTrailingUnitCount(safeWholesaleName);

    return WholesaleStockBreakdown(
      wholesaleQuantity: baseQuantity < 0 ? -wholesaleQty : wholesaleQty,
      wholesaleUnitName: displayWholesaleName.isNotEmpty
          ? displayWholesaleName
          : safeWholesaleName,
      looseQuantityText: looseText,
      looseUnitName: looseName,
      baseStock: baseQuantity,
      baseUnitName: safeBaseName,
      hasBreakdown: true,
    );
  }

  static final RegExp _trailingUnitCountPattern = RegExp(r'\s*\(\d+\s*[uU]\)\s*$');

  static String _stripTrailingUnitCount(String name) =>
      name.replaceFirst(_trailingUnitCountPattern, '').trim();

  static String _format(num value) =>
      UnitConversionTool.formatQuantity(value, maxDecimals: _maxDecimals);

  static String _resolveUnitName(String? primary, String? fallback) {
    final primaryName = primary?.trim() ?? '';
    if (primaryName.isNotEmpty) return primaryName;
    final fallbackName = fallback?.trim() ?? '';
    return fallbackName;
  }
}
