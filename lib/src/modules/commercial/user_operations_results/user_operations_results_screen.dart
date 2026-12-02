import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/cubits/user_reports/read_user_reports_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/user_operations_results/desktop/user_operations_results_desktop.dart';
import 'package:kardex_app_front/src/modules/commercial/user_operations_results/mobile/user_operations_results_mobile.dart';
import 'package:kardex_app_front/src/modules/commercial/user_operations_results/tablet/user_operations_results_tablet.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/user_operations_arqueo_pdf_template.dart';
import 'package:kardex_app_front/src/tools/exports/pdf_export_tool.dart';
import 'package:kardex_app_front/src/tools/extensiones.dart';
import 'package:kardex_app_front/src/tools/printers/user_operations_printer.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:toastification/toastification.dart';

class UserOperationsResultsScreen extends StatelessWidget {
  const UserOperationsResultsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final reportsRepo = context.read<ReportsRepository>();
    final authCubit = getIt<AuthCubit>();
    final currentUser = authCubit.user;

    return BlocProvider(
      create: (context) => ReadUserReportsCubit(
        reportsRepository: reportsRepo,
        initialUser: currentUser,
      )..loadReports(authCubit.currentBranchId),
      child: const _RootScaffold(),
    );
  }
}

class _RootScaffold extends StatefulWidget {
  const _RootScaffold();

  @override
  State<_RootScaffold> createState() => _RootScaffoldState();
}

class _RootScaffoldState extends State<_RootScaffold> {
  int? _countedCash;
  String? _lastFilterSignature;

  void _syncFilterReset(ReadUserReportsCubit cubit) {
    final signature =
        '${cubit.selectedUser?.id ?? 'all'}|${cubit.startDate?.toIso8601String() ?? ''}';
    if (_lastFilterSignature != null && _lastFilterSignature != signature) {
      _countedCash = null;
    }
    _lastFilterSignature = signature;
  }

  Future<void> _openCashCounter(
    BuildContext context,
    ReadUserReportsCubit cubit,
    ReadUserReportsState cubitState,
  ) async {
    final selectedUser = cubit.selectedUser ?? getIt<AuthCubit>().user;
    final userId = selectedUser?.id ?? 'general';
    final userName = selectedUser?.username ?? 'General';
    final date = cubit.startDate ?? DateTime.now();

    final double? expectedCash = cubitState is ReadUserReportsSuccess
        ? UserCashArqueoPolicy.expectedCashFromTotals(cubitState.result) / 100.0
        : null;

    final record = await CashCounterDialog.show(
      context,
      branchId: getIt<AuthCubit>().currentBranchId,
      userId: userId,
      userName: userName,
      date: date,
      expectedCash: expectedCash,
    );

    if (record != null && mounted) {
      setState(() {
        _countedCash = (record.grandTotalCordobas * 100).round();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubitState = context.watch<ReadUserReportsCubit>().state;
    final cubit = context.read<ReadUserReportsCubit>();
    _syncFilterReset(cubit);
    final authState = getIt<AuthCubit>().state;
    final branch = authState is Authenticated ? authState.branch : null;

    final canExport = cubitState is ReadUserReportsSuccess && branch != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Arqueo y Resultados por Usuario"),
        actions: [
          IconButton(
            tooltip: "Contador de Billetes y Monedas",
            icon: const Icon(Icons.calculate_outlined),
            onPressed: () => _openCashCounter(context, cubit, cubitState),
          ),
          IconButton(
            tooltip: "Imprimir Ticket",
            icon: const Icon(Icons.print_rounded),
            onPressed: canExport
                ? () async {
                    final printed = await printUserOperationsTicket(
                      result: cubitState.result,
                      branch: branch,
                      user: cubit.selectedUser,
                      date: cubit.startDate,
                      countedCash: _countedCash,
                    );

                    if (!printed && context.mounted) {
                      toastification.show(
                        context: context,
                        type: ToastificationType.error,
                        style: ToastificationStyle.flatColored,
                        title: const Text('Error de impresión'),
                        description: const Text(
                          'No se pudo enviar el ticket a la impresora.',
                        ),
                        autoCloseDuration: const Duration(seconds: 4),
                      );
                    }
                  }
                : null,
          ),
          IconButton(
            tooltip: "Exportar Arqueo PDF",
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: canExport
                ? () async {
                    final userName = cubit.selectedUser?.username ?? "todos";
                    final dateFormatted = cubit.startDate != null
                        ? DateTimeTool.formatddMMyy(cubit.startDate!)
                        : "hoy";

                    final template = UserOperationsArqueoPdfTemplate(
                      result: cubitState.result,
                      branch: branch,
                      user: cubit.selectedUser,
                      date: cubit.startDate,
                      countedCash: _countedCash,
                    );

                    await PdfExportTool.export(
                      template,
                      fileName: "arqueo_${userName}_$dateFormatted.pdf",
                    );
                  }
                : null,
          ),
        ],
      ),
      body: _Body(
        countedCash: _countedCash,
        onCountedCashChanged: (value) {
          setState(() {
            _countedCash = value;
          });
        },
        onOpenCashCounter: () => _openCashCounter(context, cubit, cubitState),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.countedCash,
    required this.onCountedCashChanged,
    required this.onOpenCashCounter,
  });

  final int? countedCash;
  final ValueChanged<int?> onCountedCashChanged;
  final VoidCallback onOpenCashCounter;

  @override
  Widget build(BuildContext context) {
    if (context.isDesktop()) {
      return UserOperationsResultsDesktop(
        countedCash: countedCash,
        onCountedCashChanged: onCountedCashChanged,
        onOpenCashCounter: onOpenCashCounter,
      );
    }

    if (context.isTablet()) {
      return UserOperationsResultsTablet(
        countedCash: countedCash,
        onCountedCashChanged: onCountedCashChanged,
        onOpenCashCounter: onOpenCashCounter,
      );
    }

    return UserOperationsResultsMobile(
      countedCash: countedCash,
      onCountedCashChanged: onCountedCashChanged,
      onOpenCashCounter: onOpenCashCounter,
    );
  }
}
