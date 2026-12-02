import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/widgets/dialogs/models/commercial_product_result.dart';

/// Dropdown reutilizable para seleccionar un nivel de precio (`1..4`, y
/// opcionalmente `0` para precio manual).
class PriceLevelDropdown extends StatelessWidget {
  const PriceLevelDropdown({
    super.key,
    required this.value,
    required this.onChanged,
    this.labelBuilder,
    this.includeManualOption = false,
    this.enabled = true,
    this.focusNode,
    this.title,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final String Function(int level)? labelBuilder;
  final bool includeManualOption;
  final bool enabled;
  final FocusNode? focusNode;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final items = <DropdownMenuItem<int>>[
      for (int level = 1; level <= 4; level++)
        DropdownMenuItem<int>(
          value: level,
          child: Text(labelBuilder?.call(level) ?? "Precio $level"),
        ),
      if (includeManualOption)
        const DropdownMenuItem<int>(
          value: 0,
          child: Text("Precio manual"),
        ),
    ];

    final dropdown = DropdownButton<int>(
      focusNode: focusNode,
      value: value,
      isExpanded: true,
      items: items,
      onChanged: enabled
          ? (selected) {
              if (selected == null) return;
              onChanged(selected);
            }
          : null,
    );

    if (title == null) return dropdown;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title!,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        dropdown,
      ],
    );
  }
}

class PriceLevelDropdownSelector extends StatelessWidget {
  const PriceLevelDropdownSelector({
    super.key,
    required this.result,
    required this.isUserAdmin,
    required this.onChanged,
    this.enabled = true,
    this.focusNode,
  });

  final CommercialProductResult result;
  final bool isUserAdmin;
  final VoidCallback onChanged;
  final bool enabled;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final product = result.product;
    final priceMap = {
      1: product.saleProfile.salePrice,
      2: product.saleProfile.salePrice2,
      3: product.saleProfile.salePrice3,
      4: product.saleProfile.salePrice4,
    };

    return PriceLevelDropdown(
      title: "Nivel de Precio",
      focusNode: focusNode,
      value: result.selectedPriceLevel,
      includeManualOption: isUserAdmin,
      enabled: enabled,
      labelBuilder: (level) {
        final stored = priceMap[level] ?? 0;
        final display = UnitConversionTool.toDisplayPriceOrCost(
          stored,
          result.conversionFactor,
          priceUnitFactor: product.priceUnitFactor,
        );
        return "Precio $level (${NumberFormatter.convertToMoneyLike(display)})";
      },
      onChanged: (value) {
        if (value != 0 && priceMap[value] == 0) {
          return;
        }

        result.selectedPriceLevel = value;
        if (value != 0) {
          result.newPrice = priceMap[value]!;
        }
        onChanged();
      },
    );
  }
}
