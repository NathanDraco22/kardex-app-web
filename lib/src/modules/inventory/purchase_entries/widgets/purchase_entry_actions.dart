import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/constants/route_names.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/cubit/write_purchase_entry_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/widgets/purchase_entry_confirm_dialogs.dart';
import 'package:kardex_app_front/widgets/design_system/design_system.dart';
import 'package:kardex_app_front/widgets/dialogs/dialog_manager.dart';
import 'package:kardex_business/kardex_business.dart';

class PurchaseEntryActions extends StatelessWidget {
  const PurchaseEntryActions({
    super.key,
    required this.entry,
    this.compact = false,
  });

  final PurchaseEntryInDb entry;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (entry.status != PurchaseEntryStatus.pending) {
      return const SizedBox.shrink();
    }

    final buttons = <Widget>[
      OutlinedButton.icon(
        onPressed: () => context.pushNamed(
          RouteNames.purchaseEntryEdit,
          pathParameters: {'purchaseEntryId': entry.id},
          extra: entry,
        ),
        icon: const Icon(Icons.edit_outlined, size: 18),
        label: const Text('Editar'),
      ),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppThemeTokens.danger,
          side: BorderSide(
            color: AppThemeTokens.danger.withValues(alpha: 0.45),
          ),
        ),
        onPressed: () async {
          final reason = await showCancelPurchaseEntryDialog(
            context,
            entry: entry,
          );
          if (reason == null || !context.mounted) return;
          await context.read<WritePurchaseEntryCubit>().cancel(
                entry.id,
                reason: reason,
              );
        },
        icon: const Icon(Icons.cancel_outlined, size: 18),
        label: const Text('Cancelar'),
      ),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.red.shade800,
          side: BorderSide(color: Colors.red.shade200),
        ),
        onPressed: () async {
          final confirmed = await DialogManager.confirmActionDialog(
            context,
            '¿Deseas eliminar la compra ${entry.docNumber}? '
            'Se aplicará un borrado lógico y el número de factura quedará libre.',
          );
          if (confirmed != true || !context.mounted) return;
          await context.read<WritePurchaseEntryCubit>().delete(entry.id);
        },
        icon: const Icon(Icons.delete_outline, size: 18),
        label: const Text('Eliminar'),
      ),
      FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: AppThemeTokens.success,
        ),
        onPressed: () async {
          final result = await showApprovePurchaseEntryDialog(
            context,
            entry: entry,
          );
          if (result == null || !context.mounted) return;
          await context.read<WritePurchaseEntryCubit>().approve(
                entry.id,
                useKardex: result.useKardex,
                registerAsExpense: result.registerAsExpense,
              );
        },
        icon: const Icon(Icons.check_rounded, size: 18),
        label: const Text('Aprobar'),
      ),
    ];

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < buttons.length; index++) ...[
            SizedBox(height: 42, child: buttons[index]),
            if (index < buttons.length - 1) const SizedBox(height: 8),
          ],
        ],
      );
    }

    return Wrap(spacing: 8, runSpacing: 8, children: buttons);
  }
}
