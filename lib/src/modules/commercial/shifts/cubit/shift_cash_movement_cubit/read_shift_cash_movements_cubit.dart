import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_business/kardex_business.dart';

import 'read_shift_cash_movements_state.dart';

class ReadShiftCashMovementsCubit extends Cubit<ReadShiftCashMovementsState> {
  final ShiftCashMovementsRepository repository;
  final String? shiftId;
  final String? branchId;
  final String? createdBy;
  final int? startDate;
  final int? endDate;

  StreamSubscription<RepoEvent<ShiftCashMovementInDb>>? _repoSub;

  ReadShiftCashMovementsCubit({
    required this.repository,
    this.shiftId,
    this.branchId,
    this.createdBy,
    this.startDate,
    this.endDate,
  }) : super(ReadShiftCashMovementsInitial()) {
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
    return _matchesTarget(item, targetShiftId: shiftId);
  }

  bool _matchesTarget(
    ShiftCashMovementInDb item, {
    required String? targetShiftId,
  }) {
    if (targetShiftId != null && item.shiftId != targetShiftId) {
      return false;
    }
    if (branchId != null && item.branchId != branchId) return false;
    if (createdBy != null && item.createdBy.id != createdBy) return false;
    if (startDate != null &&
        item.createdAt.millisecondsSinceEpoch < startDate!) {
      return false;
    }
    if (endDate != null && item.createdAt.millisecondsSinceEpoch > endDate!) {
      return false;
    }
    return true;
  }

  Future<void> loadMovements({String? overrideShiftId}) async {
    final targetShiftId = overrideShiftId ?? shiftId;
    emit(ReadShiftCashMovementsLoading());
    try {
      final movements = await repository.getAllShiftCashMovements(
        ShiftCashMovementQueryParams(
          shiftId: targetShiftId,
          branchId: branchId,
          createdBy: createdBy,
          startDate: startDate,
          endDate: endDate,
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
