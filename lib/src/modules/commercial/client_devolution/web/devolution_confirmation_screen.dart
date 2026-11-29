import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/cubits/shift/shift_cubit.dart';
import 'package:kardex_app_front/src/core/shift_guard.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/src/modules/commercial/client_devolution/cubits/write_devolution_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/client_devolution/modals/confirm_devolution_modal.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/devolution_viewer.dart';
import 'package:kardex_app_front/widgets/dialogs/dialog_manager.dart';

part 'confirmation_sections/content_section.dart';
part 'confirmation_sections/header_section.dart';

class DevolutionConfirmationScreen extends StatelessWidget {
  const DevolutionConfirmationScreen({
    super.key,
    required this.invoice,
    required this.selectedItems,
    required this.description,
  });

  final InvoiceInDb invoice;
  final List<SaleItem> selectedItems;
  final String description;

  @override
  Widget build(BuildContext context) {
    final devolutionsRepo = context.read<DevolutionsRepository>();
    return BlocProvider(
      create: (context) => WriteDevolutionCubit(devolutionsRepository: devolutionsRepo),
      child: _RootScaffold(
        invoice: invoice,
        selectedItems: selectedItems,
        description: description,
      ),
    );
  }
}

class _RootScaffold extends StatelessWidget {
  const _RootScaffold({
    required this.invoice,
    required this.selectedItems,
    required this.description,
  });

  final InvoiceInDb invoice;
  final List<SaleItem> selectedItems;
  final String description;

  @override
  Widget build(BuildContext context) {
    final writeCubit = context.read<WriteDevolutionCubit>();
    final authCubit = getIt<AuthCubit>();
    final authState = authCubit.state;

    if (authState is! Authenticated) {
      return const Center(
        child: SizedBox.shrink(),
      );
    }

    final user = authState.session.user;

    return BlocListener(
      bloc: writeCubit,
      listener: (context, state) async {
        if (state is WriteDevolutionInProgress) {
          LoadingDialogManager.showLoadingDialog(context);
        }

        if (state is WriteDevolutionError) {
          LoadingDialogManager.closeLoadingDialog(context);
          DialogManager.showErrorDialog(context, state.error);
        }

        if (state is WriteDevolutionSuccess) {
          LoadingDialogManager.closeLoadingDialog(context);
          await DialogManager.showInfoDialog(context, "Devolución guardada con éxito");
          if (!context.mounted) return;
          await showDevolutionViewerDialog(context, state.devolution);
          if (!context.mounted) return;
          Navigator.pop(context);
          Navigator.pop(context);
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Confirmar"),
        ),
        body: _Body(
          invoice: invoice,
          selectedItems: selectedItems,
          description: description,
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endTop,
        floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.check),
          label: const Text("Finalizar Devolución"),
          onPressed: () async {
            if (invoice.invoiceDiscount > 0) {
              DialogManager.showErrorDialog(
                context,
                "No se permiten devoluciones por producto en facturas con descuento global.",
              );
              return;
            }
            if (!await ShiftGuard.ensureShiftReady(context)) return;
            if (!context.mounted) return;
            final trackingError = SaleTrackingPolicy.validateDocument(
              selectedItems,
            );
            if (trackingError != null) {
              await DialogManager.showErrorDialog(context, trackingError);
              return;
            }

            final total = selectedItems.fold<int>(
              0,
              (previousValue, element) => previousValue + element.total,
            );

            final totalCost = selectedItems.fold<int>(
              0,
              (previousValue, element) => previousValue + element.lineCost,
            );

            final userInfo = UserInfo(id: user.id, name: user.username);

            final createDevolution = CreateDevolution(
              branchId: invoice.branchId,
              clientId: invoice.clientId,
              clientInfo: invoice.clientInfo,
              originalInvoiceId: invoice.id,
              originalInvoiceDocNumber: invoice.docNumber,
              returnedItems: selectedItems,
              description: description,
              totalCost: totalCost,
              total: total,
              createdBy: userInfo,
              shiftId: getIt.isRegistered<ShiftCubit>() ? getIt<ShiftCubit>().activeShiftId : null,
            );

            final res = await showConfirmationDevolutionModal(context, createDevolution);

            if (res != true) return;

            writeCubit.createNewDevolution(createDevolution);
          },
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.invoice,
    required this.selectedItems,
    required this.description,
  });

  final InvoiceInDb invoice;
  final List<SaleItem> selectedItems;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HeaderSection(
                invoice: invoice,
                description: description,
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _ContentSection(items: selectedItems),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
