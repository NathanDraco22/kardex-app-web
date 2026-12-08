import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/widgets/terminal_payment_confirmation_dialog.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/widgets/bank_chips_selector.dart';
import 'package:kardex_app_front/widgets/dropdown/bank_account_selector_dropdown.dart';
import 'package:kardex_app_front/widgets/payment_currency_selector.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

Future<TerminalPaymentResult?> showMixedPaymentDialog(
  BuildContext context,
  int total, {
  String? initialObservations,
}) async {
  return showDialog<TerminalPaymentResult>(
    context: context,
    builder: (context) => _MixedPaymentDialog(
      total: total,
      initialObservations: initialObservations,
    ),
  );
}

class _MixedPaymentDialog extends StatefulWidget {
  final int total;
  final String? initialObservations;

  const _MixedPaymentDialog({
    required this.total,
    this.initialObservations,
  });

  @override
  State<_MixedPaymentDialog> createState() => _MixedPaymentDialogState();
}

class _MixedPaymentDialogState extends State<_MixedPaymentDialog> {
  final _cashController = TextEditingController();
  final _cardController = TextEditingController();
  final _cardRefController = TextEditingController();
  final _transferController = TextEditingController();
  final _transferRefController = TextEditingController();
  late final _observationsController = TextEditingController(
    text: widget.initialObservations ?? '',
  );

  int _cashInputCents = 0;
  int _cardCents = 0;
  int _transferCents = 0;
  bool _useSecondaryCurrency = false;
  String? _cardBank;
  String? _transferBank;
  String? _cardBankAccountId;
  String? _transferBankAccountId;

  @override
  void dispose() {
    _cashController.dispose();
    _cardController.dispose();
    _cardRefController.dispose();
    _transferController.dispose();
    _transferRefController.dispose();
    _observationsController.dispose();
    super.dispose();
  }

  int _effectiveCashPrimary(PaymentCurrencySettings settings) {
    if (!_useSecondaryCurrency) return _cashInputCents;
    return NumberFormatter.convertSecondaryToPrimaryCents(
      _cashInputCents,
      settings.exchangeRate,
    );
  }

  List<MixedPaymentPart> _buildParts(PaymentCurrencySettings settings) {
    final cashPrimary = _effectiveCashPrimary(settings);
    final parts = <MixedPaymentPart>[];
    if (cashPrimary > 0) {
      parts.add(
        MixedPaymentPart(
          method: PaymentType.cash,
          amount: cashPrimary,
        ),
      );
    }
    if (_cardCents > 0) {
      parts.add(
        MixedPaymentPart(
          method: PaymentType.card,
          amount: _cardCents,
          bankReference: formatBankReference(
            bank: _cardBank,
            reference: _cardRefController.text.trim(),
          ),
          bankAccountId: _cardBankAccountId,
        ),
      );
    }
    if (_transferCents > 0) {
      parts.add(
        MixedPaymentPart(
          method: PaymentType.transfer,
          amount: _transferCents,
          bankReference: formatBankReference(
            bank: _transferBank,
            reference: _transferRefController.text.trim(),
          ),
          bankAccountId: _transferBankAccountId,
        ),
      );
    }
    return parts;
  }

  void _fillRemainingFor(
    PaymentType method,
    PaymentCurrencySettings settings,
  ) {
    final cashPrimary = _effectiveCashPrimary(settings);
    final otherSum = switch (method) {
      PaymentType.cash => _cardCents + _transferCents,
      PaymentType.card => cashPrimary + _transferCents,
      PaymentType.transfer => cashPrimary + _cardCents,
      _ => 0,
    };
    final remaining = widget.total > otherSum ? widget.total - otherSum : 0;
    if (remaining <= 0) return;

    setState(() {
      if (method == PaymentType.cash) {
        if (_useSecondaryCurrency && settings.hasValidExchangeRate) {
          final secondaryCents = (remaining / settings.exchangeRate).round();
          _cashInputCents = secondaryCents;
          _cashController.text = (secondaryCents / 100).toStringAsFixed(2);
        } else {
          _cashInputCents = remaining;
          _cashController.text = (remaining / 100).toStringAsFixed(2);
        }
      } else if (method == PaymentType.card) {
        _cardCents = remaining;
        _cardController.text = (remaining / 100).toStringAsFixed(2);
      } else if (method == PaymentType.transfer) {
        _transferCents = remaining;
        _transferController.text = (remaining / 100).toStringAsFixed(2);
      }
    });
  }

  bool _referencesValid() {
    if (_cardCents > 0 && _cardRefController.text.trim().isEmpty) return false;
    if (_transferCents > 0 && _transferRefController.text.trim().isEmpty) {
      return false;
    }
    return true;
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

  bool _bankAccountsValid(bool useBankAccounts) {
    if (!useBankAccounts) return true;
    if (_cardCents > 0 &&
        (_cardBankAccountId == null || _cardBankAccountId!.isEmpty)) {
      return false;
    }
    if (_transferCents > 0 &&
        (_transferBankAccountId == null || _transferBankAccountId!.isEmpty)) {
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final settings = PaymentCurrencySettings.fromContext(context);
    final useBankAccounts = _useBankAccounts(context);
    final parts = _buildParts(settings);
    final decision = MixedPaymentPolicy.evaluate(
      total: widget.total,
      parts: parts,
    );
    final cashInvalidRate =
        _cashInputCents > 0 && _useSecondaryCurrency && !settings.hasValidExchangeRate;
    final bankAccountsOk = _bankAccountsValid(useBankAccounts);
    final canConfirm =
        decision.allowed && _referencesValid() && bankAccountsOk && !cashInvalidRate;

    return AlertDialog(
      title: const Text('Pago Combinado', textAlign: TextAlign.center),
      contentPadding: const EdgeInsets.all(16),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SummaryBanner(
                total: widget.total,
                assigned: decision.totalAssigned,
                remaining: decision.remainingAmount,
                change: decision.changeAmount,
                primaryCurrency: settings.primaryCurrency,
              ),
              const SizedBox(height: 16),
              _MethodSection(
                title: 'Efectivo',
                icon: Icons.money,
                controller: _cashController,
                prefixText: _useSecondaryCurrency
                    ? '${settings.secondaryCurrency.symbol} '
                    : '${settings.primaryCurrency.symbol} ',
                onFillRemaining: () => _fillRemainingFor(PaymentType.cash, settings),
                onAmountChanged: (cents) => setState(() => _cashInputCents = cents),
                extra: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PaymentCurrencySelector(
                      settings: settings,
                      useSecondary: _useSecondaryCurrency,
                      onChanged: (v) => setState(() => _useSecondaryCurrency = v),
                    ),
                    if (_useSecondaryCurrency &&
                        settings.hasValidExchangeRate &&
                        _cashInputCents > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Equivalente: ${NumberFormatter.formatMoney(_effectiveCashPrimary(settings), settings.primaryCurrency)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _MethodSection(
                title: 'Tarjeta',
                icon: Icons.credit_card,
                controller: _cardController,
                prefixText: '${settings.primaryCurrency.symbol} ',
                onFillRemaining: () => _fillRemainingFor(PaymentType.card, settings),
                onAmountChanged: (cents) => setState(() => _cardCents = cents),
                extra: _cardCents > 0
                    ? _BankReferenceFields(
                        useBankAccounts: useBankAccounts,
                        selectedBankAccountId: _cardBankAccountId,
                        onBankAccountChanged: (acc) =>
                            setState(() => _cardBankAccountId = acc?.id),
                        selectedBank: _cardBank,
                        onBankChanged: (b) => setState(() => _cardBank = b),
                        refController: _cardRefController,
                        onRefChanged: () => setState(() {}),
                      )
                    : null,
              ),
              const SizedBox(height: 12),
              _MethodSection(
                title: 'Transferencia',
                icon: Icons.account_balance,
                controller: _transferController,
                prefixText: '${settings.primaryCurrency.symbol} ',
                onFillRemaining: () => _fillRemainingFor(PaymentType.transfer, settings),
                onAmountChanged: (cents) => setState(() => _transferCents = cents),
                extra: _transferCents > 0
                    ? _BankReferenceFields(
                        useBankAccounts: useBankAccounts,
                        selectedBankAccountId: _transferBankAccountId,
                        onBankAccountChanged: (acc) =>
                            setState(() => _transferBankAccountId = acc?.id),
                        selectedBank: _transferBank,
                        onBankChanged: (b) => setState(() => _transferBank = b),
                        refController: _transferRefController,
                        onRefChanged: () => setState(() {}),
                      )
                    : null,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _observationsController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Observaciones (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (!decision.allowed && decision.reason != null) ...[
                const SizedBox(height: 8),
                Text(
                  decision.reason!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ] else if (decision.allowed && !_referencesValid()) ...[
                const SizedBox(height: 8),
                Text(
                  'Ingresa el número de referencia para tarjeta o transferencia.',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ] else if (decision.allowed && !bankAccountsOk) ...[
                const SizedBox(height: 8),
                Text(
                  'Selecciona una cuenta bancaria para cada pago con tarjeta o transferencia.',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: canConfirm ? () => _confirm(context, settings, parts, decision) : null,
          icon: const Icon(Icons.check_circle_outline),
          label: const Text('Confirmar Pago'),
        ),
      ],
    );
  }

  void _confirm(
    BuildContext context,
    PaymentCurrencySettings settings,
    List<MixedPaymentPart> parts,
    MixedPaymentDecision decision,
  ) {
    final observations = _observationsController.text.trim();
    final obsOrNull = observations.isEmpty ? null : observations;
    final cashDetail = _cashInputCents > 0
        ? buildPaymentDetail(
            useSecondary: _useSecondaryCurrency,
            tenderedCents: _cashInputCents,
            changePrimaryCents: decision.changeAmount,
            settings: settings,
          )
        : null;

    if (decision.resolvedMethod != PaymentType.mixed) {
      final onlyPart = parts.first;
      context.pop(
        TerminalPaymentResult(
          method: onlyPart.method,
          amountReceived: onlyPart.amount,
          reference: onlyPart.bankReference.isEmpty ? null : onlyPart.bankReference,
          bankAccountId: onlyPart.bankAccountId,
          observations: obsOrNull,
          paymentDetail: onlyPart.method == PaymentType.cash ? cashDetail : null,
        ),
      );
      return;
    }

    final enrichedParts = parts.map((p) {
      if (p.method == PaymentType.cash) {
        return MixedPaymentPart(
          method: p.method,
          amount: p.amount,
          paymentDetail: cashDetail,
        );
      }
      return p;
    }).toList();

    context.pop(
      TerminalPaymentResult(
        method: PaymentType.mixed,
        amountReceived: decision.totalAssigned,
        observations: obsOrNull,
        paymentDetail: cashDetail,
        mixedPayments: enrichedParts,
      ),
    );
  }
}

class _SummaryBanner extends StatelessWidget {
  final int total;
  final int assigned;
  final int remaining;
  final int change;
  final AppCurrency primaryCurrency;

  const _SummaryBanner({
    required this.total,
    required this.assigned,
    required this.remaining,
    required this.change,
    required this.primaryCurrency,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _Metric(
            label: 'Total',
            value: NumberFormatter.formatMoney(total, primaryCurrency),
          ),
          _Metric(
            label: 'Asignado',
            value: NumberFormatter.formatMoney(assigned, primaryCurrency),
          ),
          _Metric(
            label: change > 0 ? 'Cambio' : 'Restante',
            value: NumberFormatter.formatMoney(
              change > 0 ? change : remaining,
              primaryCurrency,
            ),
            color: change > 0
                ? Colors.green
                : (remaining > 0 ? theme.colorScheme.error : Colors.green),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _Metric({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
        ),
      ],
    );
  }
}

class _MethodSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final TextEditingController controller;
  final String prefixText;
  final VoidCallback onFillRemaining;
  final ValueChanged<int> onAmountChanged;
  final Widget? extra;

  const _MethodSection({
    required this.title,
    required this.icon,
    required this.controller,
    required this.prefixText,
    required this.onFillRemaining,
    required this.onAmountChanged,
    this.extra,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: onFillRemaining,
                  child: const Text('Restante'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              inputFormatters: [const DecimalTextInputFormatter()],
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Monto $title',
                prefixText: prefixText,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (value) {
                onAmountChanged(
                  NumberFormatter.convertFromDoubleToCents(
                    double.tryParse(value) ?? 0,
                  ),
                );
              },
            ),
            if (extra != null) ...[
              const SizedBox(height: 8),
              extra!,
            ],
          ],
        ),
      ),
    );
  }
}

class _BankReferenceFields extends StatelessWidget {
  final bool useBankAccounts;
  final String? selectedBankAccountId;
  final ValueChanged<BankAccountModel?> onBankAccountChanged;
  final String? selectedBank;
  final ValueChanged<String?> onBankChanged;
  final TextEditingController refController;
  final VoidCallback onRefChanged;

  const _BankReferenceFields({
    required this.useBankAccounts,
    required this.selectedBankAccountId,
    required this.onBankAccountChanged,
    required this.selectedBank,
    required this.onBankChanged,
    required this.refController,
    required this.onRefChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (useBankAccounts)
          BankAccountSelectorDropdown(
            isCompact: true,
            selectedBankAccountId: selectedBankAccountId,
            onChanged: onBankAccountChanged,
          )
        else
          BankChipsSelector(
            selectedBank: selectedBank,
            onChanged: onBankChanged,
          ),
        const SizedBox(height: 8),
        TextField(
          controller: refController,
          keyboardType: const TextInputType.numberWithOptions(decimal: false),
          inputFormatters: [IntegerTextInputFormatter()],
          decoration: const InputDecoration(
            labelText: 'Número de Referencia',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (_) => onRefChanged(),
        ),
      ],
    );
  }
}
