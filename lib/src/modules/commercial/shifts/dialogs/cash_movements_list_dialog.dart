import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/cubits/shift/shift_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/cubit/shift_cash_movement_cubit/read_shift_cash_movements_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/cubit/shift_cash_movement_cubit/read_shift_cash_movements_state.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/cubit/shift_cash_movement_cubit/write_shift_cash_movements_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/cubit/shift_cash_movement_cubit/write_shift_cash_movements_state.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/dialogs/create_cash_movement_dialog.dart';
import 'package:kardex_app_front/src/tools/printers/cash_movement_printer.dart';
import 'package:kardex_app_front/widgets/design_system/app_theme_tokens.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:toastification/toastification.dart';

/// Rango de un solo día usado por el modo por usuario de Movimientos de Caja.
class CashMovementDateRange {
  const CashMovementDateRange({this.startDate, this.endDate});

  final int? startDate;
  final int? endDate;
}

/// Rango completo del día actual: 00:00:00.000 a 23:59:59.999.
CashMovementDateRange todayCashMovementRange({DateTime? now}) {
  final current = now ?? DateTime.now();
  final start = DateTime(current.year, current.month, current.day);
  final end = start.add(const Duration(days: 1)).subtract(const Duration(milliseconds: 1));

  return CashMovementDateRange(
    startDate: start.millisecondsSinceEpoch,
    endDate: end.millisecondsSinceEpoch,
  );
}

/// Resuelve el rango del diálogo.
///
/// En modo turno no se aplican fechas: la consulta sigue filtrando por turno.
/// Sin turno se usa hoy como respaldo y se completa cualquier fecha faltante.
CashMovementDateRange resolveCashMovementDateRange({
  required bool hasShift,
  int? startDate,
  int? endDate,
  DateTime? now,
}) {
  if (hasShift) return const CashMovementDateRange();

  final today = todayCashMovementRange(now: now);
  return CashMovementDateRange(
    startDate: startDate ?? today.startDate,
    endDate: endDate ?? today.endDate,
  );
}

/// Etiqueta del rango mostrada en el encabezado sin turno.
///
/// Devuelve `null` cuando faltan fechas (por ejemplo, en modo turno), `Hoy`
/// cuando coincide con el rango actual y una fecha o rango `dd/MM/yy` en el
/// resto de los casos.
String? cashMovementRangeChipLabel({
  int? startDate,
  int? endDate,
  DateTime? now,
}) {
  if (startDate == null || endDate == null) return null;

  final today = todayCashMovementRange(now: now);
  if (startDate == today.startDate && endDate == today.endDate) {
    return 'Hoy';
  }

  final start = DateTime.fromMillisecondsSinceEpoch(startDate);
  final end = DateTime.fromMillisecondsSinceEpoch(endDate);
  final format = DateFormat('dd/MM/yy');
  final sameDay = start.year == end.year && start.month == end.month && start.day == end.day;

  return sameDay ? format.format(start) : '${format.format(start)} - ${format.format(end)}';
}

/// Chip del rango de Movimientos de Caja en modo sin turno.
class CashMovementRangeChip extends StatelessWidget {
  const CashMovementRangeChip({
    super.key,
    this.startDate,
    this.endDate,
    this.now,
  });

  final int? startDate;
  final int? endDate;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final label = cashMovementRangeChipLabel(
      startDate: startDate,
      endDate: endDate,
      now: now,
    );

    if (label == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppThemeTokens.info.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppThemeTokens.info.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppThemeTokens.info,
        ),
      ),
    );
  }
}

/// Muestra el visualizador y gestor de movimientos de caja.
///
/// Con [shift] opera en modo turno; sin turno requiere [branchId] y consulta
/// los movimientos de la sucursal, el usuario y el rango de fechas. La lista
/// incluye movimientos con y sin turno; la anulación se decide por cada
/// `shiftId`.
Future<bool?> showCashMovementsListDialog(
  BuildContext context, {
  ShiftInDb? shift,
  String? branchId,
  String? createdBy,
  int? startDate,
  int? endDate,
}) {
  if (shift == null && branchId == null) {
    throw ArgumentError(
      'showCashMovementsListDialog requires shift or branchId',
    );
  }
  final targetBranchId = shift?.branchId ?? branchId!;
  final range = resolveCashMovementDateRange(
    hasShift: shift != null,
    startDate: startDate,
    endDate: endDate,
  );

  return showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ReadShiftCashMovementsCubit(
            repository: ctx.read<ShiftCashMovementsRepository>(),
            shiftId: shift?.id,
            branchId: shift == null ? targetBranchId : null,
            createdBy: createdBy,
            startDate: range.startDate,
            endDate: range.endDate,
          )..loadMovements(),
        ),
        BlocProvider(
          create: (_) => WriteShiftCashMovementsCubit(
            repository: ctx.read<ShiftCashMovementsRepository>(),
          ),
        ),
      ],
      child: CashMovementsListDialog(
        shift: shift,
        branchId: targetBranchId,
        createdBy: createdBy,
        startDate: range.startDate,
        endDate: range.endDate,
      ),
    ),
  );
}

/// Abre los Movimientos de Caja de la sucursal actual.
///
/// Por defecto, `Admin` y `root` ven los movimientos de todos los usuarios de
/// la sucursal; el resto se limita a sus propios movimientos. Cuando
/// [onlyCurrentUser] es `true` (por ejemplo, desde el Terminal de Venta),
/// siempre se filtran únicamente los movimientos del usuario autenticado.
/// La lista incluye movimientos con y sin turno.
Future<bool?> showUserCashMovements(
  BuildContext context, {
  bool onlyCurrentUser = false,
}) {
  final authCubit = getIt<AuthCubit>();
  final user = authCubit.user;
  if (onlyCurrentUser && user == null) {
    return Future.value(null);
  }
  final canSeeAll = !onlyCurrentUser &&
      user != null &&
      (user.id == 'root' || user.userRole.name == 'Admin');
  final range = todayCashMovementRange();

  return showCashMovementsListDialog(
    context,
    branchId: authCubit.currentBranchId,
    createdBy: canSeeAll ? null : user?.id,
    startDate: range.startDate,
    endDate: range.endDate,
  );
}

class CashMovementsListDialog extends StatefulWidget {
  final ShiftInDb? shift;
  final String branchId;
  final String? createdBy;
  final int? startDate;
  final int? endDate;

  const CashMovementsListDialog({
    super.key,
    this.shift,
    required this.branchId,
    this.createdBy,
    this.startDate,
    this.endDate,
  });

  @override
  State<CashMovementsListDialog> createState() => _CashMovementsListDialogState();
}

class _CashMovementsListDialogState extends State<CashMovementsListDialog> {
  final _dateFormat = DateFormat('dd/MM/yyyy hh:mm a');
  final Map<String, ShiftInDb> _shifts = {};
  final Set<String> _requestedShiftIds = {};
  bool _hasModified = false;
  bool _isProcessing = false;

  void _loadMovements() {
    if (!mounted) return;
    context.read<ReadShiftCashMovementsCubit>().loadMovements();
  }

  Future<void> _syncActiveShiftIfNeeded() async {
    final shift = widget.shift;
    if (shift == null || !getIt.isRegistered<ShiftCubit>()) return;
    final shiftCubit = getIt<ShiftCubit>();
    if (shiftCubit.currentShift?.id == shift.id) {
      await shiftCubit.loadActiveShift();
    }
  }

  ShiftInDb? get _currentShiftContext {
    final shift = widget.shift;
    if (shift == null) return null;
    if (getIt.isRegistered<ShiftCubit>()) {
      final active = getIt<ShiftCubit>().currentShift;
      if (active != null && active.id == shift.id) {
        return active;
      }
    }
    return shift;
  }

  ShiftInDb? _shiftForMovement(ShiftCashMovementInDb movement) {
    final shiftId = movement.shiftId;
    if (!CashMovementPolicy.hasShift(shiftId)) return null;
    if (widget.shift?.id == shiftId) return widget.shift;
    return _shifts[shiftId];
  }

  Future<ShiftInDb?> _ensureShift(String? shiftId) async {
    if (!CashMovementPolicy.hasShift(shiftId)) return null;
    final id = shiftId!;
    if (widget.shift?.id == id) return widget.shift;

    final cached = _shifts[id];
    if (cached != null) return cached;
    if (!_requestedShiftIds.add(id)) return null;

    try {
      final shift = await context.read<ShiftsRepository>().getShiftById(id);
      if (!mounted) return null;
      if (shift != null) {
        setState(() => _shifts[id] = shift);
      }
      return shift;
    } catch (_) {
      _requestedShiftIds.remove(id);
      return null;
    }
  }

  Future<void> _resolveShiftsFor(
    List<ShiftCashMovementInDb> movements,
  ) async {
    final ids = movements
        .map((movement) => movement.shiftId)
        .whereType<String>()
        .where(CashMovementPolicy.hasShift)
        .where((id) => widget.shift?.id != id)
        .toSet();
    await Future.wait(ids.map(_ensureShift));
  }

  bool _canDeleteMovement(ShiftCashMovementInDb movement) {
    if (_isProcessing) return false;

    final hasShift = CashMovementPolicy.hasShift(movement.shiftId);
    final shiftForMovement = _shiftForMovement(movement);
    if (hasShift && shiftForMovement == null) return false;

    final shiftInCurrentBranch = widget.shift == null || widget.shift!.branchId == getIt<AuthCubit>().currentBranchId;
    final isMovementShiftOpen = shiftForMovement?.status == ShiftStatus.open;

    final user = getIt<AuthCubit>().user;
    final decision = const CashMovementPolicy().deletionDecision(
      authUserId: user?.id,
      authUserRole: user?.userRole.name,
      createdById: movement.createdBy.id,
      shiftId: movement.shiftId,
      isShiftOpen: hasShift && isMovementShiftOpen && shiftInCurrentBranch,
    );
    return decision.allowed;
  }

  Future<void> _confirmDeleteMovement(ShiftCashMovementInDb movement) async {
    final isIn = movement.type == CashMovementType.inMovement;
    final color = isIn ? AppThemeTokens.success : AppThemeTokens.danger;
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
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppThemeTokens.danger.withValues(alpha: 0.08),
                  borderRadius: AppThemeTokens.borderRadiusSm,
                  border: Border.all(
                    color: AppThemeTokens.danger.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: AppThemeTokens.danger,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hasShift
                            ? (movement.expenseId != null
                                  ? 'Esta acción revertirá el impacto en caja del turno y también eliminará el gasto operativo vinculado.'
                                  : 'Esta acción revertirá automáticamente el impacto en el efectivo esperado del turno.')
                            : (movement.expenseId != null
                                  ? 'Esta acción anulará el movimiento y eliminará el gasto operativo vinculado.'
                                  : 'Esta acción anulará el movimiento de caja.'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppThemeTokens.danger,
                          fontWeight: FontWeight.w500,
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
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppThemeTokens.danger,
            ),
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text('Sí, Anular Movimiento'),
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isProcessing = true);
    final writeCubit = context.read<WriteShiftCashMovementsCubit>();
    final deleted = await writeCubit.deleteMovement(movement.id);

    if (!mounted) return;
    setState(() => _isProcessing = false);

    final writeState = writeCubit.state;
    if (deleted == null && writeState is WriteShiftCashMovementsError) {
      toastification.show(
        context: context,
        title: const Text('No fue posible anular'),
        description: Text(writeState.message),
        type: ToastificationType.error,
        autoCloseDuration: const Duration(seconds: 4),
      );
      return;
    }

    _hasModified = true;
    toastification.show(
      context: context,
      title: const Text('Movimiento anulado'),
      description: Text(
        hasShift ? 'El saldo del turno fue actualizado.' : 'El movimiento de caja fue anulado.',
      ),
      type: ToastificationType.info,
      autoCloseDuration: const Duration(seconds: 3),
    );
    await _syncActiveShiftIfNeeded();
    _loadMovements();
  }

  Future<void> _openCreateDialog() async {
    final created = await showCreateCashMovementDialog(
      context,
      shift: _currentShiftContext,
      branchId: widget.branchId,
    );
    if (created != null && mounted) {
      _hasModified = true;
      await _syncActiveShiftIfNeeded();
      _loadMovements();
    }
  }

  Future<void> _printMovement(ShiftCashMovementInDb movement) async {
    final branch = getIt<AuthCubit>().currentBranch;
    if (branch == null) return;
    final shift = await _ensureShift(movement.shiftId);
    if (!mounted) return;
    await printCashMovementTicket(
      movement,
      branch,
      shiftDocNumber: shift?.docNumber ?? _currentShiftContext?.docNumber,
    );
  }

  Widget _sectionLabel(String label, int count) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
            decoration: BoxDecoration(
              color: AppThemeTokens.surfaceLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppThemeTokens.borderLight),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppThemeTokens.neutral,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authCubit = getIt<AuthCubit>();
    final shift = widget.shift;
    final isStandalone = shift == null;
    final isOpen = shift?.status == ShiftStatus.open;

    return PopScope(
      canPop: !_isProcessing,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: AppThemeTokens.borderRadiusLg),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820, maxHeight: 680),
          child: BlocBuilder<AuthCubit, AuthState>(
            bloc: authCubit,
            builder: (context, _) {
              final isShiftInCurrentBranch = isStandalone || shift.branchId == authCubit.currentBranchId;
              final currentBranchName = authCubit.currentBranch?.name ?? authCubit.currentBranchId;
              final shiftBranchName = shift == null
                  ? currentBranchName
                  : (shift.branchName.isNotEmpty ? shift.branchName : shift.branchId);

              return Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 18,
                    ),
                    decoration: const BoxDecoration(
                      color: AppThemeTokens.cardBg,
                      border: Border(
                        bottom: BorderSide(color: AppThemeTokens.borderLight),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppThemeTokens.indigo.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.swap_vert_rounded,
                            color: AppThemeTokens.indigo,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      isStandalone
                                          ? 'Movimientos de Caja'
                                          : 'Movimientos del Turno #${shift.docNumber}',
                                      style: theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (!isStandalone) ...[
                                    const SizedBox(width: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: (isOpen ? AppThemeTokens.success : AppThemeTokens.neutral).withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: (isOpen ? AppThemeTokens.success : AppThemeTokens.neutral).withValues(
                                            alpha: 0.4,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        isOpen ? 'ABIERTO' : 'CERRADO',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: isOpen ? AppThemeTokens.success : AppThemeTokens.neutral,
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (isStandalone) ...[
                                    const SizedBox(width: 10),
                                    CashMovementRangeChip(
                                      startDate: widget.startDate,
                                      endDate: widget.endDate,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isStandalone
                                    ? 'Entradas y salidas de caja de "$currentBranchName" (con y sin turno)'
                                    : 'Historial de entradas y salidas libres registradas bajo este turno',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppThemeTokens.neutral,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh_rounded),
                          tooltip: 'Refrescar movimientos',
                          onPressed: _isProcessing ? null : _loadMovements,
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          tooltip: 'Cerrar',
                          onPressed: _isProcessing ? null : () => Navigator.of(context).pop(_hasModified),
                        ),
                      ],
                    ),
                  ),

                  if (!isStandalone && !isShiftInCurrentBranch)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      color: AppThemeTokens.warning.withValues(alpha: 0.15),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 18,
                            color: Colors.amber.shade900,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Este turno pertenece a "$shiftBranchName". Estás en "$currentBranchName". Cambia de sucursal para registrar o anular movimientos.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.amber.shade900,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () {
                              authCubit.changeBranch(widget.branchId);
                              Navigator.of(context).pop(_hasModified);
                            },
                            child: const Text('Cambiar'),
                          ),
                        ],
                      ),
                    ),

                  // Body Content
                  Expanded(
                    child: BlocListener<ReadShiftCashMovementsCubit, ReadShiftCashMovementsState>(
                      listenWhen: (previous, current) => current is ReadShiftCashMovementsLoaded,
                      listener: (context, state) {
                        if (state is ReadShiftCashMovementsLoaded) {
                          unawaited(_resolveShiftsFor(state.movements));
                        }
                      },
                      child: BlocBuilder<ReadShiftCashMovementsCubit, ReadShiftCashMovementsState>(
                        builder: (context, state) {
                          var movements = <ShiftCashMovementInDb>[];
                          var isLoading = false;
                          String? errorMessage;

                          if (state is ReadShiftCashMovementsLoading || state is ReadShiftCashMovementsInitial) {
                            isLoading = true;
                          } else if (state is ReadShiftCashMovementsError) {
                            errorMessage = state.message;
                          } else if (state is ReadShiftCashMovementsLoaded) {
                            movements = state.movements.where((m) => !m.isDeleted).toList();
                          }

                          final regularMovements =
                              CashMovementPolicy.regularMovements(movements);
                          final totalInCents = regularMovements
                              .where((m) => m.type == CashMovementType.inMovement)
                              .fold<int>(0, (sum, m) => sum + m.amount);
                          final totalOutCents = regularMovements
                              .where((m) => m.type == CashMovementType.outMovement)
                              .fold<int>(0, (sum, m) => sum + m.amount);
                          final initialBalanceCents =
                              CashMovementPolicy.openingBalanceTotal(movements);
                          final openingMovements =
                              CashMovementPolicy.openingBalanceMovements(movements);
                          final netCents =
                              initialBalanceCents + totalInCents - totalOutCents;
                          final netPrefix = netCents > 0 ? '+' : (netCents < 0 ? '-' : '');

                          return Column(
                            children: [
                              // Metric Bar
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    final cards = [
                                      _MetricCard(
                                        label: 'Saldo inicial',
                                        amount: '+${NumberFormatter.convertToMoneyLike(initialBalanceCents)}',
                                        icon: Icons.savings_rounded,
                                        color: AppThemeTokens.info,
                                        bgColor: AppThemeTokens.info.withValues(alpha: 0.08),
                                      ),
                                      _MetricCard(
                                        label: 'Total Entradas',
                                        amount: '+${NumberFormatter.convertToMoneyLike(totalInCents)}',
                                        icon: Icons.arrow_downward_rounded,
                                        color: AppThemeTokens.success,
                                        bgColor: AppThemeTokens.success.withValues(alpha: 0.08),
                                      ),
                                      _MetricCard(
                                        label: 'Total Salidas / Retiros',
                                        amount: '-${NumberFormatter.convertToMoneyLike(totalOutCents)}',
                                        icon: Icons.arrow_upward_rounded,
                                        color: AppThemeTokens.danger,
                                        bgColor: AppThemeTokens.danger.withValues(alpha: 0.08),
                                      ),
                                      _MetricCard(
                                        label: 'Impacto Neto en Caja',
                                        amount: '$netPrefix${NumberFormatter.convertToMoneyLike(netCents.abs())}',
                                        icon: Icons.account_balance_wallet_outlined,
                                        color: netCents >= 0 ? AppThemeTokens.indigo : AppThemeTokens.danger,
                                        bgColor: AppThemeTokens.surfaceLight,
                                      ),
                                    ];

                                    if (constraints.maxWidth < 620) {
                                      return Column(
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(child: cards[0]),
                                              const SizedBox(width: 8),
                                              Expanded(child: cards[1]),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Expanded(child: cards[2]),
                                              const SizedBox(width: 8),
                                              Expanded(child: cards[3]),
                                            ],
                                          ),
                                        ],
                                      );
                                    }

                                    return Row(
                                      children: [
                                        Expanded(child: cards[0]),
                                        const SizedBox(width: 8),
                                        Expanded(child: cards[1]),
                                        const SizedBox(width: 8),
                                        Expanded(child: cards[2]),
                                        const SizedBox(width: 8),
                                        Expanded(child: cards[3]),
                                      ],
                                    );
                                  },
                                ),
                              ),
                              const Divider(height: 1),

                              // Movements List / States
                              Expanded(
                                child: isLoading && movements.isEmpty
                                    ? const Center(
                                        child: CircularProgressIndicator(),
                                      )
                                    : errorMessage != null
                                    ? Center(
                                        child: Padding(
                                          padding: const EdgeInsets.all(24),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.error_outline_rounded,
                                                size: 40,
                                                color: AppThemeTokens.danger,
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                'Error al cargar movimientos: $errorMessage',
                                                textAlign: TextAlign.center,
                                              ),
                                              const SizedBox(height: 12),
                                              OutlinedButton.icon(
                                                onPressed: _loadMovements,
                                                icon: const Icon(
                                                  Icons.refresh_rounded,
                                                  size: 18,
                                                ),
                                                label: const Text('Reintentar'),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                    : movements.isEmpty
                                    ? Center(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.inbox_outlined,
                                              size: 48,
                                              color: AppThemeTokens.neutral.withValues(alpha: 0.5),
                                            ),
                                            const SizedBox(height: 12),
                                            Text(
                                              'No hay movimientos registrados',
                                              style: theme.textTheme.titleMedium?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: AppThemeTokens.neutral,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              isStandalone || isOpen
                                                  ? 'Registra una entrada o salida libre con el botón inferior.'
                                                  : 'Este turno no tuvo movimientos libres.',
                                              style: theme.textTheme.bodySmall?.copyWith(
                                                color: AppThemeTokens.neutral,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    : ListView(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        children: [
                                          if (openingMovements.isNotEmpty) ...[
                                            _sectionLabel(
                                              'Saldo Inicial',
                                              openingMovements.length,
                                            ),
                                            for (final movement in openingMovements) ...[
                                              _MovementTile(
                                                movement: movement,
                                                canDelete: _canDeleteMovement(movement),
                                                formattedTime: _dateFormat.format(movement.createdAt),
                                                onPrint: () => _printMovement(movement),
                                                onDelete: () => _confirmDeleteMovement(movement),
                                              ),
                                              const SizedBox(height: 8),
                                            ],
                                            const SizedBox(height: 4),
                                          ],
                                          if (regularMovements.isNotEmpty) ...[
                                            _sectionLabel(
                                              'Movimientos de caja',
                                              regularMovements.length,
                                            ),
                                            for (final movement in regularMovements) ...[
                                              _MovementTile(
                                                movement: movement,
                                                canDelete: _canDeleteMovement(movement),
                                                formattedTime: _dateFormat.format(movement.createdAt),
                                                onPrint: () => _printMovement(movement),
                                                onDelete: () => _confirmDeleteMovement(movement),
                                              ),
                                              const SizedBox(height: 8),
                                            ],
                                          ],
                                        ],
                                      ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),

                  const Divider(height: 1),

                  // Footer Actions
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                    color: AppThemeTokens.cardBg,
                    child: Row(
                      children: [
                        if (!isStandalone && !isOpen)
                          const Row(
                            children: [
                              Icon(
                                Icons.lock_outline_rounded,
                                size: 16,
                                color: AppThemeTokens.neutral,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Turno cerrado: movimientos de solo lectura.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppThemeTokens.neutral,
                                ),
                              ),
                            ],
                          ),
                        const Spacer(),
                        TextButton(
                          onPressed: _isProcessing ? null : () => Navigator.of(context).pop(_hasModified),
                          child: const Text('Cerrar'),
                        ),
                        if (isStandalone || isOpen) ...[
                          const SizedBox(width: 12),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: AppThemeTokens.borderRadiusSm,
                              ),
                            ),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Nuevo Movimiento'),
                            onPressed: (_isProcessing || (!isStandalone && !isShiftInCurrentBranch))
                                ? null
                                : _openCreateDialog,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String amount;
  final IconData icon;
  final Color color;
  final Color bgColor;

  const _MetricCard({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppThemeTokens.borderRadiusMd,
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppThemeTokens.neutral,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  amount,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MovementTile extends StatelessWidget {
  final ShiftCashMovementInDb movement;
  final bool canDelete;
  final String formattedTime;
  final VoidCallback onPrint;
  final VoidCallback onDelete;

  const _MovementTile({
    required this.movement,
    required this.canDelete,
    required this.formattedTime,
    required this.onPrint,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIn = movement.type == CashMovementType.inMovement;
    final color = isIn ? AppThemeTokens.success : AppThemeTokens.danger;
    final bgColor = color.withValues(alpha: 0.1);
    final hasShift = CashMovementPolicy.hasShift(movement.shiftId);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppThemeTokens.cardBg,
        borderRadius: AppThemeTokens.borderRadiusMd,
        border: Border.all(color: AppThemeTokens.borderLight),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isIn ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        movement.type.display.toUpperCase(),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: hasShift
                            ? AppThemeTokens.indigo.withValues(alpha: 0.1)
                            : AppThemeTokens.neutral.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        hasShift ? 'CON TURNO' : 'SIN TURNO',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: hasShift ? AppThemeTokens.indigo : AppThemeTokens.neutral,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    if (movement.docNumber.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppThemeTokens.surfaceLight,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppThemeTokens.borderLight),
                        ),
                        child: Text(
                          '#${movement.docNumber}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppThemeTokens.neutral,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    if (movement.registerAsExpense)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppThemeTokens.warning.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Gasto • ${movement.expenseCategory ?? 'General'}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.amber.shade900,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  movement.reason,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: AppThemeTokens.neutral,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      formattedTime,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppThemeTokens.neutral,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(
                      Icons.person_outline_rounded,
                      size: 13,
                      color: AppThemeTokens.neutral,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      movement.createdBy.name,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppThemeTokens.neutral,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isIn ? "+" : "-"}${NumberFormatter.convertToMoneyLike(movement.amount)}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Imprimir movimiento',
                    visualDensity: VisualDensity.compact,
                    onPressed: onPrint,
                    icon: const Icon(
                      Icons.print_rounded,
                      color: AppThemeTokens.neutral,
                      size: 20,
                    ),
                  ),
                  if (canDelete)
                    IconButton(
                      tooltip: 'Anular movimiento',
                      visualDensity: VisualDensity.compact,
                      onPressed: onDelete,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppThemeTokens.danger,
                        size: 20,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
