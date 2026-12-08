import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/cubit/read_users_arqueo_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/widgets/user_cash_arqueo_print_menu.dart';
import 'package:kardex_app_front/src/modules/finance/range_finance_report/widgets/bank_breakdown_sublist.dart';
import 'package:kardex_app_front/src/tools/bank_breakdown_helper.dart';
import 'package:kardex_app_front/widgets/cash_reconciliation_input.dart';
import 'package:kardex_app_front/widgets/design_system/app_theme_tokens.dart';
import 'package:kardex_business/kardex_business.dart';

/// Tarjeta de arqueo de efectivo de un usuario.
///
/// La fila "Dinero en Efectivo" se expande para mostrar el desglose que
/// compone el neto del día.
class UserCashArqueoCard extends StatefulWidget {
  const UserCashArqueoCard({
    super.key,
    required this.entry,
    this.countedCash,
    this.onCountedCashChanged,
    this.onRetry,
    this.onPrintTicket,
    this.onPrintPdf,
  });

  final UsersArqueoEntry entry;
  final int? countedCash;
  final ValueChanged<int?>? onCountedCashChanged;
  final VoidCallback? onRetry;
  final Future<void> Function()? onPrintTicket;
  final Future<void> Function()? onPrintPdf;

  @override
  State<UserCashArqueoCard> createState() => _UserCashArqueoCardState();
}

class _UserCashArqueoCardState extends State<UserCashArqueoCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final user = entry.user;

    if (entry.isLoading) {
      return _BaseCard(
        child: SizedBox(
          height: 120,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                ),
                const SizedBox(height: 12),
                Text(
                  'Calculando arqueo de ${user.username}...',
                  style: const TextStyle(
                    color: AppThemeTokens.neutral,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (entry.hasError) {
      return _ErrorContent(
        username: user.username,
        role: _roleLabel(user),
        error: entry.error ?? 'Error desconocido',
        onRetry: widget.onRetry,
      );
    }

    final summary = entry.summary;
    if (summary == null) {
      return const SizedBox.shrink();
    }

    final accent = summary.netCash < 0 ? AppThemeTokens.danger : AppThemeTokens.success;

    return _BaseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                _UserAvatar(username: user.username, accent: accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _roleLabel(user),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppThemeTokens.neutral,
                        ),
                      ),
                    ],
                  ),
                ),
                UserCashArqueoNetBadge(netCash: summary.netCash),
                if (widget.onPrintTicket != null || widget.onPrintPdf != null) ...[
                  const SizedBox(width: 4),
                  UserCashArqueoPrintMenu(
                    onPrintTicket: widget.onPrintTicket,
                    onPrintPdf: widget.onPrintPdf,
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1, color: AppThemeTokens.borderLight),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                UserCashArqueoCashHeaderRow(
                  netCash: summary.netCash,
                  accent: accent,
                  isExpanded: _expanded,
                  onTap: () => setState(() => _expanded = !_expanded),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeInOutCubic,
                  alignment: Alignment.topCenter,
                  child: _expanded
                      ? Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: UserCashArqueoBreakdown(summary: summary),
                        )
                      : const SizedBox.shrink(),
                ),
                if (summary.initialBalanceTotal > 0) ...[
                  const SizedBox(height: 8),
                  UserCashArqueoInitialBalanceBanner(
                    amount: summary.initialBalanceTotal,
                    count: summary.initialBalanceCount,
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: UserCashArqueoMovementTile(
                        label: 'Entradas de Caja',
                        amount: summary.regularCashInMovementsTotal,
                        count:
                            summary.cashInMovementsCount -
                            summary.initialBalanceCount,
                        accent: AppThemeTokens.success,
                        icon: Icons.south_west_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: UserCashArqueoMovementTile(
                        label: 'Salidas de Caja',
                        amount: summary.cashOutMovementsTotal,
                        count: summary.cashOutMovementsCount,
                        accent: AppThemeTokens.danger,
                        icon: Icons.north_east_rounded,
                      ),
                    ),
                  ],
                ),
                if (widget.onCountedCashChanged != null) ...[
                  const SizedBox(height: 10),
                  CashReconciliationInput(
                    expectedCash: summary.netCash,
                    countedCash: widget.countedCash,
                    onCountedCashChanged: widget.onCountedCashChanged!,
                    compact: true,
                    labelText: 'Efectivo contado',
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _roleLabel(UserInDb user) {
    if (user is UserInDbWithRole) {
      return user.userRole.name;
    }
    return user.role;
  }
}

class _BaseCard extends StatelessWidget {
  const _BaseCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppThemeTokens.cardBg,
        borderRadius: AppThemeTokens.borderRadiusLg,
        border: Border.all(color: AppThemeTokens.borderLight),
        boxShadow: AppThemeTokens.subtleCardShadow(),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _UserAvatar extends StatelessWidget {
  const _UserAvatar({required this.username, required this.accent});

  final String username;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final name = username.trim();
    final initial = name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.20),
            accent.withValues(alpha: 0.08),
          ],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: accent,
          fontWeight: FontWeight.w800,
          fontSize: 18,
        ),
      ),
    );
  }
}

class UserCashArqueoNetBadge extends StatelessWidget {
  const UserCashArqueoNetBadge({super.key, required this.netCash});

  final int netCash;

  @override
  Widget build(BuildContext context) {
    final isNegative = netCash < 0;
    final accent = isNegative ? AppThemeTokens.danger : AppThemeTokens.success;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: AppThemeTokens.borderRadiusFull,
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isNegative ? Icons.trending_down_rounded : Icons.trending_up_rounded,
            size: 14,
            color: accent,
          ),
          const SizedBox(width: 4),
          Text(
            'Neto',
            style: TextStyle(
              color: accent,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class UserCashArqueoCashHeaderRow extends StatelessWidget {
  const UserCashArqueoCashHeaderRow({
    super.key,
    required this.netCash,
    required this.accent,
    required this.isExpanded,
    required this.onTap,
  });

  final int netCash;
  final Color accent;
  final bool isExpanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppThemeTokens.borderRadiusMd,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.06),
            borderRadius: AppThemeTokens.borderRadiusMd,
            border: Border.all(color: accent.withValues(alpha: 0.16)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: AppThemeTokens.borderRadiusSm,
                ),
                child: Icon(
                  Icons.account_balance_wallet_rounded,
                  size: 20,
                  color: accent,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dinero en Efectivo',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Toca para ver el desglose',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppThemeTokens.neutral,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                NumberFormatter.convertToMoneyLike(netCash),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: accent,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(width: 4),
              AnimatedRotation(
                turns: isExpanded ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class UserCashArqueoBreakdown extends StatelessWidget {
  const UserCashArqueoBreakdown({super.key, required this.summary});

  final UserCashArqueoSummary summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppThemeTokens.surfaceLight,
        borderRadius: AppThemeTokens.borderRadiusMd,
        border: Border.all(color: AppThemeTokens.borderLight),
      ),
      child: Column(
        children: [
          _BreakdownRow(
            icon: Icons.receipt_long_rounded,
            label: 'Facturas de contado',
            count: summary.cashInvoicesCount,
            amount: summary.cashInvoicesTotal,
            accent: AppThemeTokens.info,
          ),
          _BreakdownRow(
            icon: Icons.payments_rounded,
            label: 'Abonos de contado',
            count: summary.cashReceiptsCount,
            amount: summary.cashReceiptsTotal,
            accent: AppThemeTokens.indigo,
          ),
          if (summary.initialBalanceTotal > 0)
            _BreakdownRow(
              icon: Icons.savings_rounded,
              label: 'Saldo inicial',
              count: summary.initialBalanceCount,
              amount: summary.initialBalanceTotal,
              accent: AppThemeTokens.info,
            ),
          _BreakdownRow(
            icon: Icons.south_west_rounded,
            label: 'Entradas de caja',
            count:
                summary.cashInMovementsCount - summary.initialBalanceCount,
            amount: summary.regularCashInMovementsTotal,
            accent: AppThemeTokens.success,
          ),
          _BreakdownRow(
            icon: Icons.north_east_rounded,
            label: 'Salidas de caja',
            count: summary.cashOutMovementsCount,
            amount: summary.cashOutMovementsTotal,
            accent: AppThemeTokens.warning,
            isNegative: true,
          ),
          _BreakdownRow(
            icon: Icons.assignment_return_rounded,
            label: 'Devoluciones confirmadas',
            count: summary.devolutionCount,
            amount: summary.devolutionTotal,
            accent: AppThemeTokens.danger,
            isNegative: true,
          ),
          _BreakdownRow(
            icon: Icons.credit_card_rounded,
            label: 'Facturas con tarjeta',
            count: summary.cardInvoicesCount,
            amount: summary.cardInvoicesTotal,
            accent: AppThemeTokens.info,
            isNegative: false,
          ),
          if (summary.cardByBank.isNotEmpty)
            BankBreakdownSublist(
              entries: entriesFromBankBreakdownItems(summary.cardByBank),
            ),
          _BreakdownRow(
            icon: Icons.account_balance_rounded,
            label: 'Facturas por transferencia',
            count: summary.transferInvoicesCount,
            amount: summary.transferInvoicesTotal,
            accent: AppThemeTokens.info,
            isNegative: false,
          ),
          if (summary.transferByBank.isNotEmpty)
            BankBreakdownSublist(
              entries: entriesFromBankBreakdownItems(summary.transferByBank),
            ),
          _BreakdownRow(
            icon: Icons.summarize_rounded,
            label: 'Total (efectivo + tarjetas + transferencias)',
            count: summary.cashInvoicesCount +
                summary.cardInvoicesCount +
                summary.transferInvoicesCount,
            amount: summary.totalGeneral,
            accent: AppThemeTokens.success,
            isNegative: false,
          ),
          _BreakdownRow(
            icon: Icons.request_quote_rounded,
            label: 'Facturas a crédito',
            count: summary.creditInvoicesCount,
            amount: summary.creditInvoicesTotal,
            accent: AppThemeTokens.indigo,
            isNegative: false,
          ),
          _BreakdownRow(
            icon: Icons.credit_score_rounded,
            label: 'Notas de crédito',
            count: summary.creditNoteCount,
            amount: summary.creditNoteTotal,
            accent: AppThemeTokens.purple,
            isNegative: false,
            showDivider: false,
          ),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.icon,
    required this.label,
    required this.count,
    required this.amount,
    required this.accent,
    this.isNegative = false,
    this.showDivider = true,
  });

  final IconData icon;
  final String label;
  final int count;
  final int amount;
  final Color accent;
  final bool isNegative;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final amountColor = isNegative ? AppThemeTokens.danger : accent;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              Icon(icon, size: 17, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF334155),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppThemeTokens.borderLight.withValues(alpha: 0.7),
                  borderRadius: AppThemeTokens.borderRadiusFull,
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppThemeTokens.neutral,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${isNegative ? '-' : ''}${NumberFormatter.convertToMoneyLike(amount)}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: amountColor,
                ),
              ),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1, color: AppThemeTokens.borderLight),
      ],
    );
  }
}

class UserCashArqueoMovementTile extends StatelessWidget {
  const UserCashArqueoMovementTile({
    super.key,
    required this.label,
    required this.amount,
    required this.count,
    required this.accent,
    required this.icon,
  });

  final String label;
  final int amount;
  final int count;
  final Color accent;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        borderRadius: AppThemeTokens.borderRadiusMd,
        border: Border.all(color: accent.withValues(alpha: 0.14)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppThemeTokens.neutral,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  NumberFormatter.convertToMoneyLike(amount),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: accent.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }
}

class UserCashArqueoInitialBalanceBanner extends StatelessWidget {
  const UserCashArqueoInitialBalanceBanner({
    super.key,
    required this.amount,
    required this.count,
  });

  final int amount;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppThemeTokens.info.withValues(alpha: 0.08),
        borderRadius: AppThemeTokens.borderRadiusMd,
        border: Border.all(color: AppThemeTokens.info.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.savings_rounded,
            size: 18,
            color: AppThemeTokens.info,
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Saldo inicial',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF334155),
              ),
            ),
          ),
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppThemeTokens.neutral,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            NumberFormatter.convertToMoneyLike(amount),
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppThemeTokens.info,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorContent extends StatelessWidget {
  const _ErrorContent({
    required this.username,
    required this.role,
    required this.error,
    this.onRetry,
  });

  final String username;
  final String role;
  final String error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return _BaseCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: AppThemeTokens.danger,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    username,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                Text(
                  role,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppThemeTokens.neutral,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'No se pudo cargar el arqueo: $error',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AppThemeTokens.danger,
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reintentar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
