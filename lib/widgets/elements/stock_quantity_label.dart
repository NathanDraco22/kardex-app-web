import 'package:material_ui/material_ui.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/tools/inventory_unit_tool.dart';

/// Muestra una cantidad de stock en la unidad de venta y, si aplica, también
/// en la unidad base del producto. Opcionalmente puede desglosar en unidad
/// mayorista y unidades sueltas.
class StockQuantityLabel extends StatelessWidget {
  const StockQuantityLabel({
    super.key,
    required this.baseStock,
    required this.baseUnitName,
    required this.displayUnitName,
    required this.displayUnitFactor,
    this.title,
    this.color,
    this.textAlign = TextAlign.start,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    this.showBase = true,
    this.showWholesaleBreakdown = false,
    this.wholesaleUnitName,
    this.wholesaleUnitFactor,
  });

  final int baseStock;
  final String baseUnitName;
  final String displayUnitName;
  final int displayUnitFactor;

  final String? title;
  final Color? color;
  final TextAlign textAlign;
  final CrossAxisAlignment crossAxisAlignment;

  /// Si es `false`, solo muestra la cantidad en la unidad de venta.
  final bool showBase;

  /// Si es `true` y existe unidad mayorista válida, muestra el desglose
  /// en unidades mayoristas + unidades sueltas y el total base debajo.
  final bool showWholesaleBreakdown;
  final String? wholesaleUnitName;
  final int? wholesaleUnitFactor;

  @override
  Widget build(BuildContext context) {
    final breakdown = showWholesaleBreakdown &&
            wholesaleUnitName != null &&
            wholesaleUnitFactor != null
        ? UnitDisplayFormatter.formatWholesaleBreakdown(
            baseQuantity: baseStock,
            baseUnitName: baseUnitName,
            wholesaleUnitName: wholesaleUnitName!,
            wholesaleUnitFactor: wholesaleUnitFactor!,
            standardUnitName: displayUnitName,
            standardUnitFactor: displayUnitFactor,
          )
        : null;

    if (breakdown != null && breakdown.hasBreakdown) {
      final subtitle = breakdown.totalBaseText;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: crossAxisAlignment,
        children: [
          if (title != null) Text(title!, textAlign: textAlign),
          Text(
            breakdown.primaryText,
            textAlign: textAlign,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: color,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle,
              textAlign: textAlign,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ],
      );
    }

    final hasConversion =
        displayUnitFactor > 1 && displayUnitName.trim().isNotEmpty && displayUnitName != baseUnitName;

    final primaryText = hasConversion
        ? "${InventoryUnitTool.formatBaseStock(baseStock, displayUnitFactor)} $displayUnitName"
        : "$baseStock $baseUnitName";

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: crossAxisAlignment,
      children: [
        if (title != null) Text(title!, textAlign: textAlign),
        Text(
          primaryText,
          textAlign: textAlign,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: color,
          ),
        ),
        if (hasConversion && showBase) ...[
          const SizedBox(height: 2),
          Text(
            "Base: $baseStock $baseUnitName",
            textAlign: textAlign,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ],
    );
  }
}
