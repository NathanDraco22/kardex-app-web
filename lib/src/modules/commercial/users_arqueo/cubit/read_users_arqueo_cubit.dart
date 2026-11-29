import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_business/kardex_business.dart';

part 'read_users_arqueo_state.dart';

/// Carga el arqueo consolidado de varios usuarios en una sola llamada.
class ReadUsersArqueoCubit extends Cubit<ReadUsersArqueoState> {
  ReadUsersArqueoCubit({
    required this.compositeRepository,
    DateTime? initialDate,
  }) : super(const ReadUsersArqueoInitial()) {
    date = initialDate ?? DateTimeTool.getTodayMidnight();
    date = DateTime(date.year, date.month, date.day);
  }

  final CompositeRepository compositeRepository;

  List<UserInDb> selectedUsers = [];
  late DateTime date;
  String branchId = '';
  bool _isLoading = false;

  /// Indica que hay una carga o un reintento en curso.
  bool get isBusy => _isLoading;

  Future<void> loadReports(String branchId) async {
    if (_isLoading) return;

    this.branchId = branchId;

    if (selectedUsers.isEmpty) {
      emit(const ReadUsersArqueoLoaded([]));
      return;
    }

    _isLoading = true;
    try {
      emit(const ReadUsersArqueoLoading());

      final response = await compositeRepository.getUsersCashArqueo(
        branchId: branchId,
        startDate: date,
        endDate: date.add(const Duration(days: 1)),
        userIds: selectedUsers.map((user) => user.id).toList(),
      );

      if (isClosed) return;

      final summaries = {
        for (final summary in response.users) summary.userId: summary,
      };
      final entries = selectedUsers.map((user) {
        final summary = summaries[user.id]?.toSummary() ?? const UserCashArqueoSummary();
        return UsersArqueoEntry.success(user: user, summary: summary);
      }).toList();

      _isLoading = false;
      emit(ReadUsersArqueoLoaded(entries));
    } catch (error) {
      if (isClosed) return;
      _isLoading = false;
      emit(ReadUsersArqueoError(error.toString()));
    } finally {
      _isLoading = false;
    }
  }

  Future<void> setUsers(List<UserInDb> users) async {
    if (_isLoading) return;

    selectedUsers = List<UserInDb>.unmodifiable(users);

    if (selectedUsers.isEmpty) {
      emit(const ReadUsersArqueoLoaded([]));
      return;
    }

    if (branchId.isNotEmpty) {
      await loadReports(branchId);
    }
  }

  Future<void> setDate(DateTime value) async {
    if (_isLoading) return;

    date = DateTime(value.year, value.month, value.day);

    if (selectedUsers.isNotEmpty && branchId.isNotEmpty) {
      await loadReports(branchId);
    }
  }

  void clearSelection() {
    if (_isLoading) return;

    selectedUsers = [];
    emit(const ReadUsersArqueoLoaded([]));
  }

  void clearFilters() {
    if (_isLoading) return;

    selectedUsers = [];
    date = DateTimeTool.getTodayMidnight();
    emit(const ReadUsersArqueoLoaded([]));
  }

  /// Recarga el consolidado completo; el resumen es una sola llamada.
  Future<void> retryUser(UserInDb user) async {
    if (_isLoading) return;
    if (branchId.isEmpty) return;
    if (!selectedUsers.any((selected) => selected.id == user.id)) return;

    await loadReports(branchId);
  }
}
