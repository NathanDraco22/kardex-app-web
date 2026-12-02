import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/widgets/dialogs/price_conditions_editor_dialog.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class PriceConditionsSection extends StatefulWidget {
  const PriceConditionsSection({
    super.key,
    required this.creationMap,
    this.currentProduct,
    this.defaultUnitNameOverride,
    this.defaultUnitFactorOverride,
  });

  final Map creationMap;
  final ProductInDb? currentProduct;
  final String? defaultUnitNameOverride;
  final int? defaultUnitFactorOverride;

  @override
  State<PriceConditionsSection> createState() => _PriceConditionsSectionState();
}

class _PriceConditionsSectionState extends State<PriceConditionsSection> {
  late List<PriceCondition> _conditions;

  @override
  void initState() {
    super.initState();
    final rawList = widget.creationMap['priceConditions'];
    if (rawList is List && rawList.isNotEmpty) {
      _conditions = PriceConditionPolicy.normalize(
        rawList
            .map((e) => e is PriceCondition
                ? e
                : PriceCondition.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
    } else if (widget.currentProduct != null) {
      _conditions = PriceConditionPolicy.normalize(
        widget.currentProduct!.priceConditions,
      );
    } else {
      _conditions = [];
    }
    _syncToMap();
  }

  void _syncToMap() {
    widget.creationMap['priceConditions'] =
        _conditions.map((e) => e.toJson()).toList();
  }

  ({String name, int factor}) _resolveDefaultUnit() {
    final overrideName = widget.defaultUnitNameOverride?.trim();
    final overrideFactor = widget.defaultUnitFactorOverride;
    if (overrideName != null &&
        overrideName.isNotEmpty &&
        overrideFactor != null &&
        overrideFactor > 0) {
      return (name: overrideName, factor: overrideFactor);
    }

    final rawExtras = widget.creationMap['extraUnits'];
    final defaultIdx =
        (widget.creationMap['defaultUnitIndex'] as num?)?.toInt() ??
            widget.currentProduct?.defaultUnitIndex ??
            0;

    if (defaultIdx > 0 && rawExtras is List && defaultIdx - 1 < rawExtras.length) {
      final entry = rawExtras[defaultIdx - 1];
      if (entry is ExtraUnit) {
        return (
          name: entry.name.trim(),
          factor: UnitConversionTool.ensureSafeFactor(entry.conversionFactor),
        );
      }
      if (entry is Map) {
        final name = (entry['name'] as String?)?.trim() ?? '';
        final factor = (entry['conversionFactor'] as num?)?.toInt() ?? 1;
        if (name.isNotEmpty) {
          return (
            name: name,
            factor: UnitConversionTool.ensureSafeFactor(factor),
          );
        }
      }
    }

    final baseName = (widget.creationMap['unitName'] as String?)?.trim() ??
        widget.currentProduct?.unitName ??
        '';
    return (name: baseName, factor: 1);
  }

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

  @override
  Widget build(BuildContext context) {
    final policy = _resolvePolicy(context);
    if (!policy.usePriceConditions) {
      return const SizedBox.shrink();
    }

    final visibleCount = _conditions
        .where((condition) => condition.priceLevel <= policy.maxPriceLevel)
        .length;

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.primary,
        ),
        onPressed: () async {
          final defaultUnit = _resolveDefaultUnit();
          final result = await showPriceConditionsEditor(
            context,
            initialConditions: _conditions,
            defaultUnitName: defaultUnit.name,
            defaultUnitFactor: defaultUnit.factor,
          );
          if (result == null || !mounted) return;
          setState(() {
            _conditions = PriceConditionPolicy.normalize(result);
            _syncToMap();
          });
        },
        icon: const Icon(Icons.price_change_outlined),
        label: Text('Condiciones de Precios ($visibleCount)'),
      ),
    );
  }
}
