import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_business/kardex_business.dart';

import 'read_shift_cash_movements_state.dart';

class ReadShiftCashMovementsCubit extends Cubit<ReadShiftCashMovementsState> {
  final ShiftCashMovementsRepository repository;
  String? _shiftId;
  String? _branchId;
  String? _createdBy;
  CashMovementType? _type;
  int? _startDate;
  int? _endDate;
  int _limit = 100;

  String? get shiftId => _shiftId;
  String? get branchId => _branchId;
  String? get createdBy => _createdBy;
  CashMovementType? get type => _type;
  int? get startDate => _startDate;
  int? get endDate => _endDate;
  int get limit => _limit;

  StreamSubscription<RepoEvent<ShiftCashMovementInDb>>? _repoSub;

  ReadShiftCashMovementsCubit({
    required this.repository,
    String? shiftId,
    String? branchId,
    String? createdBy,
    CashMovementType? type,
    int? startDate,
    int? endDate,
    int limit = 100,
  }) : super(ReadShiftCashMovementsInitial()) {
    _shiftId = shiftId;
    _branchId = branchId;
    _createdBy = createdBy;
    _type = type;
    _startDate = startDate;
    _endDate = endDate;
    _limit = limit;
    _repoSub = repository.eventStream.listen((event) {
      if (state is! ReadShiftCashMovementsLoaded) return;
      final list = List<ShiftCashMovementInDb>.from(
        (state as ReadShiftCashMovementsLoaded).movements,
      );

      switch (event) {
        case RepoItemCreated<ShiftCashMovementInDb>(:final item):
          if (!_matchesFilters(item)) return;
          if (!list.any((m) => m.id == item.id)) {
            list.insert(0, item);
            emit(ReadShiftCashMovementsLoaded(list));
          }
        case RepoItemDeleted<ShiftCashMovementInDb>(:final item):
          list.removeWhere((m) => m.id == item.id);
          emit(ReadShiftCashMovementsLoaded(list));
        case RepoItemUpdated<ShiftCashMovementInDb>(:final item):
          if (!list.any((m) => m.id == item.id)) return;
          if (!_matchesFilters(item)) {
            list.removeWhere((m) => m.id == item.id);
          } else {
            final index = list.indexWhere((m) => m.id == item.id);
            list[index] = item;
          }
          emit(ReadShiftCashMovementsLoaded(list));
      }
    });
  }

  bool _matchesFilters(ShiftCashMovementInDb item) {
    return _matchesTarget(item, targetShiftId: _shiftId);
  }

  bool _matchesTarget(
    ShiftCashMovementInDb item, {
    required String? targetShiftId,
  }) {
    if (targetShiftId != null && item.shiftId != targetShiftId) {
      return false;
    }
    if (_branchId != null && item.branchId != _branchId) return false;
    if (_createdBy != null && item.createdBy.id != _createdBy) return false;
    if (_type != null && item.type != _type) return false;
    if (_startDate != null &&
        item.createdAt.millisecondsSinceEpoch < _startDate!) {
      return false;
    }
    if (_endDate != null && item.createdAt.millisecondsSinceEpoch > _endDate!) {
      return false;
    }
    return true;
  }

  /// Actualiza los filtros activos y recarga los movimientos desde el repositorio.
  Future<void> updateFilters({
    String? shiftId,
    bool clearShiftId = false,
    String? branchId,
    String? createdBy,
    bool clearCreatedBy = false,
    CashMovementType? type,
    bool clearType = false,
    int? startDate,
    bool clearStartDate = false,
    int? endDate,
    bool clearEndDate = false,
    int? limit,
  }) {
    if (clearShiftId) {
      _shiftId = null;
    } else if (shiftId != null) {
      _shiftId = shiftId;
    }
    if (branchId != null) _branchId = branchId;
    if (clearCreatedBy) {
      _createdBy = null;
    } else if (createdBy != null) {
      _createdBy = createdBy;
    }
    if (clearType) {
      _type = null;
    } else if (type != null) {
      _type = type;
    }
    if (clearStartDate) {
      _startDate = null;
    } else if (startDate != null) {
      _startDate = startDate;
    }
    if (clearEndDate) {
      _endDate = null;
    } else if (endDate != null) {
      _endDate = endDate;
    }
    if (limit != null) _limit = limit;

    return loadMovements();
  }

  Future<void> loadMovements({String? overrideShiftId}) async {
    final targetShiftId = overrideShiftId ?? _shiftId;
    emit(ReadShiftCashMovementsLoading());
    try {
      final movements = await repository.getAllShiftCashMovements(
        ShiftCashMovementQueryParams(
          shiftId: targetShiftId,
          branchId: _branchId,
          createdBy: _createdBy,
          type: _type,
          startDate: _startDate,
          endDate: _endDate,
          limit: _limit,
        ),
      );
      if (isClosed) return;
      emit(
        ReadShiftCashMovementsLoaded(
          movements
              .where((item) => _matchesTarget(item, targetShiftId: targetShiftId))
              .toList(),
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(ReadShiftCashMovementsError(e.toString()));
    }
  }

  @override
  Future<void> close() async {
    await _repoSub?.cancel();
    return super.close();
  }
}
