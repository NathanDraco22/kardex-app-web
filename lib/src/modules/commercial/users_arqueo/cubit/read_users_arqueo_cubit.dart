import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_business/kardex_business.dart';

part 'read_users_arqueo_state.dart';

/// Carga el arqueo de efectivo de varios usuarios en paralelo para un solo día.
class ReadUsersArqueoCubit extends Cubit<ReadUsersArqueoState> {
  ReadUsersArqueoCubit({
    required this.reportsRepository,
    DateTime? initialDate,
  }) : super(const ReadUsersArqueoInitial()) {
    date = initialDate ?? DateTimeTool.getTodayMidnight();
    date = DateTime(date.year, date.month, date.day);
  }

  final ReportsRepository reportsRepository;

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

      final endDate = date.add(const Duration(days: 1));
      final entries = await Future.wait(
        selectedUsers.map(
          (user) => _loadUser(user, branchId: branchId, endDate: endDate),
        ),
      );

      if (isClosed) return;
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

  Future<void> retryUser(UserInDb user) async {
    if (_isLoading) return;
    if (branchId.isEmpty) return;

    final current = state;
    if (current is! ReadUsersArqueoLoaded) {
      await loadReports(branchId);
      return;
    }

    _isLoading = true;
    try {
      emit(
        ReadUsersArqueoLoaded([
          for (final entry in current.entries)
            if (entry.user.id == user.id) UsersArqueoEntry.loading(user) else entry,
        ]),
      );

      final entry = await _loadUser(
        user,
        branchId: branchId,
        endDate: date.add(const Duration(days: 1)),
      );

      if (isClosed) return;
      final latest = state;
      if (latest is! ReadUsersArqueoLoaded) return;

      // Liberar antes del emit final para que la barra se reconstruya habilitada.
      _isLoading = false;
      emit(
        ReadUsersArqueoLoaded([
          for (final currentEntry in latest.entries)
            if (currentEntry.user.id == user.id) entry else currentEntry,
        ]),
      );
    } finally {
      _isLoading = false;
    }
  }

  Future<UsersArqueoEntry> _loadUser(
    UserInDb user, {
    required String branchId,
    required DateTime endDate,
  }) async {
    try {
      final params = TotalsQueryParams()
        ..branchId = branchId
        ..startDate = date
        ..endDate = endDate
        ..userId = user.id;

      final result = await reportsRepository.getTotalResultsByDateRange(params);

      return UsersArqueoEntry.success(
        user: user,
        result: result,
        summary: UserCashArqueoPolicy.summarize(result),
      );
    } catch (error) {
      return UsersArqueoEntry.failure(user: user, error: error.toString());
    }
  }
}
