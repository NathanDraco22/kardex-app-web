import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/widgets/gates/gate_filter.dart';
import 'package:material_ui/material_ui.dart';

/// Filtro reactivo del módulo "Entradas por Compra".
///
/// Exige sesión autenticada y `policy.purchaseEntries.enabled`. El backend
/// vuelve a validar la bandera en cada operación.
class PurchaseEntriesGateFilter extends GateFilter {
  const PurchaseEntriesGateFilter({
    this.fallback,
    this.appSettingsCubit,
    this.authCubit,
  });

  final Widget? fallback;
  final AppSettingsCubit? appSettingsCubit;
  final AuthCubit? authCubit;

  AppSettingsCubit? _resolveAppSettingsCubit() {
    if (appSettingsCubit != null) return appSettingsCubit;
    return getIt.isRegistered<AppSettingsCubit>()
        ? getIt<AppSettingsCubit>()
        : null;
  }

  AuthCubit? _resolveAuthCubit() {
    if (authCubit != null) return authCubit;
    return getIt.isRegistered<AuthCubit>() ? getIt<AuthCubit>() : null;
  }

  @override
  bool isAllowed(BuildContext context) {
    final auth = _resolveAuthCubit();
    if (auth == null || auth.state is! Authenticated) return false;
    return _resolveAppSettingsCubit()?.policy.usePurchaseEntries ?? false;
  }

  @override
  Iterable<Stream<Object?>> watchStreams(BuildContext context) {
    final settings = _resolveAppSettingsCubit();
    final auth = _resolveAuthCubit();
    return [
      if (settings != null) settings.stream,
      if (auth != null) auth.stream,
    ];
  }

  @override
  Widget? buildFallback(BuildContext context) => fallback;
}
