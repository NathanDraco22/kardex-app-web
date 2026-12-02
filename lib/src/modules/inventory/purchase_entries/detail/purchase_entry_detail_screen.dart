import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/cubit/read_purchase_entry_detail_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/cubit/write_purchase_entry_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/mobile/purchase_entry_detail_mobile_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/web/purchase_entry_detail_web_screen.dart';
import 'package:kardex_app_front/src/tools/extensiones.dart';
import 'package:kardex_app_front/src/tools/loading_dialog.dart';
import 'package:kardex_app_front/widgets/design_system/design_system.dart';
import 'package:kardex_app_front/widgets/dialogs/dialog_manager.dart';
import 'package:kardex_business/kardex_business.dart';

/// Abre el detalle de una compra usando `Navigator` sin depender de rutas en `GoRouter`.
Future<void> showPurchaseEntryDetailScreen(
  BuildContext context,
  String purchaseEntryId, {
  PurchaseEntryInDb? initialEntry,
}) async {
  final repository = context.read<PurchaseEntriesRepository>();
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => RepositoryProvider<PurchaseEntriesRepository>.value(
        value: repository,
        child: PurchaseEntryDetailScreen(
          purchaseEntryId: purchaseEntryId,
          initialEntry: initialEntry,
        ),
      ),
    ),
  );
}

class PurchaseEntryDetailScreen extends StatelessWidget {
  const PurchaseEntryDetailScreen({
    super.key,
    required this.purchaseEntryId,
    this.initialEntry,
  });

  final String purchaseEntryId;
  final PurchaseEntryInDb? initialEntry;

  @override
  Widget build(BuildContext context) {
    final repository = context.read<PurchaseEntriesRepository>();

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ReadPurchaseEntryDetailCubit(
            repository: repository,
            purchaseEntryId: purchaseEntryId,
          )..load(initialEntry: initialEntry),
        ),
        BlocProvider(
          create: (_) => WritePurchaseEntryCubit(repository: repository),
        ),
      ],
      child: const _RootScaffold(),
    );
  }
}

class _RootScaffold extends StatelessWidget {
  const _RootScaffold();

  @override
  Widget build(BuildContext context) {
    return BlocListener<WritePurchaseEntryCubit, WritePurchaseEntryState>(
      listener: (context, state) {
        switch (state) {
          case WritingPurchaseEntry():
            LoadingDialogManager.showLoadingDialog(context);
          case PurchaseEntryApproved():
            LoadingDialogManager.closeLoadingDialog(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Compra aprobada. Inventario, precios y gastos actualizados.',
                ),
              ),
            );
          case PurchaseEntryCancelled():
            LoadingDialogManager.closeLoadingDialog(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Compra cancelada correctamente.')),
            );
          case PurchaseEntryUpdated():
            LoadingDialogManager.closeLoadingDialog(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Compra actualizada correctamente.')),
            );
          case PurchaseEntryDeleted():
            LoadingDialogManager.closeLoadingDialog(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Compra eliminada correctamente.')),
            );
            if (context.mounted) Navigator.of(context).maybePop();
          case WritePurchaseEntryError(:final message):
            LoadingDialogManager.closeLoadingDialog(context);
            DialogManager.showErrorDialog(context, message);
          default:
            break;
        }
      },
      child: BlocBuilder<ReadPurchaseEntryDetailCubit, ReadPurchaseEntryDetailState>(
        builder: (context, state) {
          switch (state) {
            case ReadPurchaseEntryDetailInitial():
            case ReadPurchaseEntryDetailLoading():
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            case ReadPurchaseEntryDetailError(:final message):
              return Scaffold(
                appBar: AppBar(title: const Text('Compra')),
                body: AppEmptyState(
                  icon: Icons.error_outline_rounded,
                  title: 'No se pudo cargar la compra',
                  subtitle: message,
                  accentColor: AppThemeTokens.danger,
                  actionLabel: 'Reintentar',
                  actionIcon: Icons.refresh_rounded,
                  onAction: () => context
                      .read<ReadPurchaseEntryDetailCubit>()
                      .refresh(),
                ),
              );
            case ReadPurchaseEntryDetailSuccess(:final entry):
              if (context.isMobileOrTablet()) {
                return PurchaseEntryDetailMobileScreen(entry: entry);
              }
              return PurchaseEntryDetailWebScreen(entry: entry);
          }
        },
      ),
    );
  }
}
