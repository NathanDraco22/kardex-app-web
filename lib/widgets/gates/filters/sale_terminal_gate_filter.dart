import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/widgets/gates/gate_filter.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Oculta la Terminal de Venta mientras el identificador único esté activo.
///
/// La Terminal agrupa líneas por producto y no permite representar dos
/// unidades serializadas del mismo producto; el flujo previsto para esos
/// casos es facturación/órdenes.
class SaleTerminalGateFilter extends GateFilter {
  const SaleTerminalGateFilter({
    this.fallback,
    this.appSettingsCubit,
  });

  final Widget? fallback;
  final AppSettingsCubit? appSettingsCubit;

  AppSettingsCubit? _resolveAppSettingsCubit() {
    if (appSettingsCubit != null) return appSettingsCubit;
    return getIt.isRegistered<AppSettingsCubit>() ? getIt<AppSettingsCubit>() : null;
  }

  @override
  bool isAllowed(BuildContext context) {
    final cubit = _resolveAppSettingsCubit();
    if (cubit == null) return true;
    return cubit.policy.saleUniqueIdMode == ProductFeatureScope.none;
  }

  @override
  Iterable<Stream<Object?>> watchStreams(BuildContext context) {
    final cubit = _resolveAppSettingsCubit();
    return [if (cubit != null) cubit.stream];
  }

  @override
  Widget? buildFallback(BuildContext context) => fallback;
}
