import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/widgets/user_cash_arqueo_card.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/widgets/user_cash_arqueo_print_menu.dart';
import 'package:kardex_app_front/widgets/design_system/app_theme_tokens.dart';
import 'package:kardex_business/kardex_business.dart';

/// Consolidado del arqueo de todos los usuarios exitosos del día.
class UsersCashArqueoTotalCard extends StatefulWidget {
  const UsersCashArqueoTotalCard({
    super.key,
    required this.summary,
    required this.successCount,
    this.errorCount = 0,
    this.loadingCount = 0,
    this.onPrintTicket,
    this.onPrintPdf,
  });

  final UserCashArqueoSummary summary;
  final int successCount;
  final int errorCount;
  final int loadingCount;
  final Future<void> Function()? onPrintTicket;
  final Future<void> Function()? onPrintPdf;

  @override
  State<UsersCashArqueoTotalCard> createState() => _UsersCashArqueoTotalCardState();
}

class _UsersCashArqueoTotalCardState extends State<UsersCashArqueoTotalCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final summary = widget.summary;
    final accent = summary.netCash < 0 ? AppThemeTokens.danger : AppThemeTokens.success;

    return Container(
      decoration: BoxDecoration(
        color: AppThemeTokens.cardBg,
        borderRadius: AppThemeTokens.borderRadiusLg,
        border: Border.all(
          color: AppThemeTokens.info.withValues(alpha: 0.28),
        ),
        boxShadow: AppThemeTokens.subtleCardShadow(accent: AppThemeTokens.info),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            key: const Key('users_cash_arqueo_total_header'),
            decoration: BoxDecoration(
              color: AppThemeTokens.info.withValues(alpha: 0.08),
            ),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppThemeTokens.info.withValues(alpha: 0.14),
                    borderRadius: AppThemeTokens.borderRadiusMd,
                    border: Border.all(
                      color: AppThemeTokens.info.withValues(alpha: 0.28),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.groups_2_outlined,
                    color: AppThemeTokens.info,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total de ${widget.successCount} '
                        '${widget.successCount == 1 ? 'usuario' : 'usuarios'}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      if (widget.errorCount > 0 || widget.loadingCount > 0)
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (widget.errorCount > 0)
                              _StatusCounter(
                                icon: Icons.error_outline_rounded,
                                label: '${widget.errorCount} con error',
                                color: AppThemeTokens.danger,
                              ),
                            if (widget.loadingCount > 0)
                              _StatusCounter(
                                icon: Icons.autorenew_rounded,
                                label: '${widget.loadingCount} recalculando',
                                color: AppThemeTokens.warning,
                              ),
                          ],
                        )
                      else
                        const Text(
                          'Consolidado del día',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppThemeTokens.neutral,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCounter extends StatelessWidget {
  const _StatusCounter({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: AppThemeTokens.borderRadiusFull,
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
