import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/constants/route_names.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/cubit/read_purchase_entries_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/detail/purchase_entry_detail_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/widgets/purchase_entry_list_tile.dart';
import 'package:kardex_app_front/widgets/dialogs/selectors/supplier_selection_dialog.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';

part 'sections/list_header_section.dart';
part 'sections/list_content_section.dart';

class PurchaseEntryListWebScreen extends StatelessWidget {
  const PurchaseEntryListWebScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Entradas por Compra'),
        actions: [
          BlocBuilder<ReadPurchaseEntriesCubit, ReadPurchaseEntriesState>(
            builder: (context, state) {
              final isRefreshing =
                  state is ReadPurchaseEntriesSuccess && state.isRefreshing;
              return IconButton(
                tooltip: 'Actualizar',
                onPressed: isRefreshing
                    ? null
                    : () => context.read<ReadPurchaseEntriesCubit>().refresh(),
                icon: isRefreshing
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
          padding: EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ListHeaderSection(),
              SizedBox(height: 8),
              Expanded(child: _ListContentSection()),
            ],
          ),
        ),
      ),
    );
  }
}
