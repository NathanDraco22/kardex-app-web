import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/cubit/read_purchase_entries_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/mobile/purchase_entry_list_mobile_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/web/purchase_entry_list_web_screen.dart';
import 'package:kardex_app_front/src/tools/extensiones.dart';
import 'package:kardex_business/kardex_business.dart';

class PurchaseEntryListScreen extends StatelessWidget {
  const PurchaseEntryListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = context.read<PurchaseEntriesRepository>();
    final branchId = getIt<AuthCubit>().currentBranchId;

    return BlocProvider(
      create: (_) => ReadPurchaseEntriesCubit(
        repository: repository,
        branchId: branchId,
      )..loadFirstPage(),
      child: context.isMobileOrTablet()
          ? const PurchaseEntryListMobileScreen()
          : const PurchaseEntryListWebScreen(),
    );
  }
}
