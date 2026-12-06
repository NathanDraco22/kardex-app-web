import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/cubits/shift/shift_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/cash_movements/widgets/cash_movements_filter_bar.dart';
import 'package:kardex_app_front/src/modules/commercial/cash_movements/widgets/cash_movements_list_view.dart';
import 'package:kardex_app_front/src/modules/commercial/cash_movements/widgets/cash_movements_summary_cards.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/cubit/shift_cash_movement_cubit/read_shift_cash_movements_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/cubit/shift_cash_movement_cubit/read_shift_cash_movements_state.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/cubit/shift_cash_movement_cubit/write_shift_cash_movements_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/cubit/shift_cash_movement_cubit/write_shift_cash_movements_state.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/dialogs/create_cash_movement_dialog.dart';
import 'package:kardex_app_front/src/tools/printers/cash_movement_printer.dart';
import 'package:kardex_app_front/widgets/design_system/app_theme_tokens.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toastification/toastification.dart';

/// Pantalla de consulta histórica y gestión de Movimientos de Caja.
class CashMovementsScreen extends StatefulWidget {
  final ReadShiftCashMovementsCubit? readCubit;
  final WriteShiftCashMovementsCubit? writeCubit;

  const CashMovementsScreen({
    super.key,
    this.readCubit,
    this.writeCubit,
  });

  @override
  State<CashMovementsScreen> createState() => _CashMovementsScreenState();
}

class _CashMovementsScreenState extends State<CashMovementsScreen> {
  late final ReadShiftCashMovementsCubit _readCubit;
  late final WriteShiftCashMovementsCubit _writeCubit;
  late final bool _ownsReadCubit;
  late final bool _ownsWriteCubit;

  late DateTime _startDate;
  late DateTime _endDate;
  CashMovementType? _selectedType;
  UserInDb? _selectedUser;

  final Map<String, ShiftInDb> _shifts = {};
  final Set<String> _requestedShiftIds = {};
  bool _isDeleting = false;

  AuthCubit get _authCubit => getIt<AuthCubit>();

  bool get _canFilterByUser {
    final user = _authCubit.user;
    return user != null && (user.id == 'root' || user.userRole.name == 'Admin');
  }

  int _startEpoch(DateTime date) =>
      DateTime(date.year, date.month, date.day).millisecondsSinceEpoch;

  int _endEpoch(DateTime date) => DateTime(date.year, date.month, date.day)
      .add(const Duration(days: 1))
      .subtract(const Duration(milliseconds: 1))
      .millisecondsSinceEpoch;

  @override
  void initState() {
    super.initState();
    final today = DateTimeTool.getTodayMidnight();
    _startDate = today;
    _endDate = today;

    final user = _authCubit.user;
    final initialCreatedBy = _canFilterByUser ? null : user?.id;

    _ownsReadCubit = widget.readCubit == null;
    _readCubit = widget.readCubit ??
        ReadShiftCashMovementsCubit(
          repository: context.read<ShiftCashMovementsRepository>(),
          branchId: _authCubit.currentBranchId,
          createdBy: initialCreatedBy,
          startDate: _startEpoch(_startDate),
          endDate: _endEpoch(_endDate),
          limit: 0,
        );

    _ownsWriteCubit = widget.writeCubit == null;
    _writeCubit = widget.writeCubit ??
        WriteShiftCashMovementsCubit(
          repository: context.read<ShiftCashMovementsRepository>(),
        );

    if (_ownsReadCubit) {
      _readCubit.loadMovements();
    }
  }

  @override
  void dispose() {
    if (_ownsReadCubit) _readCubit.close();
    if (_ownsWriteCubit) _writeCubit.close();
    super.dispose();
  }

  void _reloadWithFilters() {
    final userId = _canFilterByUser ? _selectedUser?.id : _authCubit.user?.id;
    _readCubit.updateFilters(
      branchId: _authCubit.currentBranchId,
      createdBy: userId,
      clearCreatedBy: userId == null,
      type: _selectedType,
      clearType: _selectedType == null,
      startDate: _startEpoch(_startDate),
      endDate: _endEpoch(_endDate),
      limit: 0,
    );
  }

  Future<void> _resolveShiftsFor(List<ShiftCashMovementInDb> movements) async {
    final ids = movements
        .map((m) => m.shiftId)
        .whereType<String>()
        .where(CashMovementPolicy.hasShift)
        .toSet();
    if (ids.isEmpty) return;

    await Future.wait(ids.map(_ensureShift));
  }

  Future<void> _ensureShift(String shiftId) async {
    if (_shifts.containsKey(shiftId) || !_requestedShiftIds.add(shiftId)) {
      return;
    }
    try {
      final shift = await context.read<ShiftsRepository>().getShiftById(shiftId);
      if (!mounted) return;
      if (shift != null) {
        setState(() => _shifts[shiftId] = shift);
      }
    } catch (_) {
      _requestedShiftIds.remove(shiftId);
    }
  }

  bool _canDeleteMovement(ShiftCashMovementInDb movement) {
    if (_isDeleting) return false;

    final hasShift = CashMovementPolicy.hasShift(movement.shiftId);
    final shiftForMovement = hasShift ? _shifts[movement.shiftId] : null;
    if (hasShift && shiftForMovement == null) return false;

    final isShiftOpen = shiftForMovement?.status == ShiftStatus.open;
    final shiftInCurrentBranch =
        shiftForMovement?.branchId == _authCubit.currentBranchId;

    final user = _authCubit.user;
    final decision = const CashMovementPolicy().deletionDecision(
      authUserId: user?.id,
      authUserRole: user?.userRole.name,
      createdById: movement.createdBy.id,
      shiftId: movement.shiftId,
      isShiftOpen: hasShift && isShiftOpen && shiftInCurrentBranch,
    );
    return decision.allowed;
  }

  Future<void> _confirmDeleteMovement(ShiftCashMovementInDb movement) async {
    final isIn = movement.type == CashMovementType.inMovement;
    final accent = isIn ? AppThemeTokens.success : AppThemeTokens.danger;
    final hasShift = CashMovementPolicy.hasShift(movement.shiftId);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppThemeTokens.borderRadiusLg),
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: AppThemeTokens.danger,
              size: 26,
            ),
            SizedBox(width: 10),
            Text('Confirmar Anulación'),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '¿Estás seguro de anular esta ${isIn ? "entrada" : "salida"} de efectivo?',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppThemeTokens.surfaceLight,
                  borderRadius: AppThemeTokens.borderRadiusMd,
                  border: Border.all(color: AppThemeTokens.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#${movement.docNumber} • ${movement.reason}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Monto: ${isIn ? "+" : "-"}${NumberFormatter.convertToMoneyLike(movement.amount)}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                    if (!hasShift)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'Movimiento sin turno asociado.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppThemeTokens.neutral,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppThemeTokens.danger,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Anular'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _isDeleting = true);
    await _writeCubit.deleteMovement(movement.id);
    if (mounted) {
      setState(() => _isDeleting = false);
    }
  }

  Future<void> _printMovement(ShiftCashMovementInDb movement) async {
    try {
      final branch = _authCubit.currentBranch ??
          await context.read<BranchesRepository>().getBranchById(movement.branchId);
      if (branch == null) {
        if (!mounted) return;
        toastification.show(
          context: context,
          type: ToastificationType.warning,
          title: const Text('No se pudo obtener la información de la sucursal'),
          autoCloseDuration: const Duration(seconds: 3),
        );
        return;
      }

      final shift = CashMovementPolicy.hasShift(movement.shiftId)
          ? _shifts[movement.shiftId]
          : null;
      await printCashMovementTicket(
        movement,
        branch,
        shiftDocNumber: shift?.docNumber,
      );
    } catch (e) {
      if (!mounted) return;
      toastification.show(
        context: context,
        type: ToastificationType.error,
        title: const Text('Error al imprimir el comprobante'),
        description: Text(e.toString()),
        autoCloseDuration: const Duration(seconds: 4),
      );
    }
  }

  Future<void> _createMovement() async {
    final useShifts = getIt.isRegistered<AppSettingsCubit>() &&
        getIt<AppSettingsCubit>().policy.useShifts;
    final activeShift =
        useShifts && getIt.isRegistered<ShiftCubit>()
            ? getIt<ShiftCubit>().currentShift
            : null;

    await showCreateCashMovementDialog(
      context,
      shift: activeShift,
      branchId: _authCubit.currentBranchId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ReadShiftCashMovementsCubit>.value(value: _readCubit),
        BlocProvider<WriteShiftCashMovementsCubit>.value(value: _writeCubit),
      ],
      child: BlocListener<WriteShiftCashMovementsCubit, WriteShiftCashMovementsState>(
        listener: (context, state) {
          if (state is ShiftCashMovementDeleted) {
            toastification.show(
              context: context,
              type: ToastificationType.success,
              title: const Text('Movimiento anulado'),
              autoCloseDuration: const Duration(seconds: 3),
            );
          } else if (state is WriteShiftCashMovementsError) {
            toastification.show(
              context: context,
              type: ToastificationType.error,
              title: const Text('No se pudo completar la operación'),
              description: Text(state.message),
              autoCloseDuration: const Duration(seconds: 4),
            );
          }
        },
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Movimientos de Caja'),
          ),
          body: Column(
            children: [
              CashMovementsFilterBar(
                startDate: _startDate,
                endDate: _endDate,
                selectedType: _selectedType,
                selectedUser: _selectedUser,
                canFilterByUser: _canFilterByUser,
                onStartDateChanged: (date) {
                  setState(() {
                    _startDate = date;
                    if (_endDate.isBefore(date)) {
                      _endDate = date;
                    }
                  });
                  _reloadWithFilters();
                },
                onEndDateChanged: (date) {
                  setState(() {
                    _endDate = date;
                    if (_startDate.isAfter(date)) {
                      _startDate = date;
                    }
                  });
                  _reloadWithFilters();
                },
                onTypeChanged: (type) {
                  setState(() => _selectedType = type);
                  _reloadWithFilters();
                },
                onUserChanged: (user) {
                  setState(() => _selectedUser = user);
                  _reloadWithFilters();
                },
                onRefresh: _reloadWithFilters,
                onCreateMovement: _createMovement,
              ),
              Expanded(
                child: BlocConsumer<ReadShiftCashMovementsCubit,
                    ReadShiftCashMovementsState>(
                  listener: (context, state) {
                    if (state is ReadShiftCashMovementsLoaded) {
                      _resolveShiftsFor(state.movements);
                    }
                  },
                  builder: (context, state) {
                    return switch (state) {
                      ReadShiftCashMovementsInitial() ||
                      ReadShiftCashMovementsLoading() =>
                        const Center(child: CircularProgressIndicator()),
                      ReadShiftCashMovementsError(:final message) => Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.error_outline_rounded,
                                  size: 44,
                                  color: AppThemeTokens.danger,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Error al cargar movimientos: $message',
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                FilledButton.icon(
                                  onPressed: _reloadWithFilters,
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: const Text('Reintentar'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ReadShiftCashMovementsLoaded(:final movements) => Column(
                          children: [
                            CashMovementsSummaryCards(movements: movements),
                            Expanded(
                              child: CashMovementsListView(
                                movements: movements,
                                canDeleteMovement: _canDeleteMovement,
                                onPrintMovement: _printMovement,
                                onDeleteMovement: _confirmDeleteMovement,
                              ),
                            ),
                          ],
                        ),
                    };
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
