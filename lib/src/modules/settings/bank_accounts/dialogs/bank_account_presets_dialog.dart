import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/cubits/bank_account_cubit/read_bank_account_cubit.dart';
import 'package:kardex_app_front/src/cubits/bank_account_cubit/write_bank_account_cubit.dart';
import 'package:kardex_app_front/src/tools/loading_dialog.dart';
import 'package:kardex_app_front/widgets/bank_account_avatar.dart';
import 'package:kardex_app_front/widgets/buttons/primary_menu_button.dart';
import 'package:kardex_app_front/widgets/design_system/design_system.dart';
import 'package:kardex_app_front/widgets/dialogs/dialog_manager.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

Future<List<BankAccountModel>?> showBankAccountPresetsDialog(
  BuildContext context,
) async {
  final writeCubit = context.read<WriteBankAccountCubit>();
  final readCubit = context.read<ReadBankAccountCubit>();
  final isCompact = MediaQuery.sizeOf(context).width < 700;

  final dialog = MultiBlocProvider(
    providers: [
      BlocProvider.value(value: writeCubit),
      BlocProvider.value(value: readCubit),
    ],
    child: BankAccountPresetsDialog(isFullScreen: isCompact),
  );

  if (isCompact) {
    return showDialog<List<BankAccountModel>?>(
      context: context,
      useSafeArea: false,
      barrierDismissible: false,
      builder: (_) => Dialog.fullscreen(child: dialog),
    );
  }

  return showDialog<List<BankAccountModel>?>(
    context: context,
    barrierDismissible: false,
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580, maxHeight: 680),
        child: dialog,
      ),
    ),
  );
}

class BankAccountPresetsDialog extends StatefulWidget {
  const BankAccountPresetsDialog({
    super.key,
    this.isFullScreen = false,
  });

  final bool isFullScreen;

  @override
  State<BankAccountPresetsDialog> createState() =>
      _BankAccountPresetsDialogState();
}

class _BankAccountPresetsDialogState extends State<BankAccountPresetsDialog> {
  late String _selectedCountry;

  @override
  void initState() {
    super.initState();
    _selectedCountry = _resolveInitialCountry();
  }

  String _resolveInitialCountry() {
    if (getIt.isRegistered<AppSettingsCubit>()) {
      final fiscalCountry =
          getIt<AppSettingsCubit>().currentSettings?.fiscal.country;
      if (fiscalCountry != null && fiscalCountry != FiscalCountry.none) {
        final code = fiscalCountry.apiValue.toUpperCase();
        if (countryBankPresets.containsKey(code)) {
          return code;
        }
      }
    }
    return 'HN';
  }

  Set<String> _existingBankCodes(ReadBankAccountState readState) {
    if (readState is! ReadBankAccountSuccess) return const {};
    return readState.bankAccounts
        .where((a) => !a.isDeleted)
        .map((a) => BankAccountPolicy.normalizeBankCode(a.bankCode))
        .toSet();
  }

  Future<void> _applyPreset() async {
    await context.read<WriteBankAccountCubit>().applyCountryPreset(
          _selectedCountry,
        );
  }

  @override
  Widget build(BuildContext context) {
    final presetBanks = presetBanksByCountry(_selectedCountry);

    return BlocListener<WriteBankAccountCubit, WriteBankAccountState>(
      listener: (context, state) {
        if (state is WriteBankAccountInProgress) {
          LoadingDialogManager.showLoadingDialog(context);
          return;
        }

        if (state is BankAccountsPresetApplied) {
          LoadingDialogManager.closeLoadingDialog(context);
          Navigator.of(context).pop(state.createdAccounts);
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
          child: BlocBuilder<ReadBankAccountCubit, ReadBankAccountState>(
            builder: (context, readState) {
              final existingCodes = _existingBankCodes(readState);
              final pendingCount = presetBanks
                  .where((b) => !existingCodes.contains(b.code))
                  .length;

              return Column(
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
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppThemeTokens.indigo.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.auto_awesome_outlined,
                            color: AppThemeTokens.indigo,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Presets de Bancos por País',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Crea en un clic los bancos principales con alias por defecto',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final country in centralAmericaBankCountries)
                              ChoiceChip(
                                label: Text('${country.name} (${country.code})'),
                                selected: _selectedCountry == country.code,
                                onSelected: (_) => setState(
                                  () => _selectedCountry = country.code,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: pendingCount > 0
                                ? Colors.indigo.shade50
                                : Colors.green.shade50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            pendingCount > 0
                                ? 'Se crearán $pendingCount de ${presetBanks.length} bancos con alias por defecto y titular/número vacíos.'
                                : 'Todos los bancos del preset de $_selectedCountry ya existen.',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: pendingCount > 0
                                  ? Colors.indigo.shade900
                                  : Colors.green.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                      itemCount: presetBanks.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final bank = presetBanks[index];
                        final alreadyExists = existingCodes.contains(bank.code);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: alreadyExists
                                ? Colors.grey.shade50
                                : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: [
                              BankAccountAvatar(
                                bankCode: bank.code,
                                radius: 16,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      bank.shortName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    Text(
                                      bank.name,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (alreadyExists)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade200,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Text(
                                    'Ya existe',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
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
                          onPressed: pendingCount > 0 ? _applyPreset : null,
                          backgroundColor: AppThemeTokens.indigo,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          icon: const Icon(
                            Icons.playlist_add_check_rounded,
                            size: 18,
                          ),
                          label: Text(
                            pendingCount > 0
                                ? 'Crear bancos ($pendingCount)'
                                : 'Crear bancos',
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
              );
            },
          ),
        ),
      ),
    );
  }
}
