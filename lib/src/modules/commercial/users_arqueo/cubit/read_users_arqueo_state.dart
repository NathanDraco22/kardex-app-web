part of 'read_users_arqueo_cubit.dart';

sealed class ReadUsersArqueoState {
  const ReadUsersArqueoState();
}

final class ReadUsersArqueoInitial extends ReadUsersArqueoState {
  const ReadUsersArqueoInitial();
}

final class ReadUsersArqueoLoading extends ReadUsersArqueoState {
  const ReadUsersArqueoLoading();
}

final class ReadUsersArqueoLoaded extends ReadUsersArqueoState {
  const ReadUsersArqueoLoaded(this.entries);

  final List<UsersArqueoEntry> entries;

  bool get isEmpty => entries.isEmpty;

  /// Entradas con arqueo calculado correctamente.
  List<UsersArqueoEntry> get successfulEntries => entries.where((entry) => entry.summary != null).toList();

  int get successCount => successfulEntries.length;

  int get errorCount => entries.where((entry) => entry.hasError).length;

  /// Entradas que están recalculándose en este momento.
  int get loadingCount => entries.where((entry) => entry.isLoading).length;

  /// Consolidado de los usuarios exitosos; `null` si no hay ninguno.
  UserCashArqueoSummary? get totalSummary {
    final successful = successfulEntries;
    if (successful.isEmpty) return null;

    return UserCashArqueoPolicy.aggregate(
      successful.map((entry) => entry.summary!),
    );
  }
}

final class ReadUsersArqueoError extends ReadUsersArqueoState {
  const ReadUsersArqueoError(this.message);

  final String message;
}

/// Resultado del arqueo de un usuario dentro de la carga múltiple.
class UsersArqueoEntry {
  const UsersArqueoEntry._({
    required this.user,
    this.result,
    this.summary,
    this.error,
    this.isLoading = false,
  });

  factory UsersArqueoEntry.success({
    required UserInDb user,
    required TotalsResult result,
    required UserCashArqueoSummary summary,
  }) {
    return UsersArqueoEntry._(
      user: user,
      result: result,
      summary: summary,
    );
  }

  factory UsersArqueoEntry.failure({
    required UserInDb user,
    required String error,
  }) {
    return UsersArqueoEntry._(user: user, error: error);
  }

  factory UsersArqueoEntry.loading(UserInDb user) {
    return UsersArqueoEntry._(user: user, isLoading: true);
  }

  final UserInDb user;
  final TotalsResult? result;
  final UserCashArqueoSummary? summary;
  final String? error;
  final bool isLoading;

  bool get hasError => error != null;
}
