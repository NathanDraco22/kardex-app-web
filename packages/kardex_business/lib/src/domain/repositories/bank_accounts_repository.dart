import 'package:kardex_business/src/data/bank_accounts_data_source.dart';
import 'package:kardex_business/src/domain/models/bank_account/bank_account_model.dart';
import 'package:kardex_business/src/domain/responses/list_responses.dart';
import 'package:kardex_business/src/tools/reactive_repo/reactive_repository.dart';

class BankAccountsRepository with ReactiveRepository<BankAccountModel> {
  final BankAccountsDataSource bankAccountsDataSource;

  BankAccountsRepository(this.bankAccountsDataSource);

  List<BankAccountModel> _bankAccounts = [];

  List<BankAccountModel> get bankAccounts => List.unmodifiable(_bankAccounts);

  Future<List<BankAccountModel>> getAllBankAccounts({
    bool onlyActive = false,
  }) async {
    final results = await bankAccountsDataSource.getAllBankAccounts(
      onlyActive: onlyActive,
    );
    final response = ListResponse<BankAccountModel>.fromJson(
      results,
      BankAccountModel.fromJson,
    );
    _bankAccounts = response.data;
    return _bankAccounts;
  }

  Future<BankAccountModel?> getBankAccountById(String bankAccountId) async {
    final result = await bankAccountsDataSource.getBankAccountById(
      bankAccountId,
    );
    if (result == null) return null;
    return BankAccountModel.fromJson(result);
  }

  Future<BankAccountModel> createBankAccount(
    CreateBankAccount createBankAccount,
  ) async {
    final result = await bankAccountsDataSource.createBankAccount(
      createBankAccount.toJson(),
    );
    final created = BankAccountModel.fromJson(result);
    _bankAccounts = [created, ..._bankAccounts.where((b) => b.id != created.id)];
    notifyItemCreated(created);
    return created;
  }

  Future<BankAccountModel?> updateBankAccountById(
    String bankAccountId,
    UpdateBankAccount updateBankAccount,
  ) async {
    final result = await bankAccountsDataSource.updateBankAccountById(
      bankAccountId,
      updateBankAccount.toJson(),
    );
    if (result == null) return null;

    final updated = BankAccountModel.fromJson(result);
    final index = _bankAccounts.indexWhere((b) => b.id == bankAccountId);
    if (index != -1) {
      _bankAccounts = [
        for (var i = 0; i < _bankAccounts.length; i++)
          if (i == index) updated else _bankAccounts[i],
      ];
    } else {
      _bankAccounts = [updated, ..._bankAccounts];
    }
    notifyItemUpdated(updated);
    return updated;
  }

  Future<BankAccountModel?> deleteBankAccountById(String bankAccountId) async {
    final result = await bankAccountsDataSource.deleteBankAccountById(
      bankAccountId,
    );
    if (result == null) return null;

    final deleted = BankAccountModel.fromJson(result);
    _bankAccounts = _bankAccounts.where((b) => b.id != bankAccountId).toList();
    notifyItemDeleted(deleted);
    return deleted;
  }

  Future<List<BankAccountModel>> applyCountryPreset(String countryCode) async {
    final results = await bankAccountsDataSource.applyCountryPreset(countryCode);
    final createdAccounts = results
        .map(BankAccountModel.fromJson)
        .toList(growable: false);

    if (createdAccounts.isEmpty) {
      return const [];
    }

    final createdIds = createdAccounts.map((a) => a.id).toSet();
    _bankAccounts = [
      ...createdAccounts,
      ..._bankAccounts.where((b) => !createdIds.contains(b.id)),
    ];
    for (final account in createdAccounts) {
      notifyItemCreated(account);
    }
    return createdAccounts;
  }
}
