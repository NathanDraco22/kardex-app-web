part of 'read_bank_account_cubit.dart';

sealed class ReadBankAccountState {}

final class ReadBankAccountInitial extends ReadBankAccountState {}

final class ReadBankAccountLoading extends ReadBankAccountState {}

final class ReadBankAccountSuccess extends ReadBankAccountState {
  final List<BankAccountModel> bankAccounts;
  final String? refreshError;

  ReadBankAccountSuccess(this.bankAccounts, {this.refreshError});

  List<BankAccountModel> get activeAccounts =>
      bankAccounts.where((a) => a.isActive && !a.isDeleted).toList(growable: false);

  ReadBankAccountSuccess copyWith({
    List<BankAccountModel>? bankAccounts,
    String? refreshError,
  }) {
    return ReadBankAccountSuccess(
      bankAccounts ?? this.bankAccounts,
      refreshError: refreshError,
    );
  }
}

final class ReadBankAccountError extends ReadBankAccountState {
  final String message;

  ReadBankAccountError(this.message);
}
