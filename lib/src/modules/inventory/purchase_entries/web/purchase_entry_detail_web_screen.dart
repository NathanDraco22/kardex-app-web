import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/widgets/purchase_entry_actions.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/widgets/purchase_entry_item_table.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/widgets/purchase_entry_list_tile.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/widgets/purchase_entry_status_chip.dart';
import 'package:kardex_app_front/widgets/design_system/design_system.dart';
import 'package:kardex_app_front/widgets/title_texfield.dart';
import 'package:kardex_business/kardex_business.dart';

part 'sections/detail_header_section.dart';
part 'sections/detail_content_section.dart';

class PurchaseEntryDetailWebScreen extends StatelessWidget {
  const PurchaseEntryDetailWebScreen({super.key, required this.entry});

  final PurchaseEntryInDb entry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Compra ${entry.docNumber}'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 280,
                child: _DetailHeaderSection(entry: entry),
              ),
              const SizedBox(height: 8),
              Expanded(child: _DetailContentSection(entry: entry)),
            ],
          ),
        ),
      ),
    );
  }
}
