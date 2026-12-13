import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/cubits/transfers/read_transfers_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/current_tranfers/mobile/current_tranfers_mobile_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/current_tranfers/web/current_tranfers_screen_web.dart';
import 'package:kardex_app_front/src/tools/extensiones.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class CurrentTranfersScreen extends StatelessWidget {
  const CurrentTranfersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final transferRepo = context.read<TransfersRepository>();

    return BlocProvider(
      create: (context) => ReadTransfersCubit(
        transfersRepository: transferRepo,
      )..loadPaginatedTransfers(getIt<AuthCubit>().currentBranchId),
      child: const _ResponsiveView(),
    );
  }
}

class _ResponsiveView extends StatelessWidget {
  const _ResponsiveView();

  @override
  Widget build(BuildContext context) {
    if (context.isMobileOrTablet()) {
      return const CurrentTranfersMobileScreen();
    }
    return const CurrentTranfersScreenWeb();
  }
}
