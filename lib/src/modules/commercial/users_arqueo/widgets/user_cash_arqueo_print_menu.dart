import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/widgets/design_system/app_theme_tokens.dart';
import 'package:toastification/toastification.dart';

/// Menú de impresión reutilizable para las tarjetas de arqueo.
class UserCashArqueoPrintMenu extends StatefulWidget {
  const UserCashArqueoPrintMenu({
    super.key,
    this.onPrintTicket,
    this.onPrintPdf,
  });

  final Future<void> Function()? onPrintTicket;
  final Future<void> Function()? onPrintPdf;

  @override
  State<UserCashArqueoPrintMenu> createState() => _UserCashArqueoPrintMenuState();
}

class _UserCashArqueoPrintMenuState extends State<UserCashArqueoPrintMenu> {
  bool _printing = false;

  Future<void> _handlePrint(String value) async {
    final callback = value == 'ticket' ? widget.onPrintTicket : widget.onPrintPdf;
    if (callback == null) return;

    setState(() => _printing = true);
    try {
      await callback();
    } catch (error) {
      if (!mounted) return;
      toastification.show(
        context: context,
        title: const Text('No fue posible imprimir'),
        description: Text(error.toString()),
        type: ToastificationType.error,
        autoCloseDuration: const Duration(seconds: 4),
      );
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onPrintTicket == null && widget.onPrintPdf == null) {
      return const SizedBox.shrink();
    }

    return PopupMenuButton<String>(
      tooltip: 'Imprimir arqueo',
      enabled: !_printing,
      onSelected: _handlePrint,
      itemBuilder: (context) => [
        if (widget.onPrintTicket != null)
          const PopupMenuItem(
            value: 'ticket',
            child: Text('Ticket térmico'),
          ),
        if (widget.onPrintPdf != null) const PopupMenuItem(value: 'pdf', child: Text('PDF A4')),
      ],
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: _printing
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(
                Icons.print_rounded,
                size: 20,
                color: AppThemeTokens.neutral,
              ),
      ),
    );
  }
}
