import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/cubit/write_purchase_entry_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/mobile/purchase_entry_form_mobile_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/purchase_entry_mediator.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/view_controller.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/web/purchase_entry_form_web_screen.dart';
import 'package:kardex_app_front/src/tools/extensiones.dart';
import 'package:kardex_app_front/src/tools/loading_dialog.dart';
import 'package:kardex_app_front/widgets/design_system/design_system.dart';
import 'package:kardex_app_front/widgets/dialogs/dialog_manager.dart';
import 'package:kardex_business/kardex_business.dart';

class PurchaseEntryFormScreen extends StatefulWidget {
  const PurchaseEntryFormScreen({
    super.key,
    this.purchaseEntryId,
    this.initialEntry,
  });

  final String? purchaseEntryId;
  final PurchaseEntryInDb? initialEntry;

  bool get isEditing => purchaseEntryId != null || initialEntry != null;

  @override
  State<PurchaseEntryFormScreen> createState() => _PurchaseEntryFormScreenState();
}

class _PurchaseEntryFormScreenState extends State<PurchaseEntryFormScreen> {
  late final PurchaseEntryViewController _viewController;

  PurchaseEntryInDb? _editingEntry;
  bool _isLoadingInitial = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    final policy = getIt<AppSettingsCubit>().policy;
    _viewController = PurchaseEntryViewController(
      settings: policy.purchaseEntries,
      taxName: policy.taxName,
      taxRate: policy.taxRate,
    );
    _editingEntry = widget.initialEntry;

    if (widget.isEditing) {
      _isLoadingInitial = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitialData());
    }
  }

  @override
  void dispose() {
    _viewController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    if (!mounted) return;
    setState(() {
      _isLoadingInitial = true;
      _loadError = null;
    });

    try {
      final entry = _editingEntry ??
          await context
              .read<PurchaseEntriesRepository>()
              .getPurchaseEntryById(widget.purchaseEntryId!);

      if (!mounted) return;

      if (entry.status != PurchaseEntryStatus.pending) {
        setState(() {
          _loadError = 'Solo las compras pendientes pueden editarse.';
          _isLoadingInitial = false;
        });
        return;
      }

      final supplier = await context
          .read<SuppliersRepository>()
          .getSupplierById(entry.supplierId);
      if (!mounted) return;
      final productIds = entry.items
          .map((item) => item.productId)
          .toSet()
          .toList(growable: false);
      final products = productIds.isEmpty
          ? <ProductInDbInBranch>[]
          : await context.read<ProductsRepository>().getProductsInBranchByIds(
                branchId: entry.branchId,
                request: GetProductsInBranchRequest(productIds: productIds),
              );

      if (!mounted) return;

      final allProductsLoaded = _viewController.prefill(
        entry: entry,
        products: products,
        supplier: supplier,
      );

      setState(() {
        _editingEntry = entry;
        _isLoadingInitial = false;
        _loadError = allProductsLoaded
            ? null
            : 'Algunos productos de la compra ya no están disponibles en la sucursal. '
                'No es posible editarla sin perder información.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingInitial = false;
        _loadError = error.toString().replaceFirst('HttpServiceException: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.read<PurchaseEntriesRepository>();

    return BlocProvider(
      create: (_) => WritePurchaseEntryCubit(repository: repository),
      child: PurchaseEntryMediator(
        viewController: _viewController,
        child: _RootScaffold(
          isEditing: widget.isEditing,
          editingEntry: _editingEntry,
          isLoadingInitial: _isLoadingInitial,
          loadError: _loadError,
          onRetry: _loadInitialData,
        ),
      ),
    );
  }
}

class _RootScaffold extends StatelessWidget {
  const _RootScaffold({
    required this.isEditing,
    required this.editingEntry,
    required this.isLoadingInitial,
    required this.loadError,
    required this.onRetry,
  });

  final bool isEditing;
  final PurchaseEntryInDb? editingEntry;
  final bool isLoadingInitial;
  final String? loadError;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return BlocListener<WritePurchaseEntryCubit, WritePurchaseEntryState>(
      listener: (context, state) {
        switch (state) {
          case WritingPurchaseEntry():
            LoadingDialogManager.showLoadingDialog(context);
          case PurchaseEntryCreated():
            LoadingDialogManager.closeLoadingDialog(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Compra guardada como pendiente.'),
              ),
            );
            if (context.mounted) context.pop();
          case PurchaseEntryUpdated():
            LoadingDialogManager.closeLoadingDialog(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Compra actualizada correctamente.')),
            );
            if (context.mounted) context.pop();
          case WritePurchaseEntryError(:final message):
            LoadingDialogManager.closeLoadingDialog(context);
            DialogManager.showErrorDialog(context, message);
          default:
            break;
        }
      },
      child: Builder(
        builder: (context) {
          if (isLoadingInitial) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (loadError != null) {
            return Scaffold(
              appBar: AppBar(
                title: Text(
                  isEditing ? 'Editar Compra' : 'Nueva Compra',
                ),
              ),
              body: AppEmptyState(
                icon: Icons.error_outline_rounded,
                title: 'No se pudo abrir la compra',
                subtitle: loadError,
                accentColor: AppThemeTokens.danger,
                actionLabel: 'Reintentar',
                actionIcon: Icons.refresh_rounded,
                onAction: onRetry,
              ),
            );
          }

          if (context.isMobileOrTablet()) {
            return PurchaseEntryFormMobileScreen(
              editingEntry: editingEntry,
              isEditing: isEditing,
            );
          }

          return PurchaseEntryFormWebScreen(
            editingEntry: editingEntry,
            isEditing: isEditing,
          );
        },
      ),
    );
  }
}
