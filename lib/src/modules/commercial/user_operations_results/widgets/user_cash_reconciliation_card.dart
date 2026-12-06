import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Tarjeta superior de "Arqueo y Resultados por Usuario" que muestra el total
/// de efectivo esperado y permite ingresar el efectivo contado para verificar
/// si cuadra, sobra o falta.
class UserCashReconciliationCard extends StatelessWidget {
  const UserCashReconciliationCard({
    super.key,
    required this.result,
    required this.countedCash,
    required this.onCountedCashChanged,
    this.onOpenCashCounter,
  });

  final TotalsResult result;
  final int? countedCash;
  final ValueChanged<int?> onCountedCashChanged;
  final VoidCallback? onOpenCashCounter;

  @override
  Widget build(BuildContext context) {
    final breakdown = UserCashArqueoPolicy.expectedCashBreakdown(result);
    final expectedCash = breakdown.expectedCash;
    // El saldo inicial se muestra en su propio chip; "Mov. netos" debe
    // reflejar solo las entradas regulares para no duplicarlo en el desglose.
    final netMovements =
        breakdown.regularCashInTotal - breakdown.cashOutTotal;
    final accent =
        expectedCash < 0 ? AppThemeTokens.danger : AppThemeTokens.success;

    return Container(
      decoration: BoxDecoration(
        color: AppThemeTokens.cardBg,
        borderRadius: AppThemeTokens.borderRadiusLg,
        border: Border.all(color: accent.withValues(alpha: 0.28)),
        boxShadow: AppThemeTokens.subtleCardShadow(accent: accent),
      ),
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 740;
          final expectedBlock = _ExpectedCashSummary(
            expectedCash: expectedCash,
            cashInvoicesTotal: breakdown.cashInvoicesTotal,
            cashReceiptsTotal: breakdown.cashReceiptsTotal,
            initialBalanceTotal: breakdown.initialBalanceTotal,
            netMovements: netMovements,
            devolutionTotal: breakdown.devolutionTotal,
            accent: accent,
          );
          final inputBlock = CashReconciliationInput(
            expectedCash: expectedCash,
            countedCash: countedCash,
            onCountedCashChanged: onCountedCashChanged,
            onOpenCashCounter: onOpenCashCounter,
            labelText: 'Efectivo contado en caja',
          );

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 5, child: expectedBlock),
                const SizedBox(width: 20),
                Container(
                  width: 1,
                  height: 76,
                  color: AppThemeTokens.borderLight,
                ),
                const SizedBox(width: 20),
                Expanded(flex: 6, child: inputBlock),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              expectedBlock,
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: AppThemeTokens.borderLight),
              ),
              inputBlock,
            ],
          );
        },
      ),
    );
  }
}

class _ExpectedCashSummary extends StatelessWidget {
  const _ExpectedCashSummary({
    required this.expectedCash,
    required this.cashInvoicesTotal,
    required this.cashReceiptsTotal,
    required this.initialBalanceTotal,
    required this.netMovements,
    required this.devolutionTotal,
    required this.accent,
  });

  final int expectedCash;
  final int cashInvoicesTotal;
  final int cashReceiptsTotal;
  final int initialBalanceTotal;
  final int netMovements;
  final int devolutionTotal;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final movSign = netMovements > 0 ? '+' : '';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: AppThemeTokens.borderRadiusMd,
            border: Border.all(color: accent.withValues(alpha: 0.25)),
          ),
          alignment: Alignment.center,
          child: Icon(Icons.payments_rounded, color: accent, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Total de Efectivo Esperado',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppThemeTokens.neutral,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                NumberFormatter.convertToMoneyLike(expectedCash),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: accent,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  _MiniChip(
                    label:
                        'Facturas: ${NumberFormatter.convertToMoneyLike(cashInvoicesTotal)}',
                  ),
                  _MiniChip(
                    label:
                        'Abonos: ${NumberFormatter.convertToMoneyLike(cashReceiptsTotal)}',
                  ),
                  if (initialBalanceTotal > 0)
                    _MiniChip(
                      label:
                          'Saldo inicial: ${NumberFormatter.convertToMoneyLike(initialBalanceTotal)}',
                    ),
                  _MiniChip(
                    label:
                        'Mov. netos: $movSign${NumberFormatter.convertToMoneyLike(netMovements)}',
                  ),
                  if (devolutionTotal > 0)
                    _MiniChip(
                      label:
                          'Devoluciones: -${NumberFormatter.convertToMoneyLike(devolutionTotal)}',
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: AppThemeTokens.neutral,
      ),
    );
  }
}
