import 'package:material_ui/material_ui.dart';
import 'package:kardex_business/kardex_business.dart';

class PurchaseEntryStatusChip extends StatelessWidget {
  const PurchaseEntryStatusChip({
    super.key,
    required this.status,
    this.compact = false,
  });

  final PurchaseEntryStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (color, background, icon) = switch (status) {
      PurchaseEntryStatus.pending => (
          Colors.amber.shade900,
          Colors.amber.shade50,
          Icons.schedule_rounded,
        ),
      PurchaseEntryStatus.approved => (
          Colors.green.shade800,
          Colors.green.shade50,
          Icons.check_circle_outline_rounded,
        ),
      PurchaseEntryStatus.cancelled => (
          Colors.red.shade800,
          Colors.red.shade50,
          Icons.cancel_outlined,
        ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 12 : 14, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              status.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 10.5 : 11.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
