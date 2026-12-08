import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/cubits/bank_account_cubit/write_bank_account_cubit.dart';
import 'package:kardex_app_front/src/tools/loading_dialog.dart';
import 'package:kardex_app_front/widgets/bank_account_avatar.dart';
import 'package:kardex_app_front/widgets/buttons/primary_menu_button.dart';
import 'package:kardex_app_front/widgets/design_system/design_system.dart';
import 'package:kardex_app_front/widgets/dialogs/dialog_manager.dart';
import 'package:kardex_business/kardex_business.dart';

Future<BankAccountModel?> showBankAccountEditorDialog(
  BuildContext context, {
  BankAccountModel? bankAccount,
}) async {
  final writeCubit = context.read<WriteBankAccountCubit>();
  final isCompact = MediaQuery.sizeOf(context).width < 700;

  final dialog = BlocProvider.value(
    value: writeCubit,
    child: BankAccountEditorDialog(
      bankAccount: bankAccount,
      isFullScreen: isCompact,
    ),
  );

  if (isCompact) {
    return showDialog<BankAccountModel?>(
      context: context,
      useSafeArea: false,
      barrierDismissible: false,
      builder: (_) => Dialog.fullscreen(child: dialog),
    );
  }

  return showDialog<BankAccountModel?>(
    context: context,
    barrierDismissible: false,
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: dialog,
      ),
    ),
  );
}

class BankAccountEditorDialog extends StatefulWidget {
  const BankAccountEditorDialog({
    super.key,
    this.bankAccount,
    this.isFullScreen = false,
  });

  final BankAccountModel? bankAccount;
  final bool isFullScreen;

  @override
  State<BankAccountEditorDialog> createState() =>
      _BankAccountEditorDialogState();
}

class _BankAccountEditorDialogState extends State<BankAccountEditorDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _customBankNameController;
  late final TextEditingController _accountNameController;
  late final TextEditingController _holderNameController;
  late final TextEditingController _accountNumberController;

  late String _selectedCountry;
  late String _selectedBankCode;
  late bool _isActive;

  bool get _isEditing => widget.bankAccount != null;

  bool get _isOtherBank => _selectedBankCode == otherCentralAmericaBank.code;

  @override
  void initState() {
    super.initState();
    final existing = widget.bankAccount;

    _selectedCountry = _resolveInitialCountry(existing);
    final normalizedExistingCode = existing != null
        ? BankAccountPolicy.normalizeBankCode(existing.bankCode)
        : null;
    final existingInCatalog = normalizedExistingCode != null
        ? findBankByCode(normalizedExistingCode)
        : null;
    _selectedBankCode = existing != null
        ? (existingInCatalog?.code ?? otherCentralAmericaBank.code)
        : _defaultBankCodeFor(_selectedCountry);
    _isActive = existing?.isActive ?? true;

    _customBankNameController = TextEditingController(
      text: existing != null &&
              _selectedBankCode == otherCentralAmericaBank.code
          ? existing.bankName
          : '',
    );
    _accountNameController = TextEditingController(
      text: existing?.accountName ?? '',
    );
    _holderNameController = TextEditingController(
      text: existing?.holderName ?? '',
    );
    _accountNumberController = TextEditingController(
      text: existing?.accountNumber ?? '',
    );
  }

  String _resolveInitialCountry(BankAccountModel? existing) {
    if (existing != null) {
      final code = existing.countryCode.trim().toUpperCase();
      final known = centralAmericaBankCountries.any((c) => c.code == code);
      return known ? code : 'ALL';
    }

    if (getIt.isRegistered<AppSettingsCubit>()) {
      final fiscalCountry =
          getIt<AppSettingsCubit>().currentSettings?.fiscal.country;
      if (fiscalCountry != null && fiscalCountry != FiscalCountry.none) {
        final code = fiscalCountry.apiValue.toUpperCase();
        if (centralAmericaBankCountries.any((c) => c.code == code)) {
          return code;
        }
      }
    }
    return 'ALL';
  }

  String _defaultBankCodeFor(String countryCode) {
    final banks = banksByCountry(countryCode);
    if (banks.isNotEmpty) return banks.first.code;
    return otherCentralAmericaBank.code;
  }

  List<CentralAmericaBank> get _availableBanks {
    final list = banksByCountry(_selectedCountry, includeOther: true);
    if (list.any((b) => b.code == _selectedBankCode)) {
      return list;
    }
    final current = findBankByCode(_selectedBankCode);
    if (current != null) {
      return [current, ...list];
    }
    return list;
  }

  @override
  void dispose() {
    _customBankNameController.dispose();
    _accountNameController.dispose();
    _holderNameController.dispose();
    _accountNumberController.dispose();
    super.dispose();
  }

  void _onCountryChanged(String countryCode) {
    setState(() {
      _selectedCountry = countryCode;
      final list = banksByCountry(countryCode, includeOther: true);
      if (!list.any((b) => b.code == _selectedBankCode)) {
        _selectedBankCode = list.isNotEmpty
            ? list.first.code
            : otherCentralAmericaBank.code;
      }
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final bankCode = _selectedBankCode.trim().toUpperCase();
    final bankName = BankAccountPolicy.resolveBankName(
      bankCode: bankCode,
      customBankName: _customBankNameController.text,
    );
    final countryCode = BankAccountPolicy.resolveCountryCode(
      bankCode: bankCode,
      fallbackCountryCode: _selectedCountry,
    );
    final accountName = _accountNameController.text.trim();
    final holderName = _holderNameController.text.trim();
    final accountNumber = _accountNumberController.text.trim();

    final errors = BankAccountPolicy.validateFields(
      bankCode: bankCode,
      bankName: bankName,
      countryCode: countryCode,
      accountName: accountName,
      holderName: holderName,
      accountNumber: accountNumber,
    );
    if (errors.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errors.first), backgroundColor: Colors.red),
      );
      return;
    }

    final existing = widget.bankAccount;
    final actionText = existing == null
        ? '¿Desea crear la cuenta "$accountName"?'
        : '¿Desea actualizar la cuenta "$accountName"?';

    final confirmed = await DialogManager.slideToConfirmActionDialog(
      context,
      actionText,
    );
    if (!confirmed || !mounted) return;

    final cubit = context.read<WriteBankAccountCubit>();
    if (existing == null) {
      await cubit.create(
        CreateBankAccount(
          bankCode: bankCode,
          bankName: bankName,
          countryCode: countryCode,
          accountName: accountName,
          holderName: holderName,
          accountNumber: accountNumber,
          isActive: _isActive,
        ),
      );
    } else {
      await cubit.update(
        existing.id,
        UpdateBankAccount(
          bankCode: bankCode,
          bankName: bankName,
          countryCode: countryCode,
          accountName: accountName,
          holderName: holderName,
          accountNumber: accountNumber,
          isActive: _isActive,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final banks = _availableBanks;

    return BlocListener<WriteBankAccountCubit, WriteBankAccountState>(
      listener: (context, state) {
        if (state is WriteBankAccountInProgress) {
          LoadingDialogManager.showLoadingDialog(context);
          return;
        }

        if (state is BankAccountCreated) {
          LoadingDialogManager.closeLoadingDialog(context);
          Navigator.of(context).pop(state.bankAccount);
        } else if (state is BankAccountUpdated) {
          LoadingDialogManager.closeLoadingDialog(context);
          Navigator.of(context).pop(state.bankAccount);
        } else if (state is WriteBankAccountError) {
          LoadingDialogManager.closeLoadingDialog(context);
          DialogManager.showErrorDialog(context, state.error);
        }
      },
      child: Material(
        color: Colors.white,
        borderRadius: widget.isFullScreen ? null : BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          child: Column(
            mainAxisSize:
                widget.isFullScreen ? MainAxisSize.max : MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: AppThemeTokens.indigo.withValues(alpha: 0.06),
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade200),
                  ),
                ),
                child: Row(
                  children: [
                    BankAccountAvatar(bankCode: _selectedBankCode, radius: 18),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _isEditing
                            ? 'Editar Cuenta Bancaria'
                            : 'Nueva Cuenta Bancaria',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                      tooltip: 'Cerrar',
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'País del catálogo',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            ChoiceChip(
                              label: const Text('Todos'),
                              selected: _selectedCountry == 'ALL',
                              onSelected: (_) => _onCountryChanged('ALL'),
                            ),
                            for (final country in centralAmericaBankCountries)
                              ChoiceChip(
                                label: Text(country.name),
                                selected: _selectedCountry == country.code,
                                onSelected: (_) =>
                                    _onCountryChanged(country.code),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedBankCode,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Banco *',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          items: banks
                              .map(
                                (bank) => DropdownMenuItem<String>(
                                  value: bank.code,
                                  child: Row(
                                    children: [
                                      BankAccountAvatar(
                                        bankCode: bank.code,
                                        radius: 13,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          bank.code ==
                                                  otherCentralAmericaBank.code
                                              ? bank.name
                                              : '${bank.name} (${bank.countryCode})',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _selectedBankCode = value;
                            });
                          },
                          validator: BankAccountPolicy.validateBankCode,
                        ),
                        if (_isOtherBank) ...[
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _customBankNameController,
                            maxLength: BankAccountPolicy.maxBankNameLength,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: 'Nombre del banco *',
                              hintText: 'Ej. Cooperativa Sagrada Familia',
                              prefixIcon: const Icon(Icons.account_balance),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            validator: BankAccountPolicy.validateBankName,
                          ),
                        ],
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _accountNameController,
                          maxLength: BankAccountPolicy.maxAccountNameLength,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: 'Nombre / Alias de la cuenta *',
                            hintText: 'Ej. BAC Ventas POS',
                            prefixIcon: const Icon(Icons.label_outline),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          validator: BankAccountPolicy.validateAccountName,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _holderNameController,
                          maxLength: BankAccountPolicy.maxHolderNameLength,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: 'Nombre del titular (opcional)',
                            hintText: 'Ej. Inversiones Neptuno S.A.',
                            prefixIcon: const Icon(Icons.person_outline),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          validator: BankAccountPolicy.validateHolderName,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _accountNumberController,
                          maxLength: BankAccountPolicy.maxAccountNumberLength,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(
                              BankAccountPolicy.maxAccountNumberLength,
                            ),
                          ],
                          decoration: InputDecoration(
                            labelText: 'Número de cuenta (opcional)',
                            hintText: 'Ej. 901234567',
                            prefixIcon: const Icon(Icons.numbers),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          validator: BankAccountPolicy.validateAccountNumber,
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Cuenta activa',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text(
                            'Solo las cuentas activas aparecen en los selectores de pago',
                            style: TextStyle(fontSize: 12),
                          ),
                          value: _isActive,
                          onChanged: (val) => setState(() => _isActive = val),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  border: Border(
                    top: BorderSide(color: Colors.grey.shade200),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancelar'),
                    ),
                    const SizedBox(width: 12),
                    PrimaryMenuButton(
                      onPressed: _submit,
                      backgroundColor: AppThemeTokens.indigo,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      icon: const Icon(Icons.save_outlined, size: 18),
                      label: Text(
                        _isEditing ? 'Actualizar' : 'Guardar',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
