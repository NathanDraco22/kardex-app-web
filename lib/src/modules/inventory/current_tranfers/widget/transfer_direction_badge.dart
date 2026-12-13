import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Indica visualmente con una flecha si la transferencia egresa (enviada) o
/// ingresa (recibida) respecto a la sucursal activa.
class TransferDirectionBadge extends StatelessWidget {
  const TransferDirectionBadge({
    super.key,
    required this.isOutgoing,
    this.compact = false,
  });

  final bool isOutgoing;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final fgColor = isOutgoing ? Colors.deepOrange.shade700 : Colors.teal.shade700;
    final bgColor = isOutgoing ? Colors.orange.shade50 : Colors.teal.shade50;
    final borderColor = isOutgoing ? Colors.orange.shade200 : Colors.teal.shade200;
    final icon = isOutgoing ? Icons.call_made_rounded : Icons.call_received_rounded;
    final label = isOutgoing ? 'Enviado' : 'Recibido';

    return Tooltip(
      message: isOutgoing ? 'Egreso (enviado a otra sucursal)' : 'Ingreso (recibido en esta sucursal)',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 6 : 8,
          vertical: compact ? 3 : 4,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: compact ? 14 : 16, color: fgColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: fgColor,
                fontSize: compact ? 11 : 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Resuelve el nombre legible de la sucursal contraparte de una transferencia.
String resolveCounterpartyBranchName(TransferInDb transfer, String currentBranchId) {
  final isOutgoing = transfer.origin == currentBranchId;
  final targetId = isOutgoing ? transfer.destination : transfer.origin;
  final cachedName = isOutgoing ? transfer.destinationName : transfer.originName;
  if (cachedName.trim().isNotEmpty) {
    return cachedName;
  }
  try {
    return getIt<AuthCubit>().getBranchById(targetId).name;
  } catch (_) {
    return 'Desconocido ($targetId)';
  }
}
