import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/core/access_manager.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/view_controller.dart';
import 'package:kardex_business/kardex_business.dart';

/// Dropdown interactivo para seleccionar el nivel de precio activo en la Terminal de Venta.
class TerminalPriceLevelDropdown extends StatelessWidget {
  const TerminalPriceLevelDropdown({
    super.key,
    required this.viewController,
    this.height = 38,
    this.fontSize = 13,
    this.iconSize = 16,
  });

  final SaleTerminalViewController viewController;
  final double height;
  final double fontSize;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final canChangePriceLevel = AccessManager().hasCurrentCapability(
      RoleCapability.allowPriceLevelChange,
    );
    final policy = getIt.isRegistered<AppSettingsCubit>()
        ? getIt<AppSettingsCubit>().policy
        : const AppSettingsPolicy();
    final levels = policy.activePriceLevels;
    return ListenableBuilder(
      listenable: viewController,
      builder: (context, _) {
        final selected = levels.contains(viewController.selectedPriceLevel)
            ? viewController.selectedPriceLevel
            : 1;
        return Container(
          height: height,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(8),
            color: Theme.of(context).colorScheme.surface,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Icon(Icons.sell_outlined, size: iconSize, color: Colors.blueGrey.shade600),
              const SizedBox(width: 6),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: selected,
                    isDense: true,
                    isExpanded: true,
                    icon: const Icon(Icons.arrow_drop_down, size: 20),
                    items: [
                      for (final level in levels)
                        DropdownMenuItem(
                          value: level,
                          child: Text(
                            policy.priceLabelFor(level),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: fontSize,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                    onChanged: canChangePriceLevel
                        ? (val) {
                            if (val != null) {
                              viewController.selectedPriceLevel = val;
                              viewController.requestSearchFocus();
                            }
                          }
                        : null,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
