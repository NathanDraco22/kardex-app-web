import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_business/kardex_business.dart';

part 'read_current_inventory_state.dart';

class ReadCurrentInventoryCubit extends Cubit<ReadCurrentInventoryState> {
  ReadCurrentInventoryCubit({required this.inventoriesRepository}) : super(ReadCurrentInventoryInitial());

  final InventoriesRepository inventoriesRepository;

  List<InventoryInDb> _currentInventories = [];
  String _currentKeyword = '';
  bool _showWholesaleUnits = false;

  Future<void> loadAllInventories(String branchId) async {
    emit(ReadCurrentInventoryLoading());
    try {
      final inventories = await inventoriesRepository.getAllInventories(branchId);
      if (isClosed) return;
      _currentInventories = inventories;
      _currentKeyword = '';
      emit(
        ReadCurrentInventorySuccess(
          inventories,
          showWholesaleUnits: _showWholesaleUnits,
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(ReadCurrentInventoryError(error.toString()));
    }
  }

  void toggleWholesaleUnits([bool? value]) {
    _showWholesaleUnits = value ?? !_showWholesaleUnits;
    if (state is! ReadCurrentInventorySuccess) return;
    emit(
      ReadCurrentInventorySuccess(
        _filteredInventories(),
        showWholesaleUnits: _showWholesaleUnits,
      ),
    );
  }

  Future<void> searchInventoryByKeyword(String keyword) async {
    _currentKeyword = keyword;
    try {
      emit(
        ReadCurrentInventorySuccess(
          _filteredInventories(),
          showWholesaleUnits: _showWholesaleUnits,
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(
        ReadCurrentInventorySuccess(
          _currentInventories,
          showWholesaleUnits: _showWholesaleUnits,
        ),
      );
    }
  }

  List<InventoryInDb> _filteredInventories() {
    final lower = _currentKeyword.trim().toLowerCase();
    if (lower.isEmpty) return _currentInventories;
    return _currentInventories
        .where(
          (inventory) =>
              inventory.product.name.toLowerCase().contains(lower) ||
              (inventory.product.code ?? '').toLowerCase().contains(lower),
        )
        .toList();
  }
}
