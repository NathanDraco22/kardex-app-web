import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_business/kardex_business.dart';

part 'write_bank_account_state.dart';

class WriteBankAccountCubit extends Cubit<WriteBankAccountState> {
  WriteBankAccountCubit(this._repository) : super(WriteBankAccountInitial());

  final BankAccountsRepository _repository;

  Future<void> create(CreateBankAccount body) async {
    emit(WriteBankAccountInProgress());
    try {
      final created = await _repository.createBankAccount(body);
      emit(BankAccountCreated(created));
      emit(WriteBankAccountInitial());
    } catch (error) {
      emit(WriteBankAccountError(error.toString()));
    }
  }

  Future<void> update(String bankAccountId, UpdateBankAccount body) async {
    emit(WriteBankAccountInProgress());
    try {
      final updated = await _repository.updateBankAccountById(
        bankAccountId,
        body,
      );
      if (updated != null) {
        emit(BankAccountUpdated(updated));
        emit(WriteBankAccountInitial());
      } else {
        emit(WriteBankAccountError('No se encontró la cuenta bancaria.'));
      }
    } catch (error) {
      emit(WriteBankAccountError(error.toString()));
    }
  }

  Future<void> delete(String bankAccountId) async {
    emit(WriteBankAccountInProgress());
    try {
      final deleted = await _repository.deleteBankAccountById(bankAccountId);
      if (deleted != null) {
        emit(BankAccountDeleted(deleted));
        emit(WriteBankAccountInitial());
      } else {
        emit(WriteBankAccountError('No se encontró la cuenta bancaria.'));
      }
    } catch (error) {
      emit(WriteBankAccountError(error.toString()));
    }
  }

  Future<void> applyCountryPreset(String countryCode) async {
    emit(WriteBankAccountInProgress());
    try {
      final normalized = countryCode.trim().toUpperCase();
      final created = await _repository.applyCountryPreset(normalized);
      emit(BankAccountsPresetApplied(created, normalized));
      emit(WriteBankAccountInitial());
    } catch (error) {
      emit(WriteBankAccountError(error.toString()));
    }
  }
}
