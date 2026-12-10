import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/src/cubits/bank_account_cubit/read_bank_account_cubit.dart';
import 'package:kardex_app_front/src/cubits/bank_account_cubit/write_bank_account_cubit.dart';
import 'package:kardex_app_front/src/modules/settings/bank_accounts/dialogs/bank_account_editor_dialog.dart';
import 'package:kardex_app_front/src/modules/settings/bank_accounts/dialogs/bank_account_presets_dialog.dart';
import 'package:kardex_app_front/widgets/bank_account_avatar.dart';
import 'package:kardex_app_front/widgets/design_system/design_system.dart';
import 'package:kardex_app_front/widgets/dialogs/dialog_manager.dart';
import 'package:kardex_business/kardex_business.dart';

enum _BankAccountStatusFilter { all, active, inactive }

class BankAccountsScreen extends StatefulWidget {
  const BankAccountsScreen({super.key});

  @override
  State<BankAccountsScreen> createState() => _BankAccountsScreenState();
}

class _BankAccountsScreenState extends State<BankAccountsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  _BankAccountStatusFilter _statusFilter = _BankAccountStatusFilter.all;

  @override
  void initState() {
    super.initState();
    unawaited(context.read<ReadBankAccountCubit>().loadAll(onlyActive: false));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openEditor({BankAccountModel? account}) async {
    await showBankAccountEditorDialog(
      context,
      bankAccount: account,
    );
  }

  Future<void> _openPresetsDialog() async {
    await showBankAccountPresetsDialog(context);
  }

  Future<void> _toggleActive(BankAccountModel account) async {
    final nextState = !account.isActive;
    final verb = nextState ? 'activar' : 'desactivar';
    final confirmed = await DialogManager.slideToConfirmActionDialog(
      context,
      '¿Desea $verb la cuenta "${account.accountName}"?',
    );
    if (!confirmed || !mounted) return;

    await context.read<WriteBankAccountCubit>().update(
          account.id,
          UpdateBankAccount(isActive: nextState),
        );
  }

  Future<void> _deleteAccount(BankAccountModel account) async {
    final confirmed = await DialogManager.slideToConfirmActionDialog(
      context,
      '¿Desea eliminar la cuenta "${account.accountName}"?',
    );
    if (!confirmed || !mounted) return;

    await context.read<WriteBankAccountCubit>().delete(account.id);
  }

  List<BankAccountModel> _applyFilters(List<BankAccountModel> items) {
    final query = _searchQuery.trim().toLowerCase();
    return items.where((item) {
      switch (_statusFilter) {
        case _BankAccountStatusFilter.active:
          if (!item.isActive) return false;
        case _BankAccountStatusFilter.inactive:
          if (item.isActive) return false;
        case _BankAccountStatusFilter.all:
          break;
      }

      if (query.isEmpty) return true;
      return item.bankName.toLowerCase().contains(query) ||
          item.accountName.toLowerCase().contains(query) ||
          item.holderName.toLowerCase().contains(query) ||
          item.accountNumber.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cuentas Bancarias'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: () => context.read<ReadBankAccountCubit>().refresh(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: Visibility(
        visible: MediaQuery.viewInsetsOf(context).bottom == 0.0,
        child: FloatingActionButton.extended(
          onPressed: () => _openEditor(),
          backgroundColor: AppThemeTokens.indigo,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text('Nueva Cuenta Bancaria'),
        ),
      ),
      body: BlocListener<WriteBankAccountCubit, WriteBankAccountState>(
        listener: (context, state) {
          final messenger = ScaffoldMessenger.of(context);
          if (state is BankAccountCreated) {
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  'Cuenta "${state.bankAccount.accountName}" creada correctamente.',
                ),
              ),
            );
          } else if (state is BankAccountUpdated) {
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  'Cuenta "${state.bankAccount.accountName}" actualizada correctamente.',
                ),
              ),
            );
          } else if (state is BankAccountDeleted) {
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  'Cuenta "${state.bankAccount.accountName}" eliminada.',
                ),
              ),
            );
          } else if (state is BankAccountsPresetApplied) {
            final count = state.createdAccounts.length;
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  count == 0
                      ? 'Todos los bancos del preset de ${state.countryCode} ya existían.'
                      : 'Se crearon $count bancos del preset de ${state.countryCode}.',
                ),
              ),
            );
          } else if (state is WriteBankAccountError) {
            messenger.showSnackBar(
              SnackBar(
                content: Text(state.error),
                backgroundColor: Colors.red.shade700,
              ),
            );
          }
        },
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Column(
              children: [
                BlocBuilder<WriteBankAccountCubit, WriteBankAccountState>(
                  builder: (context, writeState) {
                    if (writeState is WriteBankAccountInProgress) {
                      return const LinearProgressIndicator(minHeight: 3);
                    }
                    return const SizedBox.shrink();
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Column(
                    children: [
                      TextField(
                        controller: _searchController,
                        onChanged: (value) =>
                            setState(() => _searchQuery = value),
                        decoration: InputDecoration(
                          hintText:
                              'Buscar por banco, alias, titular o número...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchQuery.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                  icon: const Icon(Icons.clear),
                                ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ChoiceChip(
                                label: const Text('Todas'),
                                selected: _statusFilter ==
                                    _BankAccountStatusFilter.all,
                                onSelected: (_) => setState(
                                  () => _statusFilter =
                                      _BankAccountStatusFilter.all,
                                ),
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: const Text('Activas'),
                                selected: _statusFilter ==
                                    _BankAccountStatusFilter.active,
                                onSelected: (_) => setState(
                                  () => _statusFilter =
                                      _BankAccountStatusFilter.active,
                                ),
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: const Text('Inactivas'),
                                selected: _statusFilter ==
                                    _BankAccountStatusFilter.inactive,
                                onSelected: (_) => setState(
                                  () => _statusFilter =
                                      _BankAccountStatusFilter.inactive,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _openPresetsDialog,
                                icon: const Icon(
                                  Icons.auto_awesome_outlined,
                                  size: 18,
                                ),
                                label: const Text('Presets'),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.icon(
                                onPressed: () => _openEditor(),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppThemeTokens.indigo,
                                ),
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Nueva Cuenta'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: BlocBuilder<ReadBankAccountCubit, ReadBankAccountState>(
                    builder: (context, state) {
                      if (state is ReadBankAccountLoading ||
                          state is ReadBankAccountInitial) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      }

                      if (state is ReadBankAccountError) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  size: 48,
                                  color: Colors.red.shade400,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  state.message,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  onPressed: () => context
                                      .read<ReadBankAccountCubit>()
                                      .loadAll(onlyActive: false),
                                  icon: const Icon(Icons.refresh),
                                  label: const Text('Reintentar'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      final success = state as ReadBankAccountSuccess;
                      final filtered = _applyFilters(success.bankAccounts);

                      return Column(
                        children: [
                          if (success.refreshError != null)
                            Container(
                              margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.amber.shade50,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.amber.shade300,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    color: Colors.amber.shade800,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'No se pudo actualizar la lista: ${success.refreshError}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: Colors.amber.shade900,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => context
                                        .read<ReadBankAccountCubit>()
                                        .refresh(),
                                    child: const Text('Reintentar'),
                                  ),
                                ],
                              ),
                            ),
                          Expanded(
                            child: filtered.isEmpty
                                ? Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.account_balance_outlined,
                                            size: 56,
                                            color: Colors.grey.shade400,
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            success.bankAccounts.isEmpty
                                                ? 'No hay cuentas bancarias registradas.'
                                                : 'No hay cuentas que coincidan con el filtro.',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                          if (success.bankAccounts.isEmpty) ...[
                                            const SizedBox(height: 6),
                                            const Text(
                                              'Crea una cuenta bancaria o usa Presets por país para comenzar rápido.',
                                              style: TextStyle(
                                                color: Colors.black54,
                                              ),
                                              textAlign: TextAlign.center,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  )
                                : RefreshIndicator(
                                    onRefresh: () => context
                                        .read<ReadBankAccountCubit>()
                                        .refresh(),
                                    child: ListView.separated(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        8,
                                        16,
                                        96,
                                      ),
                                      itemCount: filtered.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(height: 10),
                                      itemBuilder: (context, index) {
                                        final account = filtered[index];
                                        return _BankAccountCard(
                                          account: account,
                                          onEdit: () =>
                                              _openEditor(account: account),
                                          onToggleActive: () =>
                                              _toggleActive(account),
                                          onDelete: () =>
                                              _deleteAccount(account),
                                        );
                                      },
                                    ),
                                  ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BankAccountCard extends StatelessWidget {
  const _BankAccountCard({
    required this.account,
    required this.onEdit,
    required this.onToggleActive,
    required this.onDelete,
  });

  final BankAccountModel account;
  final VoidCallback onEdit;
  final VoidCallback onToggleActive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final statusColor = account.isActive ? Colors.green : Colors.grey;
    final maskedNumber =
        account.accountNumber.isNotEmpty ? account.accountNumber : null;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            BankAccountAvatar(bankCode: account.bankCode, radius: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          BankAccountPolicy.formatAccountLabel(account),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          account.isActive ? 'Activa' : 'Inactiva',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: account.isActive
                                ? Colors.green.shade800
                                : Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Banco: ${account.bankName} • Titular: ${account.holderName}',
                    style: const TextStyle(fontSize: 13, color: Colors.black87),
                  ),
                  if (maskedNumber != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'No. Cuenta: $maskedNumber',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              tooltip: 'Editar',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: account.isActive ? 'Desactivar' : 'Activar',
              onPressed: onToggleActive,
              icon: Icon(
                account.isActive
                    ? Icons.toggle_on
                    : Icons.toggle_off_outlined,
                color: account.isActive ? Colors.green : Colors.grey,
                size: 28,
              ),
            ),
            IconButton(
              tooltip: 'Eliminar',
              onPressed: onDelete,
              icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
            ),
          ],
        ),
      ),
    );
  }
}
