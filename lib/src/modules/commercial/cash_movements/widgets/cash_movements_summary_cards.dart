import 'package:kardex_app_front/widgets/design_system/app_theme_tokens.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Totales agregados de una lista de movimientos de caja.
class CashMovementsSummary {
  final int totalIn;
  final int totalOut;
  final int countIn;
  final int countOut;
  final int initialBalanceTotal;
  final int initialBalanceCount;

  const CashMovementsSummary({
    required this.totalIn,
    required this.totalOut,
    required this.countIn,
    required this.countOut,
    this.initialBalanceTotal = 0,
    this.initialBalanceCount = 0,
  });

  /// Neto del período: incluye el saldo inicial como entrada.
  int get net => initialBalanceTotal + totalIn - totalOut;
  int get totalCount => countIn + countOut + initialBalanceCount;

  factory CashMovementsSummary.fromMovements(
    List<ShiftCashMovementInDb> movements,
  ) {
    var totalIn = 0;
    var totalOut = 0;
    var countIn = 0;
    var countOut = 0;
    var initialBalanceTotal = 0;
    var initialBalanceCount = 0;

    for (final movement in movements) {
      if (movement.isDeleted) continue;
      if (CashMovementPolicy.isOpeningBalance(movement)) {
        initialBalanceTotal += movement.amount;
        initialBalanceCount++;
      } else if (movement.type == CashMovementType.inMovement) {
        totalIn += movement.amount;
        countIn++;
      } else {
        totalOut += movement.amount;
        countOut++;
      }
    }

    return CashMovementsSummary(
      totalIn: totalIn,
      totalOut: totalOut,
      countIn: countIn,
      countOut: countOut,
      initialBalanceTotal: initialBalanceTotal,
      initialBalanceCount: initialBalanceCount,
    );
  }
}

/// Tarjetas resumen de entradas, salidas y neto para la vista de movimientos.
class CashMovementsSummaryCards extends StatelessWidget {
  final List<ShiftCashMovementInDb> movements;

  const CashMovementsSummaryCards({
    super.key,
    required this.movements,
  });

  @override
  Widget build(BuildContext context) {
    final summary = CashMovementsSummary.fromMovements(movements);
    final isNetPositive = summary.net >= 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 680;
          final cards = [
            _SummaryTile(
              title: 'Saldo inicial',
              value:
                  '+${NumberFormatter.convertToMoneyLike(summary.initialBalanceTotal)}',
              subtitle: '${summary.initialBalanceCount} mov.',
              color: AppThemeTokens.info,
              icon: Icons.savings_rounded,
            ),
            _SummaryTile(
              title: 'Entradas',
              value: '+${NumberFormatter.convertToMoneyLike(summary.totalIn)}',
              subtitle: '${summary.countIn} mov.',
              color: AppThemeTokens.success,
              icon: Icons.arrow_downward_rounded,
            ),
            _SummaryTile(
              title: 'Salidas',
              value: '-${NumberFormatter.convertToMoneyLike(summary.totalOut)}',
              subtitle: '${summary.countOut} mov.',
              color: AppThemeTokens.danger,
              icon: Icons.arrow_upward_rounded,
            ),
            _SummaryTile(
              title: 'Neto del período',
              value: NumberFormatter.convertToMoneyLike(summary.net),
              subtitle: '${summary.totalCount} total',
              color: isNetPositive
                  ? AppThemeTokens.info
                  : AppThemeTokens.warning,
              icon: Icons.account_balance_wallet_outlined,
            ),
          ];

          if (isCompact) {
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(child: cards[0]),
                    const SizedBox(width: 8),
                    Expanded(child: cards[1]),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: cards[2]),
                    const SizedBox(width: 8),
                    Expanded(child: cards[3]),
                  ],
                ),
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 10),
              Expanded(child: cards[1]),
              const SizedBox(width: 10),
              Expanded(child: cards[2]),
              const SizedBox(width: 10),
              Expanded(child: cards[3]),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color color;
  final IconData icon;

  const _SummaryTile({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: AppThemeTokens.borderRadiusMd,
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: AppThemeTokens.borderRadiusSm,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11,
              color: AppThemeTokens.neutral,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
