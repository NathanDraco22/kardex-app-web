import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/widgets/gates/gate_filter.dart';
import 'package:material_ui/material_ui.dart';

/// Filtro reactivo que permite mostrar contenido solo cuando un régimen fiscal
/// está activo en la configuración de la aplicación.
class FiscalGateFilter extends GateFilter {
  const FiscalGateFilter({
    this.fallback,
    this.appSettingsCubit,
  });

  final Widget? fallback;
  final AppSettingsCubit? appSettingsCubit;

  AppSettingsCubit? _resolveAppSettingsCubit() {
    if (appSettingsCubit != null) return appSettingsCubit;
    return getIt.isRegistered<AppSettingsCubit>()
        ? getIt<AppSettingsCubit>()
        : null;
  }

  @override
  bool isAllowed(BuildContext context) {
    return _resolveAppSettingsCubit()?.policy.fiscalPolicy.isFiscalEnabled ??
        false;
  }

  @override
  Iterable<Stream<Object?>> watchStreams(BuildContext context) {
    final settings = _resolveAppSettingsCubit();
    return settings != null ? [settings.stream] : const [];
  }

  @override
  Widget? buildFallback(BuildContext context) => fallback;
}
