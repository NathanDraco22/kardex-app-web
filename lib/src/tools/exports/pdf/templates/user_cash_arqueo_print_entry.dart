import 'package:kardex_business/kardex_business.dart';

/// Datos mínimos de un usuario para imprimir el arqueo consolidado.
///
/// Vive en `tools` para que las plantillas y printers no dependan del cubit.
class UserCashArqueoPrintEntry {
  const UserCashArqueoPrintEntry({
    required this.user,
    required this.summary,
    this.countedCash,
  });

  final UserInDb user;
  final UserCashArqueoSummary summary;
  final int? countedCash;
}
