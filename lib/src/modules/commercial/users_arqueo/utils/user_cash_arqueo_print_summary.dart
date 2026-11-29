import 'package:kardex_business/kardex_business.dart';

/// Recalcula el resumen que se imprime desde el reporte completo del usuario.
///
/// El resumen del composite puede quedar desactualizado respecto al reporte
/// consultado justo antes de imprimir; el documento debe usar este snapshot.
UserCashArqueoSummary buildUserCashArqueoPrintSummary(TotalsResult result) {
  return UserCashArqueoPolicy.summarize(result);
}
