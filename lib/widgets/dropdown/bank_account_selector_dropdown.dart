import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/src/cubits/bank_account_cubit/read_bank_account_cubit.dart';
import 'package:kardex_app_front/widgets/bank_account_avatar.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Selector desplegable de cuentas bancarias activas para diálogos de pago.
///
/// - Filtra únicamente cuentas activas (`isActive == true && !isDeleted`).
/// - Auto-selecciona automáticamente cuando existe exactamente 1 cuenta activa.
/// - Muestra un aviso claro si no hay cuentas activas configuradas.
class BankAccountSelectorDropdown extends StatefulWidget {
  const BankAccountSelectorDropdown({
    super.key,
    required this.selectedBankAccountId,
    required this.onChanged,
    this.labelText = 'Cuenta bancaria *',
    this.isCompact = false,
  });

  final String? selectedBankAccountId;
  final ValueChanged<BankAccountModel?> onChanged;
  final String labelText;
  final bool isCompact;

  @override
  State<BankAccountSelectorDropdown> createState() =>
      _BankAccountSelectorDropdownState();
}

class _BankAccountSelectorDropdownState
    extends State<BankAccountSelectorDropdown> {
  String? _lastAutoSelectedId;
  bool _requestedInitialLoad = false;

  ReadBankAccountCubit? _resolveCubit(BuildContext context) {
    try {
      return context.read<ReadBankAccountCubit>();
    } catch (_) {
      if (getIt.isRegistered<ReadBankAccountCubit>()) {
        return getIt<ReadBankAccountCubit>();
      }
      return null;
    }
  }

  void _scheduleAutoSelectIfNeeded(List<BankAccountModel> activeAccounts) {
    if (activeAccounts.length != 1) {
      _lastAutoSelectedId = null;
      return;
    }

    final onlyAccount = activeAccounts.first;
    if (widget.selectedBankAccountId == onlyAccount.id) {
      _lastAutoSelectedId = onlyAccount.id;
      return;
    }

    if (widget.selectedBankAccountId == null &&
        _lastAutoSelectedId != onlyAccount.id) {
      _lastAutoSelectedId = onlyAccount.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.selectedBankAccountId == null) {
          widget.onChanged(onlyAccount);
        }
      });
    }
  }

  String _subtitleFor(BankAccountModel account) {
    final masked = BankAccountPolicy.maskAccountNumber(account.accountNumber);
    final hasHolder = account.holderName.trim().isNotEmpty;
    if (hasHolder && masked.isNotEmpty) {
      return 'Titular: ${account.holderName} • $masked';
    }
    if (hasHolder) {
      return 'Titular: ${account.holderName}';
    }
    if (masked.isNotEmpty) {
      return 'Cuenta: $masked';
    }
    return account.bankName;
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _resolveCubit(context);
    if (cubit == null) {
      return const SizedBox.shrink();
    }

    return BlocBuilder<ReadBankAccountCubit, ReadBankAccountState>(
      bloc: cubit,
      builder: (context, state) {
        if (state is ReadBankAccountInitial) {
          if (!_requestedInitialLoad) {
            _requestedInitialLoad = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                unawaited(cubit.ensureLoaded(onlyActive: false));
              }
            });
          }
          return _buildLoadingBox();
        }
        if (state is ReadBankAccountLoading) {
          return _buildLoadingBox();
        }

        if (state is ReadBankAccountError) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red.shade700, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Error al cargar cuentas bancarias: ${state.message}',
                    style: TextStyle(fontSize: 12.5, color: Colors.red.shade900),
                  ),
                ),
                TextButton(
                  onPressed: () => cubit.loadAll(onlyActive: false),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          );
        }

        final success = state as ReadBankAccountSuccess;
        final activeAccounts = success.activeAccounts;

        if (activeAccounts.isEmpty) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.amber.shade300),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.amber.shade900,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'No hay cuentas bancarias activas configuradas. Crea o activa una en Configuración → Cuentas Bancarias.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.amber.shade900,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        _scheduleAutoSelectIfNeeded(activeAccounts);

        final effectiveValue = activeAccounts.any(
          (a) => a.id == widget.selectedBankAccountId,
        )
            ? widget.selectedBankAccountId
            : null;

        return DropdownButtonFormField<String>(
          key: ValueKey(effectiveValue),
          initialValue: effectiveValue,
          isExpanded: true,
          itemHeight: widget.isCompact ? 50 : 58,
          decoration: InputDecoration(
            labelText: widget.labelText,
            isDense: widget.isCompact,
            border: const OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: widget.isCompact ? 8 : 10,
            ),
          ),
          hint: const Text('Selecciona una cuenta bancaria'),
          selectedItemBuilder: (context) {
            return activeAccounts
                .map(
                  (account) => Row(
                    children: [
                      BankAccountAvatar(
                        bankCode: account.bankCode,
                        radius: widget.isCompact ? 11 : 13,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          BankAccountPolicy.formatAccountLabel(account),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: widget.isCompact ? 13 : 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
                .toList(growable: false);
          },
          items: activeAccounts
              .map(
                (account) => DropdownMenuItem<String>(
                  value: account.id,
                  child: Row(
                    children: [
                      BankAccountAvatar(
                        bankCode: account.bankCode,
                        radius: widget.isCompact ? 12 : 15,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              BankAccountPolicy.formatAccountLabel(account),
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: widget.isCompact ? 13 : 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              _subtitleFor(account),
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: widget.isCompact ? 11 : 12,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(growable: false),
          onChanged: (selectedId) {
            if (selectedId == null) {
              widget.onChanged(null);
              return;
            }
            final found = activeAccounts.where((a) => a.id == selectedId);
            widget.onChanged(found.isNotEmpty ? found.first : null);
          },
        );
      },
    );
  }

  Widget _buildLoadingBox() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 10),
          Text(
            'Cargando cuentas bancarias...',
            style: TextStyle(fontSize: 13),
          ),
        ],
      ),
    );
  }
}
