/// Resultado puro de evaluar una regla de autorización sobre sucursales.
class BranchPolicyDecision {
  const BranchPolicyDecision.allowed() : allowed = true, reason = null;

  const BranchPolicyDecision.denied(this.reason) : allowed = false;

  final bool allowed;
  final String? reason;
}

/// Reglas puras de autorización sobre sucursales.
///
/// Refleja la regla del backend: solo el usuario `root` puede crear
/// sucursales y cambiar su carácter comercial (`isCommerce`). Enviar el mismo
/// valor actual no cuenta como cambio, para que el resto de los datos siga
/// siendo editable por usuarios autorizados.
class BranchPolicy {
  const BranchPolicy();

  static const String rootUserId = 'root';

  bool isRootUser(String? authUserId) => authUserId == rootUserId;

  BranchPolicyDecision creationDecision({required String? authUserId}) {
    if (isRootUser(authUserId)) {
      return const BranchPolicyDecision.allowed();
    }
    return const BranchPolicyDecision.denied(
      'Solo el usuario root puede crear sucursales.',
    );
  }

  BranchPolicyDecision commerceChangeDecision({
    required String? authUserId,
    required bool currentIsCommerce,
    required bool? requestedIsCommerce,
  }) {
    if (requestedIsCommerce == null ||
        requestedIsCommerce == currentIsCommerce) {
      return const BranchPolicyDecision.allowed();
    }
    if (isRootUser(authUserId)) {
      return const BranchPolicyDecision.allowed();
    }
    return const BranchPolicyDecision.denied(
      'Solo el usuario root puede cambiar una sucursal de comercial a no '
      'comercial (o viceversa).',
    );
  }
}
