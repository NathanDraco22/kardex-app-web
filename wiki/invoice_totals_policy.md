# InvoiceTotalsPolicy — espejo Dart y recálculo de totales

> **Espejo del backend.** La fuente de verdad del algoritmo es `InvoiceTotalsPolicy` en `kardex-server` (`kardex-server/wiki/invoice_totals_policy.md`); esta versión Dart debe mantener exactamente las mismas fórmulas, límites, fallback y desempate.

---

## 1. Objetivo

La policy calcula subtotales de línea, descuentos de línea, descuento global y total de factura sin perder centavos. Trabaja internamente en micro-centavos y devuelve siempre `int` en centavos, por lo que no cambia los modelos ni los contratos HTTP.

Se usa en los flujos nuevos de facturación y en el recálculo de pedidos/cotizaciones. No recalcula documentos históricos ni el IVA fiscal.

---

## 2. Ubicación y contrato

- **Archivo:** `packages/kardex_business/lib/src/core/policies/invoices/invoice_totals_policy.dart`
- **Exportación:** `packages/kardex_business/lib/src/core/core.dart`
- **Pureza:** Dart puro. No importa Flutter, no hace HTTP, no conoce cubits ni repositorios.

### 2.1. Entradas

| Tipo | Campos |
| :--- | :--- |
| `InvoiceLineInput` | `index`, `price`, `quantity`, `priceUnitFactor = 1`, `discountType: DiscountType?`, `discountValue = 0` |
| `InvoiceTotalsInput` | `lines`, `discountType`, `discountValue = 0`, `roundUp = false` |

`index` identifica la línea dentro del documento y se usa para desempatar el reparto de residuales.

### 2.2. Salidas

| Tipo | Campos |
| :--- | :--- |
| `InvoiceLineResult` | `index`, `subTotal`, `totalDiscount`, `total` |
| `InvoiceTotalsResult` | `lines`, `subTotal`, `itemDiscounts`, `itemsNetTotal`, `invoiceDiscount`, `total` |

`InvoiceTotalsResult.totalDiscount` es un getter de conveniencia: `itemDiscounts + invoiceDiscount`.

### 2.3. Invariantes

```text
Σ line.subTotal      = result.subTotal
Σ line.totalDiscount = result.itemDiscounts
Σ line.total         = result.itemsNetTotal
result.total         = result.itemsNetTotal - result.invoiceDiscount
0 ≤ line.totalDiscount ≤ line.subTotal
0 ≤ result.total
```

---

## 3. `InvoiceTotalsInput.fromSaleItems`

Es la vía normal para construir el input desde líneas ya materializadas (`SaleItem`).

### 3.1. Inferencia del descuento solicitado

| Caso | Tipo resultante | Valor |
| :--- | :--- | :--- |
| `item.discountType == DiscountType.percentage` | `percentage` | `item.discountPercentage` |
| `item.discountType == DiscountType.amount` | `amount` | `item.totalDiscount` |
| Sin tipo y `discountPercentage > 0` | `percentage` | `item.discountPercentage` |
| Sin tipo y `totalDiscount > 0` | `amount` | `item.totalDiscount` |
| Sin señales de descuento | `null` | `0` |

### 3.2. Fallback histórico

Si `price <= 0` o `quantity <= 0`, reproduce el fallback del backend:

| Entrada | Precio | Cantidad | Factor |
| :--- | :--- | :--- | :--- |
| `price > 0` y `quantity > 0` | `item.price` | `item.quantity` | `item.priceUnitFactor` |
| En caso contrario | `max(item.subTotal, 0)` | `1` | `1` |

Esto permite normalizar documentos antiguos o líneas incompletas sin inventar precios ni cantidades.

---

## 4. Modos de cálculo

### 4.1. Modo normal (por defecto)

`roundUp = false`. Es el modo de facturas nuevas y de pedidos/cotizaciones.

1. `grossMicros = halfUp(price × quantity × 1_000_000 / factor)`.
2. Descuento de línea:
   - porcentaje: `halfUp(grossMicros × pct / 100)`, con `pct` en `0..100`;
   - monto: `min(max(value, 0) × 1_000_000, grossMicros)`;
   - sin descuento: `0`.
3. Se suman brutos y descuentos, y se redondean una sola vez a centavos.
4. El descuento global se calcula sobre el neto de líneas y se limita a `0..itemsNetTotal`.
5. Los residuales se reparten por **mayor remainder**, con desempate por `index` ascendente.
6. El descuento asignado a una línea nunca supera su subtotal.

La implementación usa `BigInt` para evitar desbordes en multiplicaciones de precios, cantidades y micro-centavos.

### 4.2. Modo legado

`roundUp = true`. Reproduce la bandera histórica `roundUpInvoiceTotals`:

- subtotal de línea hacia arriba a la unidad entera de la moneda;
- descuentos de línea y global hacia abajo a la unidad entera;
- total `max(0, itemsNetTotal - invoiceDiscount)`.

Solo se usa cuando `InvoiceRounding.isEnabled` es `true`. Las órdenes, cotizaciones y el recálculo de `current_proforma` usan modo normal.

### 4.3. Ejemplos

**Tres líneas de 100 con `priceUnitFactor=3`:** `34, 33, 33`; total `100`.

**Tres líneas de 1¢ al 50%:** subtotales `1, 1, 1`; descuentos `1, 1, 0`; totales `0, 0, 1`; total `1`.

**Caso mixto de paridad:** `subTotal=299`, `itemDiscounts=14`, `itemsNetTotal=285`, `invoiceDiscount=14`, `total=271`.

**Modo legado:** línea de `1012` al 10% de descuento de línea y 10% global produce subtotal `1100`, descuento de línea `100`, neto `1000`, descuento global `100`, total `900`.

---

## 5. Integración en la UI

### 5.1. Mixin `InvoiceTotalsRecalculator`

**Archivo:** `lib/src/modules/commercial/shared/invoice_totals_recalculator.dart`

El controlador que lo usa debe exponer:

- `invoiceItems`;
- `invoiceDiscountType`;
- `invoiceDiscountValue`;
- `invoiceRoundingEnabled`.

Y llamar a `recalculateInvoiceTotals()` después de cada mutación que afecte importes, seguido de `notifyListeners()`.

El mixin:

- construye `InvoiceTotalsInput` con `price`, `baseQuantity`, `priceUnitFactor` y el descuento solicitado de cada ítem;
- llama a `InvoiceTotalsPolicy.calculate`;
- guarda el resultado y aplica `applyInvoiceTotals(...)` a cada línea;
- expone `itemsSubTotal`, `itemDiscounts`, `itemsNetTotal`, `invoiceDiscountAmount`, `totalDiscount` y `totalAmount`;
- ofrece `resetInvoiceTotals()` para limpiar overlays.

Los getters usan el resultado de la policy; si todavía no hay recálculo, caen al cálculo local del ítem como compatibilidad.

### 5.2. `CommercialProductResult`

**Archivo:** `lib/widgets/dialogs/models/commercial_product_result.dart`

- `requestedDiscountType` y `requestedDiscountValue` separan el descuento **solicitado** del descuento **calculado**.
- `applyInvoiceTotals({subTotal, totalDiscount, total, iva})` guarda los overlays de la policy.
- `clearInvoiceTotals()` (y `_clearInvoiceTotals()` interno) se ejecuta al cambiar precio, cantidad, unidad o descuento.
- `subTotal`, `totalDiscount` y `total` devuelven el overlay cuando existe; si no, usan el cálculo local.
- `copyWith` no arrastra overlays: una copia vuelve a calcular desde sus datos base.
- `policyIva` es un slot opcional de la capa fiscal; la policy no calcula IVA.

### 5.3. `InvoiceRounding`

**Archivo:** `packages/kardex_business/lib/src/tools/invoice_rounding.dart`

- `configureEnabledResolver(...)` conecta la bandera de `AppSettingsPolicy`.
- `calculateInvoiceTotal(...)` delega en `InvoiceTotalsPolicy` con `roundUp: isEnabled`.
- `projectedInvoiceTotal(...)` devuelve `fallbackTotal` cuando el redondeo está apagado; cuando está activo, calcula con la policy. Se usa en diálogos de pago y conversiones de órdenes/cotizaciones.
- `roundUpToWholeUnit`, `roundDownToWholeUnit` y `rawItemDiscount` siguen existiendo como compatibilidad para `CreateInvoice.ensureCostAndTotal`, que es un método legado y no debe usarse en flujos nuevos.

### 5.4. Puntos de uso

| Flujo | Archivo | Rol |
| :--- | :--- | :--- |
| Terminal de venta | `lib/src/modules/commercial/sale_terminal/view_controller.dart` | Recalcula al agregar, quitar, cambiar precio, cantidad o descuento; overlays en los ítems. |
| Facturas de cliente | `lib/src/modules/commercial/client_invoices/view_controller.dart` | Recalcula líneas y cabecera; respeta el modo legado cuando la bandera está activa. |
| Facturas anónimas web | `lib/src/modules/commercial/anon_invoices/view_controller.dart` | Mismo mixin y overlays. |
| Facturas anónimas móvil | `lib/src/modules/commercial/anon_invoices/mobile/invoice_anon_menu_screen.dart` | `saleItemsWithTotals` construye las líneas ajustadas que se envían al `CreateInvoice`, al total de costo y al cálculo fiscal/pago. |
| Cotizaciones/proformas | `lib/src/modules/commercial/current_proforma/web/invoice_creator/invoice_creator_screen.dart` | `_buildUpdatedOrder` recalcula líneas, `total` y `totalCost` al agregar/editar/eliminar productos. |
| Conversión de pedidos | `lib/src/modules/commercial/current_orders/...` y diálogos de confirmación | Usan `InvoiceRounding.projectedInvoiceTotal` para el total mostrado y el pago. |

### 5.5. Cuándo no usar la policy

- Para leer totales ya persistidos de una factura histórica: se muestran tal cual.
- Para calcular IVA: lo hace la capa fiscal.
- Para `totalCost`: se calcula con el costo de línea (`lineCost`), no con la policy de venta.
- Para aritmética duplicada en una vista: si hace falta un total, se recalcula con el mixin o con `InvoiceTotalsPolicy`, no con fórmulas locales.

---

## 6. Alcance y exclusiones

- **No recalcula IVA:** la policy es previa a impuestos. `applyInvoiceTotals` acepta un `iva` opcional para que la capa fiscal lo superponga, pero la policy no lo calcula ni lo reparte.
- **No cambia tipos:** todo sigue siendo `int` en centavos; no hay migración a decimal.
- **No modifica documentos históricos:** solo facturas nuevas, pedidos nuevos y actualizaciones explícitas de pedidos.
- **No altera `totalCost`, pagos, saldos ni kárdex.**
- **Modo legado solo en facturas:** pedidos, cotizaciones y `_buildUpdatedOrder` usan modo normal.
- **`CreateInvoice.ensureCostAndTotal` es legado:** se conserva por compatibilidad y pruebas, pero los flujos integrados usan la policy.

---

## 7. Pruebas

| Archivo | Cobertura |
| :--- | :--- |
| `test/invoice_totals_policy_test.dart` | Casos compartidos con backend: factor 3, descuentos, límites, modo legado, caso mixto y factura vacía. |
| `test/invoice_totals_controller_test.dart` | Recálculo en Terminal, anónimas y facturas de cliente; overlays de `CommercialProductResult`; modo legado. |
| `test/invoice_rounding_test.dart` | `calculateInvoiceTotal`, `projectedInvoiceTotal`, helpers de redondeo y `ensureCostAndTotal` legado. |
| `test/order_global_discount_test.dart` | Descuento global y proyección de totales en pedidos/cotizaciones. |

Comando dirigido:

```powershell
flutter test --no-pub test/invoice_totals_policy_test.dart test/invoice_totals_controller_test.dart test/invoice_rounding_test.dart test/order_global_discount_test.dart
```

---

## 8. Paridad y mantenimiento

1. **Backend manda:** si cambia la fórmula, el límite o el desempate, primero se actualiza y prueba en `kardex-server`.
2. **Replicar exactamente:** mismas ramas normal/legado, mismo fallback de `fromSaleItems`, mismo desempate por `index` y mismos topes.
3. **Actualizar pruebas cruzadas:** los casos de `test_invoice_totals_policy.py` deben existir también aquí.
4. **No duplicar aritmética:** los controllers construyen el input y aplican el resultado; las vistas solo leen getters/overlays.
5. **Mantener `int`:** no introducir `double` para dinero ni cambiar los campos `camelCase` de los modelos.
