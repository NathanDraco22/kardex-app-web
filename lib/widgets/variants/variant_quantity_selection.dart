import 'package:kardex_business/kardex_business.dart';

/// Resultado individual por variante seleccionada en la matriz de cantidades.
final class VariantQuantitySelection {
  final ProductInDbInBranch product;
  final int quantity;
  final int unitPrice;
  final int priceLevel;

  const VariantQuantitySelection({
    required this.product,
    required this.quantity,
    required this.unitPrice,
    this.priceLevel = 1,
  });

  int get subtotal => UnitConversionTool.calculateLineTotal(
        unitPrice,
        quantity,
        priceUnitFactor: product.priceUnitFactor,
      );

  /// Resuelve el precio en centavos del nivel `1..6` para una variante.
  static int resolveUnitPrice(ProductInDbInBranch product, int priceLevel) {
    final profile = product.saleProfile;
    return switch (priceLevel) {
      1 => profile.salePrice,
      2 => profile.salePrice2,
      3 => profile.salePrice3,
      4 => profile.salePrice4,
      5 => profile.salePrice5,
      6 => profile.salePrice6,
      _ => profile.salePrice,
    };
  }
}
