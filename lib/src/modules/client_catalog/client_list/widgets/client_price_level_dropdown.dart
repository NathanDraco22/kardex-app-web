import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

typedef ClientPriceLevelChanged =
    void Function({
      required bool usePreferredPrice,
      required int defaultPriceLevel,
    });

/// Selector compartido de precio preferencial de un cliente.
///
/// "Sin Preferencia" se representa como `usePreferredPrice = false` y
/// `defaultPriceLevel = 1`; un nivel se representa como
/// `usePreferredPrice = true` y `defaultPriceLevel = N`. El widget no decide
/// si debe mostrarse; esa decisión la toma el formulario con
/// `AppSettingsPolicy.useClientPreferredPrices`.
///
/// Si el cliente tiene un nivel 5/6 y `useExtraPrices` está apagado, el
/// selector muestra "Sin Preferencia" sin modificar el estado hasta que el
/// usuario cambie explícitamente la opción.
class ClientPriceLevelDropdown extends StatelessWidget {
  const ClientPriceLevelDropdown({
    super.key,
    required this.usePreferredPrice,
    required this.defaultPriceLevel,
    required this.onChanged,
  });

  final bool usePreferredPrice;
  final int defaultPriceLevel;
  final ClientPriceLevelChanged onChanged;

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
    final levels = policy.activePriceLevels;
    final selectedValue =
        usePreferredPrice &&
            levels.contains(defaultPriceLevel)
        ? defaultPriceLevel
        : 0;

    return DropdownButtonFormField<int>(
      decoration: const InputDecoration(
        labelText: 'Nivel de precio predeterminado',
        border: OutlineInputBorder(),
      ),
      initialValue: selectedValue,
      items: [
        const DropdownMenuItem<int>(
          value: 0,
          child: Text('Sin Preferencia'),
        ),
        for (final level in levels)
          DropdownMenuItem<int>(
            value: level,
            child: Text(policy.priceLabelFor(level)),
          ),
      ],
      onChanged: (selected) {
        if (selected == null) return;
        if (selected == 0) {
          onChanged(usePreferredPrice: false, defaultPriceLevel: 1);
          return;
        }
        onChanged(usePreferredPrice: true, defaultPriceLevel: selected);
      },
    );
  }
}
