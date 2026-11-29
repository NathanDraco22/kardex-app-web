import 'package:kardex_business/src/domain/models/common/sale_item_model.dart';

/// Reglas de negocio para Vencimiento, Lote e Identificador Único (UID) en
/// documentos comerciales.
///
/// El UID es opcional. Cuando tiene valor, la línea representa exactamente una
/// unidad base y no puede repetirse dentro del mismo documento.
final class SaleTrackingPolicy {
  const SaleTrackingPolicy();

  static String? validateItem({
    required String productName,
    required String uniqueId,
    required int quantity,
    required int bonQuantity,
    int conversionFactor = 1,
  }) {
    final uid = uniqueId.trim();
    if (uid.isEmpty) return null;

    if (quantity != 1 ||
        bonQuantity != 0 ||
        conversionFactor != 1) {
      return '$productName: con UID la cantidad debe ser 1 unidad base, sin bonificación y en la unidad base.';
    }
    return null;
  }

  static String? validateDocument(List<SaleItem> items) {
    final seenUniqueIds = <String>{};

    for (final item in items) {
      final error = validateItem(
        productName: item.product.name,
        uniqueId: item.uniqueId,
        quantity: item.quantity,
        bonQuantity: item.bonQuantity,
        conversionFactor: item.conversionFactor,
      );
      if (error != null) return error;

      final uid = item.uniqueId.trim();
      if (uid.isEmpty) continue;

      if (!seenUniqueIds.add(uid)) {
        return 'El UID "$uid" está repetido en el documento.';
      }
    }

    return null;
  }
}
