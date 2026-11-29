import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_state.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/cubits/shift/shift_cubit.dart';
import 'package:kardex_app_front/cubits/shift/shift_state.dart';

/// Botón de acción compacto para abrir los movimientos de efectivo.
///
/// Con turnos activos solo aparece si hay un turno abierto en la sucursal
/// actual. Con turnos desactivados siempre está disponible y abre la lista de
/// Movimientos de Caja del usuario.
class ShiftCashMovementsIconButton extends StatelessWidget {
  const ShiftCashMovementsIconButton({
    super.key,
    required this.onPressed,
  });

  final VoidCallback onPressed;

  Widget _buildIcon(String tooltip) {
    return IconButton(
      icon: const Icon(Icons.swap_vert_rounded),
      tooltip: tooltip,
      onPressed: onPressed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsCubit = getIt.isRegistered<AppSettingsCubit>()
        ? getIt<AppSettingsCubit>()
        : null;
    if (settingsCubit == null) return const SizedBox.shrink();

    return BlocBuilder<AppSettingsCubit, AppSettingsState>(
      bloc: settingsCubit,
      builder: (context, _) {
        if (settingsCubit.currentSettings == null) {
          return const SizedBox.shrink();
        }
        if (!settingsCubit.policy.useShifts) {
          return _buildIcon('Movimientos de caja');
        }

        final authCubit = getIt.isRegistered<AuthCubit>()
            ? getIt<AuthCubit>()
            : null;
        if (authCubit == null) return const SizedBox.shrink();

        return BlocBuilder<AuthCubit, AuthState>(
          bloc: authCubit,
          builder: (context, _) {
            final shiftCubit = getIt.isRegistered<ShiftCubit>()
                ? getIt<ShiftCubit>()
                : null;
            if (shiftCubit == null) return const SizedBox.shrink();

            return BlocBuilder<ShiftCubit, ShiftState>(
              bloc: shiftCubit,
              builder: (context, state) {
                if (!shiftCubit.isOpenInCurrentBranch) {
                  return const SizedBox.shrink();
                }
                return _buildIcon('Movimientos del turno');
              },
            );
          },
        );
      },
    );
  }
}
