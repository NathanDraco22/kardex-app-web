import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/cubit/read_users_arqueo_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/utils/user_cash_arqueo_print_summary.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/widgets/user_cash_arqueo_card.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/widgets/users_arqueo_filter_bar.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/widgets/users_cash_arqueo_total_card.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/user_cash_arqueo_print_entry.dart';
import 'package:kardex_app_front/src/tools/printers/user_cash_arqueo_printer.dart';
import 'package:kardex_app_front/widgets/design_system/app_theme_tokens.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:toastification/toastification.dart';

/// Arqueo de efectivo de varios usuarios para un solo día.
class UsersArqueoScreen extends StatelessWidget {
  const UsersArqueoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final compositeRepository = context.read<CompositeRepository>();
    final branchId = getIt<AuthCubit>().currentBranchId;

    return BlocProvider(
      create: (context) => ReadUsersArqueoCubit(
        compositeRepository: compositeRepository,
      )..loadReports(branchId),
      child: const _UsersArqueoScaffold(),
    );
  }
}

class _UsersArqueoScaffold extends StatefulWidget {
  const _UsersArqueoScaffold();

  @override
  State<_UsersArqueoScaffold> createState() => _UsersArqueoScaffoldState();
}

class _UsersArqueoScaffoldState extends State<_UsersArqueoScaffold> {
  final Map<String, int?> _countedCashByUserId = {};
  DateTime? _lastDate;

  void _syncDateReset(DateTime date) {
    if (_lastDate != null && _lastDate != date) {
      _countedCashByUserId.clear();
    }
    _lastDate = date;
  }

  Future<TotalsResult?> _resolveResult(
    BuildContext context,
    UsersArqueoEntry entry,
    DateTime date, {
    required String branchId,
  }) async {
    if (entry.result != null) return entry.result;

    final params = TotalsQueryParams()
      ..branchId = branchId
      ..startDate = date
      ..endDate = date.add(const Duration(days: 1))
      ..userId = entry.user.id;

    return context.read<ReportsRepository>().getTotalResultsByDateRange(params);
  }

  Future<void> _printTicket(
    BuildContext context,
    UsersArqueoEntry entry,
    BranchInDb? branch,
    DateTime date,
  ) async {
    if (entry.summary == null) return;

    if (branch == null) {
      _showPrintError(
        context,
        'No hay una sucursal activa para imprimir el arqueo.',
      );
      return;
    }

    TotalsResult? result;
    try {
      result = await _resolveResult(
        context,
        entry,
        date,
        branchId: branch.id,
      );
    } catch (error) {
      if (context.mounted) {
        _showPrintError(
          context,
          'No se pudo consultar el arqueo del usuario: $error',
        );
      }
      return;
    }
    if (result == null || !context.mounted) return;

    final snapshotSummary = buildUserCashArqueoPrintSummary(result);

    final printed = await printUserCashArqueoTicket(
      result: result,
      user: entry.user,
      branch: branch,
      date: date,
      summary: snapshotSummary,
      countedCash: _countedCashByUserId[entry.user.id],
    );

    if (!printed && context.mounted) {
      _showPrintError(context, 'No se pudo enviar el ticket a la impresora.');
    }
  }

  Future<void> _printPdf(
    BuildContext context,
    UsersArqueoEntry entry,
    BranchInDb? branch,
    DateTime date,
  ) async {
    if (entry.summary == null) return;

    if (branch == null) {
      _showPrintError(
        context,
        'No hay una sucursal activa para imprimir el arqueo.',
      );
      return;
    }

    TotalsResult? result;
    try {
      result = await _resolveResult(
        context,
        entry,
        date,
        branchId: branch.id,
      );
    } catch (error) {
      if (context.mounted) {
        _showPrintError(
          context,
          'No se pudo consultar el arqueo del usuario: $error',
        );
      }
      return;
    }
    if (result == null || !context.mounted) return;

    final snapshotSummary = buildUserCashArqueoPrintSummary(result);

    await printUserCashArqueoPdf(
      result: result,
      user: entry.user,
      branch: branch,
      date: date,
      summary: snapshotSummary,
      countedCash: _countedCashByUserId[entry.user.id],
    );
  }

  Future<void> _printTotalTicket(
    BuildContext context,
    List<UserCashArqueoPrintEntry> entries,
    UserCashArqueoSummary totalSummary,
    BranchInDb? branch,
    DateTime date,
    int errorCount,
  ) async {
    if (branch == null) {
      _showPrintError(
        context,
        'No hay una sucursal activa para imprimir el arqueo.',
      );
      return;
    }

    final printed = await printUsersCashArqueoTicket(
      entries: entries,
      totalSummary: totalSummary,
      branch: branch,
      date: date,
      errorCount: errorCount,
    );

    if (!printed && context.mounted) {
      _showPrintError(context, 'No se pudo enviar el ticket a la impresora.');
    }
  }

  Future<void> _printTotalPdf(
    BuildContext context,
    List<UserCashArqueoPrintEntry> entries,
    UserCashArqueoSummary totalSummary,
    BranchInDb? branch,
    DateTime date,
    int errorCount,
  ) async {
    if (branch == null) {
      _showPrintError(
        context,
        'No hay una sucursal activa para imprimir el arqueo.',
      );
      return;
    }

    await printUsersCashArqueoPdf(
      entries: entries,
      totalSummary: totalSummary,
      branch: branch,
      date: date,
      errorCount: errorCount,
    );
  }

  void _showPrintError(BuildContext context, String message) {
    toastification.show(
      context: context,
      title: const Text('No se pudo imprimir'),
      description: Text(message),
      type: ToastificationType.error,
      autoCloseDuration: const Duration(seconds: 4),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Arqueo de Usuarios')),
      body: Padding(
        padding: const EdgeInsets.all(4.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const UsersArqueoFilterBar(),
            const SizedBox(height: 8),
            Expanded(
              child: BlocBuilder<ReadUsersArqueoCubit, ReadUsersArqueoState>(
                builder: (context, state) {
                  if (state is ReadUsersArqueoInitial || state is ReadUsersArqueoLoading) {
                    return const _LoadingView();
                  }

                  if (state is ReadUsersArqueoError) {
                    return _GlobalErrorView(message: state.message);
                  }

                  if (state is ReadUsersArqueoLoaded) {
                    if (state.isEmpty) {
                      return const _EmptyView();
                    }

                    final cubit = context.read<ReadUsersArqueoCubit>();
                    final branch = getIt<AuthCubit>().currentBranch;
                    final date = cubit.date;
                    _syncDateReset(date);
                    final totalSummary = state.totalSummary;
                    final printEntries = state.successfulEntries
                        .map(
                          (entry) => UserCashArqueoPrintEntry(
                            user: entry.user,
                            summary: entry.summary!,
                            countedCash: _countedCashByUserId[entry.user.id],
                          ),
                        )
                        .toList();
                    return _EntriesList(
                      entries: state.entries,
                      countedCashByUserId: _countedCashByUserId,
                      onCountedCashChanged: (userId, value) {
                        setState(() {
                          _countedCashByUserId[userId] = value;
                        });
                      },
                      totalSummary: totalSummary,
                      successCount: state.successCount,
                      errorCount: state.errorCount,
                      loadingCount: state.loadingCount,
                      onRetry: (entry) => cubit.retryUser(entry.user),
                      onPrintTicket: (entry) => _printTicket(context, entry, branch, date),
                      onPrintPdf: (entry) => _printPdf(context, entry, branch, date),
                      onPrintTotalTicket: totalSummary == null || branch == null
                          ? null
                          : () => _printTotalTicket(
                              context,
                              printEntries,
                              totalSummary,
                              branch,
                              date,
                              state.errorCount,
                            ),
                      onPrintTotalPdf: totalSummary == null || branch == null
                          ? null
                          : () => _printTotalPdf(
                              context,
                              printEntries,
                              totalSummary,
                              branch,
                              date,
                              state.errorCount,
                            ),
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EntriesList extends StatelessWidget {
  const _EntriesList({
    required this.entries,
    required this.countedCashByUserId,
    required this.onCountedCashChanged,
    required this.totalSummary,
    required this.successCount,
    required this.errorCount,
    required this.loadingCount,
    required this.onRetry,
    required this.onPrintTicket,
    required this.onPrintPdf,
    this.onPrintTotalTicket,
    this.onPrintTotalPdf,
  });

  final List<UsersArqueoEntry> entries;
  final Map<String, int?> countedCashByUserId;
  final void Function(String userId, int? value) onCountedCashChanged;
  final UserCashArqueoSummary? totalSummary;
  final int successCount;
  final int errorCount;
  final int loadingCount;
  final ValueChanged<UsersArqueoEntry> onRetry;
  final Future<void> Function(UsersArqueoEntry) onPrintTicket;
  final Future<void> Function(UsersArqueoEntry) onPrintPdf;
  final Future<void> Function()? onPrintTotalTicket;
  final Future<void> Function()? onPrintTotalPdf;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth > 720 ? 24.0 : 12.0;
        final hasTotal = totalSummary != null;
        final itemCount = entries.length + (hasTotal ? 1 : 0);

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                10,
                horizontalPadding,
                32,
              ),
              itemCount: itemCount,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (hasTotal && index == 0) {
                  return UsersCashArqueoTotalCard(
                    summary: totalSummary!,
                    successCount: successCount,
                    errorCount: errorCount,
                    loadingCount: loadingCount,
                    onPrintTicket: onPrintTotalTicket,
                    onPrintPdf: onPrintTotalPdf,
                  );
                }

                final entry = entries[hasTotal ? index - 1 : index];
                final canPrint = entry.summary != null;

                return UserCashArqueoCard(
                  key: ValueKey(entry.user.id),
                  entry: entry,
                  countedCash: countedCashByUserId[entry.user.id],
                  onCountedCashChanged: (value) =>
                      onCountedCashChanged(entry.user.id, value),
                  onRetry: () => onRetry(entry),
                  onPrintTicket: canPrint ? () => onPrintTicket(entry) : null,
                  onPrintPdf: canPrint ? () => onPrintPdf(entry) : null,
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(
            'Calculando arqueos...',
            style: TextStyle(color: AppThemeTokens.neutral, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppThemeTokens.info.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.groups_2_outlined,
                  size: 42,
                  color: AppThemeTokens.info,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Selecciona uno o más usuarios para ver su arqueo',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Elige una fecha y consulta el efectivo neto, '
                'las entradas y las salidas de caja de cada usuario.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppThemeTokens.neutral,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlobalErrorView extends StatelessWidget {
  const _GlobalErrorView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ReadUsersArqueoCubit>();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 44,
                color: AppThemeTokens.danger,
              ),
              const SizedBox(height: 16),
              const Text(
                'No se pudieron cargar los arqueos',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppThemeTokens.neutral,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  final branchId = getIt<AuthCubit>().currentBranchId;
                  cubit.loadReports(branchId);
                },
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
