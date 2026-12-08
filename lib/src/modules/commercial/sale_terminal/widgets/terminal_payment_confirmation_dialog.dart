import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/widgets/mixed_payment_dialog.dart';
import 'package:kardex_app_front/widgets/bank_chips_selector.dart';
import 'package:kardex_app_front/widgets/custom_slider.dart';
import 'package:kardex_app_front/widgets/dropdown/bank_account_selector_dropdown.dart';
import 'package:kardex_app_front/widgets/payment_currency_selector.dart';

class TerminalPaymentResult {
  final PaymentType method;
  final int amountReceived;
  final String? reference;
  final String? bankAccountId;
  final String? observations;
  final PaymentDetail? paymentDetail;
  final List<MixedPaymentPart> mixedPayments;

  TerminalPaymentResult({
    required this.method,
    required this.amountReceived,
    this.reference,
    this.bankAccountId,
    this.observations,
    this.paymentDetail,
    this.mixedPayments = const [],
  });
}

Future<TerminalPaymentResult?> showTerminalPaymentConfirmationDialog(
  BuildContext context,
  int total, {
  bool showCredit = false,
  bool allowMixedPayment = true,
  PaymentType initialMethod = PaymentType.cash,
  String? initialObservations,
}) async {
  TerminalPaymentResult? result;

  await showDialog(
    context: context,
    builder: (context) {
      return _TerminalPaymentDialog(
        total: total,
        showCredit: showCredit,
        allowMixedPayment: allowMixedPayment,
        initialMethod: initialMethod,
        initialObservations: initialObservations,
      );
    },
  ).then((value) => result = value);

  return result;
}

class _TerminalPaymentDialog extends StatefulWidget {
  final int total;
  final bool showCredit;
  final bool allowMixedPayment;
  final PaymentType initialMethod;
  final String? initialObservations;

  const _TerminalPaymentDialog({
    required this.total,
    this.showCredit = false,
    this.allowMixedPayment = true,
    this.initialMethod = PaymentType.cash,
    this.initialObservations,
  });

  @override
  State<_TerminalPaymentDialog> createState() => _TerminalPaymentDialogState();
}

class _TerminalPaymentDialogState extends State<_TerminalPaymentDialog> {
  late PaymentType _selectedMethod;
  final TextEditingController _receivedController = TextEditingController();
  final TextEditingController _refController = TextEditingController();
  late final TextEditingController _observationsController = TextEditingController(
    text: widget.initialObservations ?? "",
  );
  int _receivedAmount = 0;
  bool _useSecondaryCurrency = false;
  String? _selectedBank;
  String? _selectedBankAccountId;

  @override
  void initState() {
    super.initState();
    _selectedMethod =
        (!widget.showCredit && widget.initialMethod == PaymentType.credit)
            ? PaymentType.cash
            : widget.initialMethod;
  }

  @override
  void dispose() {
    _receivedController.dispose();
    _refController.dispose();
    _observationsController.dispose();
    super.dispose();
  }

  int _effectivePrimaryCents(PaymentCurrencySettings settings) {
    if (!_useSecondaryCurrency) return _receivedAmount;
    return NumberFormatter.convertSecondaryToPrimaryCents(
      _receivedAmount,
      settings.exchangeRate,
    );
  }

  int _changeFor(PaymentCurrencySettings settings) {
    if (_selectedMethod != PaymentType.cash) return 0;
    final change = _effectivePrimaryCents(settings) - widget.total;
    return change > 0 ? change : 0;
  }

  bool _useBankAccounts(BuildContext context) {
    try {
      return context.watch<AppSettingsCubit>().policy.useBankAccounts;
    } catch (_) {
      if (getIt.isRegistered<AppSettingsCubit>()) {
        return getIt<AppSettingsCubit>().policy.useBankAccounts;
      }
      return false;
    }
  }

  bool _canConfirmFor(
    PaymentCurrencySettings settings, {
    required bool useBankAccounts,
  }) {
    if (_selectedMethod == PaymentType.cash) {
      if (_useSecondaryCurrency && !settings.hasValidExchangeRate) {
        return false;
      }
      return _effectivePrimaryCents(settings) >= widget.total;
    }
    if (_selectedMethod == PaymentType.credit) {
      return true;
    }
    if (BankAccountPolicy.requiresBankAccount(
          useBankAccounts: useBankAccounts,
          paymentMethod: _selectedMethod.name,
        ) &&
        (_selectedBankAccountId == null || _selectedBankAccountId!.isEmpty)) {
      return false;
    }
    return _refController.text.isNotEmpty;
  }

  @override
  Widget build(context) {
    final currencySettings = PaymentCurrencySettings.fromContext(context);
    final useBankAccounts = _useBankAccounts(context);
    final canConfirm = _canConfirmFor(
      currencySettings,
      useBankAccounts: useBankAccounts,
    );
    final change = _changeFor(currencySettings);
    final effectivePrimary = _effectivePrimaryCents(currencySettings);

    return AlertDialog(
      contentPadding: const EdgeInsets.all(16),
      title: const Text("Confirmar Pago", textAlign: TextAlign.center),
      content: SizedBox(
        width: 600,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Total a Pagar: ${NumberFormatter.convertToMoneyLike(widget.total)}",
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            SegmentedButton<PaymentType>(
              style: ButtonStyle(
                foregroundColor: WidgetStateProperty.resolveWith<Color>((Set<WidgetState> states) {
                  if (states.contains(WidgetState.selected)) {
                    return Colors.white;
                  }
                  return Colors.black;
                }),
              ),
              segments: [
                const ButtonSegment(
                  value: PaymentType.cash,
                  label: Text("Efectivo", style: TextStyle(fontSize: 16)),
                  icon: Icon(Icons.money),
                ),
                const ButtonSegment(
                  value: PaymentType.card,
                  label: Text("Tarjeta", style: TextStyle(fontSize: 16)),
                  icon: Icon(Icons.credit_card),
                ),
                const ButtonSegment(
                  value: PaymentType.transfer,
                  label: Padding(
                    padding: EdgeInsets.all(4.0),
                    child: Text("Transf.", style: TextStyle(fontSize: 16)),
                  ),
                  icon: Icon(Icons.account_balance),
                ),
                if (widget.showCredit)
                  const ButtonSegment(
                    value: PaymentType.credit,
                    label: Text("Credit", style: TextStyle(fontSize: 16)),
                    icon: Icon(Icons.schedule),
                  ),
              ],
              selected: {_selectedMethod},
              onSelectionChanged: (newSelection) {
                setState(() {
                  _selectedMethod = newSelection.first;
                  if (_selectedMethod == PaymentType.cash ||
                      _selectedMethod == PaymentType.credit) {
                    _selectedBank = null;
                    _selectedBankAccountId = null;
                  }
                });
              },
            ),
            const SizedBox(height: 20),
            if (_selectedMethod == PaymentType.cash) ...[
              PaymentCurrencySelector(
                settings: currencySettings,
                useSecondary: _useSecondaryCurrency,
                onChanged: (useSecondary) {
                  setState(() => _useSecondaryCurrency = useSecondary);
                },
              ),
              if (currencySettings.canUseDifferentSecondary)
                const SizedBox(height: 12),
              TextField(
                controller: _receivedController,
                autofocus: true,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
                inputFormatters: [const DecimalTextInputFormatter()],
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "Dinero Recibido",
                  prefixText: _useSecondaryCurrency
                      ? '${currencySettings.secondaryCurrency.symbol} '
                      : '${currencySettings.primaryCurrency.symbol} ',
                  helperText: (_useSecondaryCurrency &&
                          currencySettings.hasValidExchangeRate &&
                          _receivedAmount > 0)
                      ? 'Equivalente: ${NumberFormatter.formatMoney(effectivePrimary, currencySettings.primaryCurrency)}'
                      : null,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (value) {
                  setState(() {
                    _receivedAmount =
                        NumberFormatter.convertFromDoubleToCents(
                          double.tryParse(value) ?? 0,
                        );
                  });
                },
              ),
              const SizedBox(height: 10),
              Text(
                "Cambio: ${formatPaymentChangeLabel(change, primaryCurrency: currencySettings.primaryCurrency, secondaryCurrency: _useSecondaryCurrency ? currencySettings.secondaryCurrency : null, exchangeRate: _useSecondaryCurrency ? currencySettings.exchangeRate : null)}",
                style: TextStyle(
                  fontSize: 18,
                  color: change >= 0 ? Colors.green : Colors.red,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            if (![PaymentType.cash, PaymentType.credit].contains(_selectedMethod)) ...[
              if (useBankAccounts)
                BankAccountSelectorDropdown(
                  selectedBankAccountId: _selectedBankAccountId,
                  onChanged: (account) =>
                      setState(() => _selectedBankAccountId = account?.id),
                )
              else
                BankChipsSelector(
                  selectedBank: _selectedBank,
                  onChanged: (bank) => setState(() => _selectedBank = bank),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: _refController,
                autofocus: true,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: false),
                inputFormatters: [IntegerTextInputFormatter()],
                decoration: const InputDecoration(
                  labelText: "Número de Referencia",
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ],

            const SizedBox(height: 12),
            TextField(
              controller: _observationsController,
              maxLines: 2,
              style: const TextStyle(fontSize: 16),
              decoration: const InputDecoration(
                labelText: "Observaciones (opcional)",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            if (widget.allowMixedPayment) ...[
              OutlinedButton.icon(
                icon: const Icon(Icons.call_split_rounded),
                label: const Text("Pago Combinado (Efectivo / Tarjeta / Transf.)"),
                onPressed: () async {
                  final mixedResult = await showMixedPaymentDialog(
                    context,
                    widget.total,
                    initialObservations: _observationsController.text.trim(),
                  );
                  if (mixedResult != null && context.mounted) {
                    context.pop(mixedResult);
                  }
                },
              ),
              const SizedBox(height: 20),
            ],
            AbsorbPointer(
              absorbing: !canConfirm,
              child: Row(
                children: [
                  Expanded(
                    child: CustomSlider(
                      hintText: "Desliza para Confirmar",
                      hintIcon: Icons.check_circle,
                      sliderColor: canConfirm ? Colors.green : Colors.grey,
                      sliderText: "Confirmar",
                      onSubmit: () {
                        if (!canConfirm) {
                          return;
                        }
                        final observations = _observationsController.text.trim();
                        final detail = _selectedMethod == PaymentType.cash
                            ? buildPaymentDetail(
                                useSecondary: _useSecondaryCurrency,
                                tenderedCents: _receivedAmount,
                                changePrimaryCents: change,
                                settings: currencySettings,
                              )
                            : null;
                        context.pop(
                          TerminalPaymentResult(
                            method: _selectedMethod,
                            amountReceived: _selectedMethod == PaymentType.cash ? effectivePrimary : widget.total,
                            reference: (_selectedMethod == PaymentType.cash || _selectedMethod == PaymentType.credit)
                                ? null
                                : formatBankReference(
                                    bank: _selectedBank,
                                    reference: _refController.text,
                                  ),
                            bankAccountId: (_selectedMethod == PaymentType.cash ||
                                    _selectedMethod == PaymentType.credit)
                                ? null
                                : _selectedBankAccountId,
                            observations: observations.isEmpty ? null : observations,
                            paymentDetail: detail,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
