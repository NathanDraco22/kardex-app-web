import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_business/kardex_business.dart';

part 'read_bank_account_state.dart';

class ReadBankAccountCubit extends Cubit<ReadBankAccountState> {
  ReadBankAccountCubit(this._repository) : super(ReadBankAccountInitial()) {
    _subscription = _repository.eventStream.listen(_handleRepoEvent);
  }

  final BankAccountsRepository _repository;
  StreamSubscription<RepoEvent<BankAccountModel>>? _subscription;

  List<BankAccountModel> _bankAccounts = [];
  int _generation = 0;
  bool _hasLoaded = false;
  bool _isLoading = false;
  bool _onlyActive = false;

  void _handleRepoEvent(RepoEvent<BankAccountModel> event) {
    if (!_hasLoaded) return;

    switch (event) {
      case RepoItemCreated(:final item):
        if (_onlyActive && !item.isActive) return;
        final items = [item, ..._bankAccounts.where((b) => b.id != item.id)];
        _emitSuccess(items);
      case RepoItemUpdated(:final item):
        final exists = _bankAccounts.any((b) => b.id == item.id);
        final items = (_onlyActive && !item.isActive)
            ? _bankAccounts.where((b) => b.id != item.id).toList()
            : exists
                ? _bankAccounts
                    .map((b) => b.id == item.id ? item : b)
                    .toList()
                : [item, ..._bankAccounts];
        _emitSuccess(items);
      case RepoItemDeleted(:final item):
        final items = _bankAccounts.where((b) => b.id != item.id).toList();
        _emitSuccess(items);
    }
  }

  Future<void> ensureLoaded({bool onlyActive = false}) async {
    if (_hasLoaded || _isLoading) return;
    await loadAll(onlyActive: onlyActive);
  }

  Future<void> loadAll({bool onlyActive = false}) async {
    final generation = ++_generation;
    _isLoading = true;
    _onlyActive = onlyActive;
    emit(ReadBankAccountLoading());

    try {
      final accounts = await _repository.getAllBankAccounts(
        onlyActive: onlyActive,
      );
      if (isClosed || generation != _generation) return;

      _bankAccounts = _sorted(accounts);
      _hasLoaded = true;
      _isLoading = false;
      emit(ReadBankAccountSuccess(List.unmodifiable(_bankAccounts)));
    } catch (error) {
      if (isClosed || generation != _generation) return;

      _isLoading = false;
      emit(ReadBankAccountError(error.toString()));
    }
  }

  Future<void> refresh() async {
    final generation = ++_generation;
    final previous =
        state is ReadBankAccountSuccess ? state as ReadBankAccountSuccess : null;

    if (previous == null) {
      emit(ReadBankAccountLoading());
    }

    try {
      final accounts = await _repository.getAllBankAccounts(
        onlyActive: _onlyActive,
      );
      if (isClosed || generation != _generation) return;

      _bankAccounts = _sorted(accounts);
      _hasLoaded = true;
      emit(ReadBankAccountSuccess(List.unmodifiable(_bankAccounts)));
    } catch (error) {
      if (isClosed || generation != _generation) return;

      if (previous != null) {
        emit(previous.copyWith(refreshError: error.toString()));
      } else {
        emit(ReadBankAccountError(error.toString()));
      }
    }
  }

  void clear() {
    _generation++;
    _hasLoaded = false;
    _isLoading = false;
    _bankAccounts = [];
    if (!isClosed) {
      emit(ReadBankAccountInitial());
    }
  }

  List<BankAccountModel> _sorted(List<BankAccountModel> accounts) {
    final sorted = List<BankAccountModel>.from(accounts);
    sorted.sort(
      (a, b) => a.accountName.toLowerCase().compareTo(
        b.accountName.toLowerCase(),
      ),
    );
    return sorted;
  }

  void _emitSuccess(List<BankAccountModel> items) {
    _bankAccounts = _sorted(items);
    if (!isClosed) {
      emit(ReadBankAccountSuccess(List.unmodifiable(_bankAccounts)));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
