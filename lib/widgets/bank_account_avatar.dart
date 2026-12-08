import 'package:material_ui/material_ui.dart';
import 'package:kardex_business/kardex_business.dart';

/// Avatar circular para representar un banco del catálogo o personalizado.
///
/// Usa el asset correspondiente en `assets/images/banks/` y hace fallback
/// automático a `Icons.account_balance` cuando es `OTHER` o falta el recurso.
class BankAccountAvatar extends StatelessWidget {
  const BankAccountAvatar({
    super.key,
    required this.bankCode,
    this.radius = 20,
    this.backgroundColor,
    this.iconColor,
  });

  final String bankCode;
  final double radius;
  final Color? backgroundColor;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final iconAsset = BankAccountPolicy.resolveIconAsset(bankCode);
    final bgColor = backgroundColor ?? Colors.indigo.shade50;
    final fgColor = iconColor ?? Colors.indigo.shade700;

    if (iconAsset == null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: bgColor,
        child: Icon(
          Icons.account_balance,
          size: radius * 1.05,
          color: fgColor,
        ),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: bgColor,
      child: ClipOval(
        child: Image.asset(
          iconAsset,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Icon(
            Icons.account_balance,
            size: radius * 1.05,
            color: fgColor,
          ),
        ),
      ),
    );
  }
}
