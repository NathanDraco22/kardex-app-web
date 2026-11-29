# Observaciones: Vencimiento/Lote y UID

Documento de seguimiento de la funcionalidad transversal de **Vencimiento/Lote informativos** e **Identificador Único (UID)** en ventas. La implementación principal está descrita en [`modules/commercial.md`](./modules/commercial.md#28-seguimiento-de-vencimientolote-y-uid-transversal), [`modules/settings.md`](./modules/settings.md) y [`modules/product_catalog.md`](./modules/product_catalog.md).

> **Estado:** los hallazgos CRÍTICOS y ALTOS de la revisión inicial fueron corregidos y verificados por un revisor independiente. Este documento conserva únicamente los pendientes **MEDIO** y **BAJO** para no perderlos.

---

## 1. Reglas implementadas (resumen)

- `saleUniqueIdMode == none`: comportamiento anterior; Terminal visible, sin UID, sin restricciones y sin líneas UID en documentos.
- `saleUniqueIdMode != none`: Terminal oculta (Home, menú, atajos y ruta directa).
- `uniqueId == ''`: cantidad y bonificación normales.
- `uniqueId != ''`: `quantity == 1`, `bonQuantity == 0`, `conversionFactor == 1`, UID único dentro del documento y mismo producto con otro UID permitido.
- `invoiceExpirationAndBatchMode`: Vencimiento/Lote informativos; `all` solo productos inventariables.
- Sin índices para UID, Lote ni Vencimiento.
- Límites: `uniqueId` 64, `batchCode` 64, `expirationDate` 12 (`MM/yy` o `MM/yyyy`).
- Backend: validación estricta al escribir y modelos `*InDb` tolerantes para lectura histórica.
- Nota de crédito, devolución, visores y PDFs copian/muestran los campos, omitiendo valores vacíos.

---

## 2. Pendientes MEDIO

| ID | Observación | Impacto | Referencia |
| :--- | :--- | :--- | :--- |
| M1 | Con `showBasicUnit = false` no se ofrece la acción “Usar 1 unidad base”; solo queda “Quitar UID”. | El usuario no puede conservar el UID y pasar a base desde ese producto; debe descartar el UID o cancelar. | `lib/widgets/dialogs/search_products/widgets/product_sale_tracking_fields.dart` |
| M2 | La selección y confirmación de devoluciones y notas de crédito no muestran Vencimiento/Lote/UID antes de confirmar. | Dos líneas del mismo producto con UID distinto son indistinguibles en la selección; el usuario puede devolver la línea equivocada. | `devolutions/.../content_section.dart`, `client_devolution/.../content_section.dart`, `create_credit_note_dialog.dart` |
| M3 | La UI de venta acepta solo `MM/yy`, mientras el backend permite `MM/yyyy`. | Un documento creado por API con año de 4 dígitos no se puede editar/aceptar desde el diálogo hasta cambiarlo a 2 dígitos. | `product_sale_tracking_fields.dart`, `sale_item.py` |
| M4 | No hay drop/migración del índice residual `saleItems.uniqueId` en bases que ejecutaron una versión anterior. | Un índice residual agrega costo de escritura; si fuera único, bloquearía el mismo UID en documentos distintos. `GEMINI.md` ya está corregido; falta la migración de BD. | `invoices_collection.py` |
| M5 | El backend no compara el UID devuelto contra el UID de la línea original de la factura. | Desde la UI se copia bien, pero vía API/script se podría devolver el mismo producto y cantidad con otro UID, afectando la trazabilidad del serial. | `devolution_register.py` (`_validate_returned_quantities`) |

---

## 3. Pendientes BAJO

| ID | Observación | Impacto |
| :--- | :--- | :--- |
| B1 | Varios textos hardcodean “UID” aunque `saleUniqueIdLabel` sea configurable (`IMEI`, `Serie`, etc.). | Confusión menor en ayudas y mensajes de error. |
| B2 | La advertencia de producto menciona “Lote y Vencimiento” aunque `invoiceExpirationAndBatchMode == none`. | El usuario puede buscar campos que no están disponibles en venta. |
| B3 | La cobertura de tests legacy valida `SaleItem`, pero no instancia todos los modelos `*InDb`. | Una regresión que vuelva a poner validadores estrictos en las clases `Base*` no sería detectada. |
| B4 | Un documento histórico inválido (UID con factor 6, 0+1, etc.) se puede leer, pero no facturar/convertir hasta corregirlo. | Si existen datos beta con esas combinaciones, requieren migración o corrección manual. |
| B5 | Al reordenar accesos directos, los shortcuts ocultos se reinsertan al final. | Si el POS se reactiva, puede reaparecer en otra posición. No afecta la funcionalidad. |

---

## 4. Fallo preexistente ajeno

`kardex-server/test/test_policies_public_api.py` falla porque `CashMovementPolicy` está exportada en `kardex.core.policies.__all__` pero no en `EXPECTED_MODULES`. No hay diff relacionado con Vencimiento/Lote/UID; el último cambio de esa área es `a87da31 added cash deletion`.

---

## 5. Referencias

- [`modules/commercial.md`](./modules/commercial.md#28-seguimiento-de-vencimientolote-y-uid-transversal)
- [`modules/settings.md`](./modules/settings.md)
- [`modules/product_catalog.md`](./modules/product_catalog.md)
- [`GEMINI.md`](../GEMINI.md)
