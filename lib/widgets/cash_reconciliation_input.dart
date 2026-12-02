import 'package:kardex_app_front/src/tools/input_formatters.dart';
import 'package:kardex_app_front/widgets/design_system/app_theme_tokens.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Banner que muestra si el efectivo contado cuadra, sobra o falta.
class CashReconciliationBanner extends StatelessWidget {
  const CashReconciliationBanner({
    super.key,
    required this.reconciliation,
    this.compact = false,
  });

  final CashReconciliationResult reconciliation;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final IconData icon;
    final String label;

    switch (reconciliation.status) {
      case CashReconciliationStatus.exact:
        color = AppThemeTokens.success;
        icon = Icons.check_circle_outline_rounded;
        label = 'Cuadre exacto';
      case CashReconciliationStatus.surplus:
        color = AppThemeTokens.indigo;
        icon = Icons.trending_up_rounded;
        label =
            '+${NumberFormatter.convertToMoneyLike(reconciliation.difference)}';
      case CashReconciliationStatus.shortage:
        color = AppThemeTokens.danger;
        icon = Icons.warning_amber_rounded;
        label =
            '-${NumberFormatter.convertToMoneyLike(reconciliation.difference.abs())}';
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: compact ? 18 : 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: compact ? 12.5 : 13.5,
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

/// Campo de efectivo contado con indicador inmediato de cuadre, sobrante o faltante.
class CashReconciliationInput extends StatefulWidget {
  const CashReconciliationInput({
    super.key,
    required this.expectedCash,
    required this.countedCash,
    required this.onCountedCashChanged,
    this.onOpenCashCounter,
    this.compact = false,
    this.labelText = 'Efectivo contado',
    this.emptyHint =
        'Ingresa el efectivo contado para verificar si sobra o falta.',
  });

  final int expectedCash;
  final int? countedCash;
  final ValueChanged<int?> onCountedCashChanged;
  final VoidCallback? onOpenCashCounter;
  final bool compact;
  final String labelText;
  final String emptyHint;

  @override
  State<CashReconciliationInput> createState() =>
      _CashReconciliationInputState();
}

class _CashReconciliationInputState extends State<CashReconciliationInput> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: _formatCentsForInput(widget.countedCash),
    );
  }

  @override
  void didUpdateWidget(covariant CashReconciliationInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.countedCash != oldWidget.countedCash) {
      final currentParsed =
          UserCashArqueoPolicy.parseCountedAmountToCents(_controller.text);
      if (widget.countedCash == null) {
        if (_controller.text.isNotEmpty) {
          _controller.clear();
        }
      } else if (currentParsed != widget.countedCash) {
        final formatted = _formatCentsForInput(widget.countedCash);
        _controller.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatCentsForInput(int? cents) {
    if (cents == null) return '';
    return (cents / 100.0).toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final counted = widget.countedCash;
    final reconciliation = counted == null
        ? null
        : UserCashArqueoPolicy.reconcileCash(
            expectedCash: widget.expectedCash,
            countedCash: counted,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: const [DecimalTextInputFormatter()],
                onChanged: (value) {
                  widget.onCountedCashChanged(
                    UserCashArqueoPolicy.parseCountedAmountToCents(value),
                  );
                },
                decoration: InputDecoration(
                  isDense: widget.compact,
                  labelText: widget.labelText,
                  hintText: '0.00',
                  prefixIcon: Icon(
                    Icons.payments_outlined,
                    size: widget.compact ? 18 : 20,
                  ),
                  prefixText: '${NumberFormatter.currencySymbol} ',
                  suffixIcon: _controller.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Limpiar monto',
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _controller.clear();
                            widget.onCountedCashChanged(null);
                          },
                        )
                      : null,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: widget.compact ? 10 : 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            if (widget.onOpenCashCounter != null) ...[
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: widget.onOpenCashCounter,
                icon: const Icon(Icons.calculate_outlined, size: 18),
                label: Text(widget.compact ? 'Contar' : 'Contar Billetes'),
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.compact ? 10 : 14,
                    vertical: widget.compact ? 12 : 15,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        if (reconciliation != null)
          CashReconciliationBanner(
            reconciliation: reconciliation,
            compact: widget.compact,
          )
        else
          Text(
            widget.emptyHint,
            style: TextStyle(
              fontSize: widget.compact ? 11.5 : 12,
              color: AppThemeTokens.neutral,
            ),
          ),
      ],
    );
  }
}
