/// Motivos por los que un movimiento de caja no puede anularse.
enum CashMovementDeletionError {
  /// No se pudo resolver el usuario autenticado.
  missingAuthUser,

  /// El movimiento pertenece a un turno que ya no está abierto en la sucursal.
  shiftNotOpen,

  /// El usuario no es el creador, ni `root`, ni tiene rol `Admin`.
  notOwnerOrAdmin,
}

/// Resultado puro de evaluar la anulación de un movimiento de caja.
class CashMovementDeletionDecision {
  const CashMovementDeletionDecision.allowed()
    : allowed = true,
      error = null;

  const CashMovementDeletionDecision.denied(this.error) : allowed = false;

  final bool allowed;
  final CashMovementDeletionError? error;

  String? get reason {
    switch (error) {
      case null:
        return null;
      case CashMovementDeletionError.missingAuthUser:
        return 'No hay un usuario autenticado para anular el movimiento.';
      case CashMovementDeletionError.shiftNotOpen:
        return 'El turno del movimiento no está abierto en la sucursal actual.';
      case CashMovementDeletionError.notOwnerOrAdmin:
        return 'Solo el creador del movimiento, un rol Admin o el usuario root pueden anularlo.';
    }
  }
}

/// Reglas puras de los movimientos de caja.
///
/// Refleja la regla del backend: un movimiento con turno solo se anula mientras
/// el turno siga abierto en la sucursal; uno sin turno puede anularlo su
/// creador, el usuario `root` o un rol `Admin`.
class CashMovementPolicy {
  const CashMovementPolicy();

  /// Indica si el movimiento está vinculado a un turno real.
  static bool hasShift(String? shiftId) {
    return shiftId != null && shiftId.trim().isNotEmpty;
  }

  CashMovementDeletionDecision deletionDecision({
    required String? authUserId,
    required String? authUserRole,
    required String? createdById,
    required String? shiftId,
    required bool isShiftOpen,
  }) {
    if (hasShift(shiftId)) {
      return isShiftOpen
          ? const CashMovementDeletionDecision.allowed()
          : const CashMovementDeletionDecision.denied(
              CashMovementDeletionError.shiftNotOpen,
            );
    }

    if (authUserId == null) {
      return const CashMovementDeletionDecision.denied(
        CashMovementDeletionError.missingAuthUser,
      );
    }

    if (authUserId == createdById ||
        authUserId == 'root' ||
        authUserRole == 'Admin') {
      return const CashMovementDeletionDecision.allowed();
    }

    return const CashMovementDeletionDecision.denied(
      CashMovementDeletionError.notOwnerOrAdmin,
    );
  }
}
