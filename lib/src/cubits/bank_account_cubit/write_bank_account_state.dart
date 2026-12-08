part of 'write_bank_account_cubit.dart';

sealed class WriteBankAccountState {}

final class WriteBankAccountInitial extends WriteBankAccountState {}

final class WriteBankAccountInProgress extends WriteBankAccountState {}

final class BankAccountCreated extends WriteBankAccountState {
  final BankAccountModel bankAccount;

  BankAccountCreated(this.bankAccount);
}

final class BankAccountUpdated extends WriteBankAccountState {
  final BankAccountModel bankAccount;

  BankAccountUpdated(this.bankAccount);
}

final class BankAccountDeleted extends WriteBankAccountState {
  final BankAccountModel bankAccount;

  BankAccountDeleted(this.bankAccount);
}

final class BankAccountsPresetApplied extends WriteBankAccountState {
  final List<BankAccountModel> createdAccounts;
  final String countryCode;

  BankAccountsPresetApplied(this.createdAccounts, this.countryCode);
}

final class WriteBankAccountError extends WriteBankAccountState {
  final String error;

  WriteBankAccountError(this.error);
}
