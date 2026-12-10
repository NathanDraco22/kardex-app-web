import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/widgets/title_texfield.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Resuelve [AppSettingsPolicy] desde el árbol o `getIt`, con fallback seguro.
AppSettingsPolicy resolveAppSettingsPolicy(BuildContext context) {
  try {
    return context.watch<AppSettingsCubit>().policy;
  } catch (_) {
    if (getIt.isRegistered<AppSettingsCubit>()) {
      return getIt<AppSettingsCubit>().policy;
    }
    return const AppSettingsPolicy();
  }
}

/// Campos fiscales de producto (`taxCategory` y `customTaxRate`), visibles
/// únicamente cuando `AppSettingsPolicy.useFiscal` está activo.
class ProductFiscalFields extends StatelessWidget {
  const ProductFiscalFields({
    super.key,
    required this.creationMap,
    required this.customTaxRateController,
  });

  final Map creationMap;
  final TextEditingController customTaxRateController;

  static String _categoryLabel(ProductTaxCategory category) {
    switch (category) {
      case ProductTaxCategory.taxed:
        return 'Gravado';
      case ProductTaxCategory.exempt:
        return 'Exento';
      case ProductTaxCategory.zeroRate:
        return 'Tasa Cero';
      case ProductTaxCategory.nonSubject:
        return 'No Sujeto';
    }
  }

  @override
  Widget build(BuildContext context) {
    final policy = resolveAppSettingsPolicy(context);
    if (!policy.useFiscal) {
      return const SizedBox.shrink();
    }

    final regime = policy.fiscalPolicy.regime;
    final allowedCategories = <ProductTaxCategory>[
      ProductTaxCategory.taxed,
      ProductTaxCategory.exempt,
      ProductTaxCategory.zeroRate,
      if (regime != FiscalRegime.hondurasSar) ProductTaxCategory.nonSubject,
    ];

    final rawCategory = ProductTaxCategory.tryFromApi(
      creationMap['taxCategory'] as String?,
    );
    final selectedCategory = allowedCategories.contains(rawCategory)
        ? rawCategory
        : ProductTaxCategory.taxed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        DropdownButtonFormField<ProductTaxCategory>(
          key: const ValueKey('product_tax_category'),
          initialValue: selectedCategory,
          decoration: const InputDecoration(
            labelText: 'Categoría tributaria',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          items: allowedCategories
              .map(
                (category) => DropdownMenuItem<ProductTaxCategory>(
                  value: category,
                  child: Text(_categoryLabel(category)),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value == null) return;
            creationMap['taxCategory'] = value.apiValue;
          },
          validator: (value) {
            final effective = value ?? selectedCategory;
            creationMap['taxCategory'] = effective.apiValue;
            return null;
          },
        ),
        const SizedBox(height: 10),
        TitleTextField(
          key: const ValueKey('product_custom_tax_rate'),
          title: 'Tasa personalizada (%)',
          tooltip: 'Opcional. Déjalo vacío para usar la tasa general del país (ej. 18 para alcohol/tabaco).',
          controller: customTaxRateController,
          decoration: const InputDecoration(hintText: 'Vacío = tasa general'),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [const DecimalTextInputFormatter()],
          onChanged: (value) {
            final trimmed = value.trim();
            if (trimmed.isEmpty) {
              creationMap['customTaxRate'] = null;
              return;
            }
            final parsed = double.tryParse(trimmed.replaceAll(',', '.'));
            if (parsed != null && parsed >= 0 && parsed <= 100) {
              creationMap['customTaxRate'] = parsed;
            }
          },
          validator: (value) {
            final trimmed = value?.trim() ?? '';
            if (trimmed.isEmpty) {
              creationMap['customTaxRate'] = null;
              return null;
            }
            final parsed = double.tryParse(trimmed.replaceAll(',', '.'));
            if (parsed == null || parsed < 0 || parsed > 100) {
              return 'Ingresa un porcentaje válido (0 - 100)';
            }
            creationMap['customTaxRate'] = parsed;
            return null;
          },
        ),
      ],
    );
  }
}
