import 'package:kardex_business/src/domain/models/client/client_model.dart';

/// Decide si un cliente impone un nivel de precio preferencial.
///
/// La preferencia solo existe cuando la función global está activa, hay un
/// cliente seleccionado, el cliente tiene [ClientInDb.usePreferredPrice]
/// activo y su `defaultPriceLevel` está entre 1 y [maxPriceLevel]. Si
/// cualquiera de esas condiciones falla, el cliente significa "Sin
/// Preferencia" y el carrito conserva sus precios actuales.
///
/// La policy es pura: no hace I/O, no conoce Flutter y no consulta `getIt`.
final class ClientPricePreferencePolicy {
  const ClientPricePreferencePolicy({
    required this.client,
    required this.enabled,
    this.maxPriceLevel = 4,
  });

  final ClientInDb? client;
  final bool enabled;
  final int maxPriceLevel;

  /// Normaliza la selección de precio de un cliente para el formulario.
  ///
  /// Si no hay preferencia o el nivel no está en `1..maxPriceLevel`, devuelve
  /// "Sin Preferencia" (`false` + nivel `1`). El default `6` permite conservar
  /// preferencias ocultas cuando `useExtraPrices` está apagado; la UI filtra
  /// las opciones visibles.
  static ({bool usePreferredPrice, int defaultPriceLevel}) normalize({
    required bool usePreferredPrice,
    required int defaultPriceLevel,
    int maxPriceLevel = 6,
  }) {
    final validLevel =
        defaultPriceLevel >= 1 && defaultPriceLevel <= maxPriceLevel;
    final effectiveUsePreferredPrice = usePreferredPrice && validLevel;
    return (
      usePreferredPrice: effectiveUsePreferredPrice,
      defaultPriceLevel: effectiveUsePreferredPrice ? defaultPriceLevel : 1,
    );
  }

  bool get hasPreference => preferredPriceLevel != null;

  int? get preferredPriceLevel {
    if (!enabled || client == null) return null;
    if (!client!.usePreferredPrice) return null;
    final level = client!.defaultPriceLevel;
    if (level < 1 || level > maxPriceLevel) return null;
    return level;
  }
}
