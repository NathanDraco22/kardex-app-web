import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/widgets/dialogs/models/commercial_product_result.dart';
import 'package:kardex_business/kardex_business.dart';

AppSettingsPolicy _resolvePolicy(BuildContext context) {
  try {
    return context.watch<AppSettingsCubit>().policy;
  } catch (_) {
    if (getIt.isRegistered<AppSettingsCubit>()) {
      return getIt<AppSettingsCubit>().policy;
    }
    return const AppSettingsPolicy();
  }
}

/// Dropdown reutilizable para seleccionar un nivel de precio (`1..maxLevel`,
/// y opcionalmente `0` para precio manual).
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
    this.maxLevel,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final String Function(int level)? labelBuilder;
  final bool includeManualOption;
  final bool enabled;
  final FocusNode? focusNode;
  final String? title;
  final int? maxLevel;

  @override
  Widget build(BuildContext context) {
    final policy = _resolvePolicy(context);
    final effectiveMaxLevel = maxLevel ?? policy.maxPriceLevel;

    final items = <DropdownMenuItem<int>>[
      for (int level = 1; level <= effectiveMaxLevel; level++)
        DropdownMenuItem<int>(
          value: level,
          child: Text(
            labelBuilder?.call(level) ?? policy.priceLabelFor(level),
          ),
        ),
      if (includeManualOption)
        const DropdownMenuItem<int>(
          value: 0,
          child: Text("Precio manual"),
        ),
    ];

    final effectiveValue =
        (value == 0 && includeManualOption) ||
            (value >= 1 && value <= effectiveMaxLevel)
        ? value
        : 1;

    final dropdown = DropdownButton<int>(
      focusNode: focusNode,
      value: effectiveValue,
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
    final policy = _resolvePolicy(context);

    int priceForLevel(int level) =>
        PriceConditionPolicy.priceForLevel(product.saleProfile, level);

    return PriceLevelDropdown(
      title: "Nivel de Precio",
      focusNode: focusNode,
      value: result.selectedPriceLevel,
      maxLevel: policy.maxPriceLevel,
      includeManualOption: isUserAdmin,
      enabled: enabled,
      labelBuilder: (level) {
        final stored = priceForLevel(level);
        final display = UnitConversionTool.toDisplayPriceOrCost(
          stored,
          result.conversionFactor,
          priceUnitFactor: product.priceUnitFactor,
        );
        return "${policy.priceLabelFor(level)} "
            "(${NumberFormatter.convertToMoneyLike(display)})";
      },
      onChanged: (value) {
        if (value != 0 && priceForLevel(value) == 0) {
          return;
        }

        result.selectedPriceLevel = value;
        if (value != 0) {
          result.newPrice = priceForLevel(value);
        }
        onChanged();
      },
    );
  }
}
