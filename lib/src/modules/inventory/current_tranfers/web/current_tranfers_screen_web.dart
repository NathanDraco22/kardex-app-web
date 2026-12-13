import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/constants/route_names.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/cubits/transfers/read_transfers_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/current_tranfers/transfer_detail/transfer_detail_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/current_tranfers/widget/tranfer_status_badge.dart';
import 'package:kardex_app_front/src/modules/inventory/current_tranfers/widget/transfer_direction_badge.dart';
import 'package:kardex_app_front/src/tools/row_color_tool.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

part 'sections/content_section.dart';
part 'sections/header_section.dart';

class CurrentTranfersScreenWeb extends StatelessWidget {
  const CurrentTranfersScreenWeb({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transferencias'),
        actions: [
          BlocBuilder<ReadTransfersCubit, ReadTransfersState>(
            builder: (context, state) {
              final isLoading = state is ReadTransfersLoading;
              return IconButton(
                tooltip: 'Actualizar',
                onPressed: isLoading
                    ? null
                    : () => context
                        .read<ReadTransfersCubit>()
                        .loadPaginatedTransfers(getIt<AuthCubit>().currentBranchId),
                icon: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HeaderSection(),
              SizedBox(height: 8),
              Expanded(child: _ContentSection()),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _openCreateTransfer(BuildContext context) async {
  await context.pushNamed(RouteNames.createTransfer);
}
