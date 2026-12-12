# Documentación del Módulo: Comercial (`commercial`)

El módulo **Comercial** es el núcleo transaccional de ventas y atención al cliente de `kardex_app_front`. Controla el flujo completo desde la captura ágil de ventas en el terminal POS hasta la emisión de facturas electrónicas/contables, cotizaciones, recibos de caja, devoluciones y estadísticas de desempeño por usuario.

---

## 1. Arquitectura y Submódulos

El módulo se encuentra ubicado en `lib/src/modules/commercial/` y se compone de los siguientes submódulos funcionales:

```text
lib/src/modules/commercial/
├── commercial_menu_screen.dart          # Menú principal del área comercial
├── sale_terminal/                       # Terminal POS para ventas rápidas
├── client_invoices/                     # Facturación directa a clientes
├── anon_invoices/                       # Facturación rápida a clientes anónimos
├── current_orders/                      # Gestión de órdenes y pedidos en curso
├── current_proforma/ & proforma/        # Elaboración y consulta de cotizaciones/proformas
├── quotation_order_search/              # Búsqueda y conversión de cotizaciones a facturas
├── daily_client_invoices/               # Facturas de clientes del día
├── daily_anon_invoinces/                # Facturas anónimas del día
├── daily_receipt/ & receipt_history/    # Recibos diarios e historial global de recibos
├── invoice_history/                     # Historial maestro de facturas emitidas
├── invoice_by_product/                  # Ventas de un Producto: facturas y detalle por artículo
├── devolutions/ & client_devolution/    # Creación y emisión de notas de devolución
├── current_devolutions/ & devolution_history/ # Historial y estado de devoluciones
├── credit_notes/                        # Gestión y emisión reactiva de notas de crédito
├── daily_product_sales/                 # Reporte diario de ventas agrupadas por producto
├── daily_product_in_orders/             # Productos comprometidos en pedidos
├── pending_invoice/                     # Facturas con saldo pendiente de cobro
├── product_demand_vs_stock/             # Comparador de demanda proyectada vs existencia física
├── product_movements/                   # Movimientos comerciales de productos
├── product_price_setting/               # Configurador dinámico de precios de venta
├── user_operations_results/             # Cierre y arqueo de operaciones por vendedor/cajero
└── users_arqueo/                        # Arqueo de efectivo de varios usuarios en un día
```

---

## 2. Detalle de Submódulos Clave

### 2.1. Terminal de Ventas (`sale_terminal`)
- **Propósito:** Proporciona un punto de venta (POS) optimizado para rapidez con soporte de teclado, lector de código de barras y diseño responsivo para Desktop, Tablet y Móvil.
- **Vistas:**
  - `SaleTerminalScreen`: Contenedor principal que selecciona la vista según el dispositivo.
  - `SaleTerminalWebScreen`, `SaleTerminalTabletScreen`, `SaleTerminalMobileScreen`.
- **Gestores de Estado (Cubits):**
  - `SaleTerminalCubit` / `SaleTerminalState`: Mantiene la lista de productos agregados, cantidades, descuentos por línea, tipo de pago (efectivo, tarjeta, transferencia, crédito) y cálculo en tiempo real de subtotales, IVA y total.
- **Soporte de Borradores en Espera (Hold Sales):**
  - Utiliza `SaleTerminalDraftManager` coordinado con `HoldSalesRepository` en el backend para guardar temporalmente ventas en espera sin reservar stock ni perder la venta actual.
- **Búsqueda y auto-agregado por código:**
  - `processTerminalSearch` (compartido por web, tablet y móvil) consulta productos y, con `AppSettingsPolicy.autoAddProductByCodeInTerminal` activo (`true` por defecto), agrega al carrito el producto cuyo código coincide exactamente con el texto escrito o escaneado, incluso durante el debounce.
  - Apagada, el cajero debe seleccionar el producto de la lista de resultados. El flujo de Enter con un único resultado permanece independiente de la bandera y sigue agregando.
  - La bandera se configura en Ajustes → “Módulos y Operaciones”; ver [`settings.md`](./settings.md).
- **Acciones Clave:**
  - Emisión de factura / ticket mediante `InvoiceRepository` y `ReceiptRepository`.
  - Integración con impresión directa mediante `InvoicePrinter` y `ReceiptPrinter`.
- **Precios preferenciales del cliente:**
  - Al seleccionar un cliente, `SaleTerminalViewController` resuelve `AppSettingsPolicy.clientPricePreferenceFor(...)` y asigna `selectedPriceLevel` solo si el cliente tiene `usePreferredPrice = true`, un nivel dentro de `1..maxPriceLevel` (`4`/`6` según `useExtraPrices`) y `useClientPreferredPrices` está activo.
  - Con “Sin Preferencia” (`usePreferredPrice = false`, nivel `1`) no se toca `selectedPriceLevel` ni se reprecia el carrito. Mientras `AppSettingsCubit.currentSettings` no esté cargado tampoco se aplica ninguna preferencia.
  - Los productos nuevos usan el `selectedPriceLevel` vigente al abrir el buscador.

### 2.2. Facturación de Clientes y Anónimos (`client_invoices` y `anon_invoices`)
- **Propósito:** Flujos dedicados para registrar ventas nominativas (con cliente registrado, límite de crédito y NIT/RNC) o ventas al consumidor final.
- **Vistas:** `ClientInvoicesScreen`, `AnonInvoicesScreen`.
- **Integraciones:**
  - Validación de stock disponible (`currentStock - promiseStock`).
  - Verificación del estado de crédito del cliente mediante `ClientRepository`.
- **Precios preferenciales del cliente (`ClientInvoiceViewController`):**
  - Mantiene `selectedPriceLevel` (inicial `1`) como nivel vigente del documento. Al seleccionar un cliente con `usePreferredPrice = true` y nivel dentro de `1..maxPriceLevel`, actualiza el nivel y reprecia los ítems existentes con `PriceConditionPolicy.priceForLevel` (`salePrice..salePrice6`), invocando `onPricesChanged` si hay ítems.
  - Con “Sin Preferencia” (`usePreferredPrice = false`) no modifica los ítems ni el nivel; los productos nuevos conservan el `selectedPriceLevel` vigente. Con ajustes aún no cargados tampoco reprecia. `clear()` reinicia el nivel a `1`.
  - La tabla web y la pantalla móvil usan `controller.selectedPriceLevel` para abrir el buscador de productos; no leen `selectedClient.defaultPriceLevel` directamente. El mismo controlador se reutiliza en cotizaciones (`proforma`).

#### Totales y redondeo (`InvoiceTotalsPolicy`)

- **Policy:** `packages/kardex_business/lib/src/core/policies/invoices/invoice_totals_policy.dart`; calcula subtotales, descuentos y total en micro-centavos y reparte los residuales entre líneas. Ver [`invoice_totals_policy.md`](../invoice_totals_policy.md).
- **Recálculo:** `InvoiceTotalsRecalculator` (`lib/src/modules/commercial/shared/invoice_totals_recalculator.dart`) es el mixin compartido por `SaleTerminalViewController`, `AnonInvoiceViewController` y `ClientInvoiceViewController`. Cada mutación de importes llama a `recalculateInvoiceTotals()` y luego notifica a los listeners.
- **Overlays:** `CommercialProductResult.applyInvoiceTotals(...)` expone `subTotal`, `totalDiscount` y `total` calculados por la policy; `clearInvoiceTotals()` los limpia al cambiar precio, cantidad, unidad o descuento. `requestedDiscountType` / `requestedDiscountValue` separan el descuento solicitado del calculado.
- **Facturas anónimas móvil:** `saleItemsWithTotals` construye las líneas ajustadas que se envían al `CreateInvoice`, al total de costo y al cálculo fiscal/pago.
- **Cotizaciones/proformas:** `_buildUpdatedOrder` recalcula líneas, `total` y `totalCost` al agregar, editar o eliminar productos.
- **Modo legado:** la bandera `roundUpInvoiceTotals` activa el modo de unidades enteras; pedidos y cotizaciones usan siempre el modo normal.
- **IVA:** la policy no lo calcula; la capa fiscal lo obtiene después a partir de los subtotales normalizados.

### 2.3. Cotizaciones y Proformas (`proforma` y `current_proforma`)
- **Propósito:** Permite generar propuestas comerciales y presupuestos sin descontar stock físico del inventario.
- **Vistas:** `ProformaScreen`. La ruta heredada `proforma-history` (`CurrentProformaScreen`) permanece oculta, sin accesos en Home ni en el menú Comercial.
- **Flujo de Conversión:**
  - La entrada visible **Cotizaciones** abre `QuotationOrderSearchScreen`, que concentra historial, filtros y conversión. Una proforma puede buscarse allí y cargarse directamente en la pantalla de facturación o terminal de ventas para convertirse en venta final.
  - **Turnos:** la conversión de una orden o cotización a factura resuelve la decisión con `AppSettingsPolicy.convertedOrderShiftPolicy` (`never` / `optional` / `required`). Solo se carga al turno si `useShifts` y `chargeConvertedOrdersToShift` están activos; con `requireShiftForConvertedOrders` se exige un turno abierto en la sucursal y la conversión se cancela si no existe. Ver [`settings.md`](./settings.md) y [`policy_object.md`](../policy_object.md).

### 2.4. Devoluciones (`devolutions`, `client_devolution`, `devolution_history`)
- **Propósito:** Registro de notas de crédito y reversión de inventario por productos devueltos por clientes.
- **Vistas:** `DevolutionsScreen`, `ClientDevolutionScreen`, `DevolutionHistoryScreen`, `CurrentDevolutionsScreen`.
- **Cubits:** `DevolutionCubit`, `DevolutionHistoryCubit`.
- **Impacto en Inventario y Finanzas:**
  - Reingresa las unidades correspondientes al stock disponible de la sucursal.
  - Si la factura original fue al contado, genera un egreso o saldo a favor; si fue a crédito, rebaja la cuenta por cobrar.
  - Plantilla de visualización e impresión: `DevolutionViewer` y `SingleDevolutionTemplate`.

### 2.5. Notas de Crédito (`credit_notes`)
- **Propósito:** Evolución moderna de las devoluciones con dos modalidades: retorno de mercancía a inventario físico (`devolution`) o concesión de saldos a favor con motivo obligatorio (`amount`).
- **Arquitectura Reactiva:** Implementa el primer `ReactiveRepository` del frontend, emitiendo notificaciones en vivo hacia `ReadCreditNoteCubit` sin refetch manual.
- **Flujo Completo:** Ver [Documentación Detallada de Notas de Crédito](./credit_notes.md).

### 2.6. Historiales y Auditorías
- **`invoice_history` / `receipt_history`:** Pantallas para consultar, reimprimir o filtrar facturas y recibos con `HistoryParams` (rango de fechas, cliente, sucursal, estado).
- **`invoice_by_product`:** **Ventas de un Producto**. Consulta las facturas que incluyen un artículo específico con rango de fechas, filtro de cliente y usuario, resumen de facturas/unidades/monto y visor de factura al tocar. Excluye facturas anuladas.
- **`user_operations_results`:** Muestra el desglose de ventas, cobros y anulaciones agrupados por usuario para el cierre de turno y arqueo de caja.

### 2.7. Arqueo de Usuarios (`users_arqueo`)
- **Propósito:** Consulta independiente del arqueo y resultados por usuario. Permite elegir **un solo día** y **varios usuarios** para ver el efectivo neto de cada uno.
- **Estado inicial:** Sin usuarios preseleccionados; muestra “Selecciona uno o más usuarios para ver su arqueo”.
- **Filtros:** Selector múltiple “Usuarios (N)” con búsqueda por nombre/rol, `DatePickerButton` de fecha única y botón de refresco. Un vendedor solo puede seleccionar su propio usuario.
- **Tarjeta por usuario:** Cabecera con avatar, nombre y rol; fila expandible “Dinero en Efectivo”; entradas y salidas de caja. Al expandir muestra facturas de contado, abonos de contado, entradas, salidas, devoluciones confirmadas (resta) y notas de crédito de monto (informativo, no resta), cada uno con monto y cantidad.
- **Fórmula:** `Dinero en Efectivo = facturas contado + abonos contado + entradas - salidas - devoluciones confirmadas`. Las notas de crédito `amount` se muestran como dato informativo y no afectan el neto. Las devoluciones se limitan a `status == "confirmed"` y factura original distinta de crédito; las notas a `type == "amount"` con estado aprobado/confirmado/aplicado.
- **Carga:** mientras el cubit está ocupado (`isBusy`, que incluye carga y reintento), los filtros (usuarios, limpiar, fecha y refresco) se deshabilitan y se ignoran cargas o acciones concurrentes. Al terminar el reintento, el emit final reconstruye la barra habilitada.
- **Movimientos de Caja asociados:** el acceso por usuario consulta solo el día actual; el encabezado muestra “Hoy” solo si el rango coincide y, con un rango personalizado, la fecha o el rango `dd/MM/yy - dd/MM/yy`.
- **Policy:** `UserCashArqueoPolicy` en `packages/kardex_business/lib/src/core/policies/cash_arqueo/user_cash_arqueo_policy.dart`; `UserCashArqueoSummaryComposite.toSummary()` construye el summary y `UserCashArqueoPolicy.aggregate(...)` consolida los exitosos.
- **Carga composite:** el cubit usa `CompositeRepository.getUsersCashArqueo(...)` y `GET /composite/users-cash-arqueo` para traer todos los resúmenes en una sola llamada. Los usuarios sin fila quedan en ceros y `UsersArqueoEntry.result` es null.
- **Impresión bajo demanda:** al imprimir un usuario, la pantalla consulta `GET /reports/total-results-by-date-range` solo para ese usuario y fechas; el menú se ofrece con `summary != null`. El documento se genera con un resumen recalculado desde ese `TotalsResult` (`buildUserCashArqueoPrintSummary`), no con el summary del composite. La impresión del total usa los summaries del composite.
- **Total consolidado:** `ReadUsersArqueoLoaded.totalSummary` alimenta `UsersCashArqueoTotalCard`, primera tarjeta de la lista, con “Total de 1 usuario” / “Total de N usuarios”, neto, entradas, salidas, “N con error”, “N recalculando” y el mismo desglose expandible. El encabezado usa color sólido y, si hay sucursal, ofrece impresión del consolidado.
- **Impresión por usuario:** cada tarjeta con `summary` ofrece un menú de impresión reutilizable (`UserCashArqueoPrintMenu`) con “Ticket térmico” (`printUserCashArqueoTicket`) y “PDF A4” (`printUserCashArqueoPdf`). Si `entry.result` es null, la pantalla consulta el reporte de ese usuario antes de imprimir. El PDF usa `UserCashArqueoPdfTemplate` (A4, fuente base Noto Sans con soporte Unicode, resumen de caja física, movimientos y firmas); el ticket se genera en 58/80 mm. Sin sucursal activa se muestra un toast y no se imprime.
- **Impresión del consolidado:** `UsersCashArqueoPdfTemplate` genera el A4 con resumen y tabla por usuario; `printUsersCashArqueoTicket`/`generateUsersCashArqueoTicketPdf` generan el ticket. Usan `UserCashArqueoPrintEntry` y el nombre `arqueo_usuarios_<yyyyMMdd>.pdf`.
- **Backend:** `GET /reports/total-results-by-date-range` incluye `devolutionTotal`, `devolutionCount`, `creditNoteTotal` y `creditNoteCount` cuando se envía `userId`.
- **Permisos:** Mismo gate que “Arqueo y Resultados por Usuario” (`CommercialSubModules.createInvoice`).
- **Sincronización `main` → `lite`:** la policy, el modelo y el selector son compartidos; en `lite` deben replicarse la ruta y la exposición en su Home y menú Comercial.

---

### 2.6. Facturas por Cobrar y Cobranza Compuesta (`pending_invoice` & Composite API)
- **Propósito:** Permite la gestión y cobro de cuentas pendientes de clientes, integrando automáticamente facturas, devoluciones y notas de crédito disponibles.
- **Optimización de Red (Composite API):**
  - Utiliza `CompositeRepository.getClientPendingInvoices(clientId, branchId)` que consulta el endpoint backend `/api/v1/composite/client-pending-invoices`.
  - Reduce de 3 llamadas HTTP por separado a 1 sola llamada atómica que devuelve facturas, devoluciones, notas de crédito y el `summary` con los balances calculados.
- **Experiencia Visual (Tile de Notas de Crédito Bento UI):**
  - Incorpora `CreditNotesSummaryTile` (`lib/src/modules/commercial/pending_invoice/widget/credit_notes_summary_tile.dart`) que se renderiza justo antes de la lista de facturas pendientes.
  - Presenta un banner interactivo en tonos púrpura con el saldo total a favor del cliente, píldora con el conteo de notas (`AppStatusBadge`), y sección expandible con el desglose individual y botón para abrir el visor `showCreditNoteViewerDialog`.
  - La barra inferior (`_BottomPendingInvoice`) y el modal de abono rápido calculan el balance neto a pagar deduciendo de forma canónica las notas de crédito y devoluciones.
  - **Cobro con método, moneda y cambio:** el abono rápido (`FastPaymentModal`) y el flujo `ReceiptCreatorScreen`/`PartialPaymentModal` comparten el diálogo de cobro; registran `paymentMethod`, `bankReference` y `paymentDetail` (moneda, monto recibido, tasa y cambio) en el `CreateReceipt`. Los recibos muestran “Recibido” y “Cambio”; las facturas conservan “Pagó con”.

### 2.8. Seguimiento de Vencimiento/Lote y UID (transversal)

Esta funcionalidad atraviesa productos, terminal, facturación, cotizaciones/órdenes, notas de crédito, devoluciones y documentos impresos. Se controla con dos ajustes globales documentados en [`settings.md`](./settings.md): `invoiceExpirationAndBatchMode` y `saleUniqueIdMode` (`none`, `all`, `some`, más `saleUniqueIdLabel`).

#### Captura en venta

- Los campos se muestran desde `ProductSaleTrackingFields`, debajo de cantidad/precio, solo si la policy corresponde al producto.
- **Vencimiento** acepta `MM/yy` o `MM/yyyy`; **Lote** es texto libre (máx. 64) y el **UID** texto libre (máx. 64). Son opcionales.
- La advertencia de producto indica que el UID solo aplica a la unidad base; no se bloquea automáticamente por tener escala o unidades extra.
- En el diálogo, al escribir un UID y detectar una unidad/pack o cantidad distinta de 1 base, aparece una advertencia con **“Usar 1 unidad base”** y **“Quitar UID”**. No se reinicia en silencio. Si se cambia a un pack después de escribir el UID, el UID se conserva y la línea queda bloqueada hasta corregir.
- Con UID no se permite bonificación. La cantidad válida es `quantity == 1`, `bonQuantity == 0` y `conversionFactor == 1`.

#### Terminal de Venta

- Con `saleUniqueIdMode != none`, la Terminal se oculta del Home, menú comercial, accesos directos y ruta directa (`SaleTerminalGateFilter` + redirect). Si hay ventas en espera existentes, deben finalizarse o depurarse antes de habilitar el modo; el flujo de terminal no puede representar dos unidades serializadas del mismo producto.
- Con `saleUniqueIdMode == none`, la Terminal y el comportamiento anterior quedan intactos.

#### Facturación, cotizaciones y órdenes

- **Clientes y anónimos:** mismo producto con UID distinto se agrega como línea nueva; UID repetido en el documento se rechaza con mensaje. La facturación anónima web bloquea la edición inline de cantidad cuando la línea tiene UID.
- **Proforma/current_proforma:** al agregar o editar una línea se conservan UID/Lote/Vencimiento y se valida el documento completo antes de actualizar la orden.
- **Cotizaciones y órdenes:** `WriteInvoiceCubit` valida el documento antes de crear factura, orden o cotización; `current_orders` es solo lectura para líneas. La conversión orden → factura del backend reutiliza los mismos `SaleItem`, conservando los campos.
- La regla no impide vender con UID vacío: en ese caso la cantidad/bonificación normales siguen permitidas.

#### Devoluciones y notas de crédito

- Al seleccionar una línea de la factura se copian UID/Lote/Vencimiento e `invoiceItemIndex`; la devolución valida la misma regla de una unidad base y UID único en el documento.
- La nota de crédito por devolución copia los campos al reconstruir los ítems devueltos y valida el documento antes de emitir.
- El stock se reingresa por producto/cantidad; UID/Lote/Vencimiento quedan como información del documento y no se usan para consumir un lote real. El visor, ticket y PDF de devolución/nota muestran las líneas no vacías.
- Observación pendiente: el backend valida producto/índice/cantidad, pero todavía no compara el UID devuelto contra el UID de la línea original de la factura. Ver [`observaciones_vencimiento_lote_uid.md`](../observaciones_vencimiento_lote_uid.md).

#### Visores y documentos

- Factura, orden, nota de crédito y devolución muestran Vencimiento/Lote/UID en visor, ticket térmico y PDF A4 solo cuando el ajuste global correspondiente está activo y el valor no está vacío.
- `InvoiceDisplayConfig` transporta `showExpirationAndBatch`, `showUniqueId` y `saleUniqueIdLabel`; el visor usa el `displayConfig` efectivo.
- No se imprimen etiquetas vacías (`Lote:`, `Venc:`, `UID:`).

#### Persistencia y validación

- `SaleItem` guarda `expirationDate`, `batchCode` y `uniqueId`; `HoldSaleItem` también.
- Las reglas estrictas se aplican al **escribir** (`CreateInvoice`, `CreateOrder`, `UpdateOrder`, `CreateCreditNote`, `CreateDevolution`, `CreateHoldSale`, `UpdateHoldSale`) mediante `validate_sale_item_tracking`/`validate_hold_sale_item_tracking`. Los modelos `*InDb` son tolerantes para poder leer documentos históricos.
- No existe índice para UID, Lote ni Vencimiento; la unicidad es por documento.
- Límites: `uniqueId` 64, `batchCode` 64, `expirationDate` 12.

---

## 3. Repositorios y Fuentes de Datos Involucrados

| Concepto | DataSource (`packages/kardex_business/lib/src/data/`) | Repositorio (`packages/kardex_business/lib/src/domain/repositories/`) |
| :--- | :--- | :--- |
| Facturas | `InvoiceDataSource` | `InvoiceRepository` |
| Recibos | `ReceiptDataSource` | `ReceiptRepository` |
| Devoluciones | `DevolutionDataSource` | `DevolutionRepository` |
| Notas de Crédito | `CreditNotesDataSource` | `CreditNotesRepository (ReactiveRepository)` |
| Composite / Cobranzas | `CompositeDataSource` | `CompositeRepository` |
| Proformas/Pedidos | `ProformaDataSource` | `ProformaRepository` |
| Ventas en Espera | `HoldSalesDataSource` | `HoldSalesRepository` |
| Clientes | `ClientDataSource` | `ClientRepository` |

---

## 4. Rutas en `app_router.dart`

- `/commercial`: Menú principal del módulo comercial (restringido a sucursales donde `isCommerce == true`).
- `/sale-terminal`: Terminal POS.
- `/commercial/client-invoices`: Facturación nominativa.
- `/commercial/anon-invoices`: Facturas a consumidor final.
- `/commercial/invoice-history`: Historial maestro de facturación.
- `/commercial/invoices-by-product`: Ventas de un Producto (facturas y detalle de ventas por artículo).
- `/commercial/receipt-history`: Historial de recibos.
- `/commercial/devolutions`: Registro de devoluciones.
- `/commercial/devolution-history`: Historial de devoluciones.
- `/commercial/credit-notes`: Gestión y emisión de notas de crédito (devolución y monto).
- `/commercial/invoice-cancellation-requests`: Solicitudes de anulación de factura (solicitud, aprobación/rechazo por Supervisor/Admin).
- `/commercial/receipt-cancellation-requests`: Solicitudes de anulación de recibos (visibles según `useReceiptCancellations` en `AppSettings`).
- `/commercial/user-operations-results`: Arqueo y resultados por usuario.
- `/commercial/users-arqueo`: Arqueo de efectivo de varios usuarios para un solo día.

---

## 5. Control de Visibilidad y Reglas Globales (`AppSettings` & Gates)

El módulo Comercial interactúa de forma directa y reactiva con la configuración global del sistema (`AppSettingsCubit`) a través del widget `Gate` y sus filtros (`GateFilter`):

| Bandera en `AppSettings` | Filtro Asociado | Herramientas y Submódulos Afectados | Comportamiento si está Deshabilitado |
| :--- | :--- | :--- | :--- |
| `useOrders` | `OrdersGateFilter` | Órdenes de Compra (`current-orders`), Crear Orden (`sale-order`), Crear Orden Mayorista (`sale-order-wholesale`). *(Nota: Productos en Pedidos `daily-product-in-orders` permanece siempre visible aunque `useOrders` esté deshabilitado).* | Oculta automáticamente las tarjetas y opciones en Desktop y Móvil. |
| `useQuotations` | `QuotationsGateFilter` | Crear Cotización (`proforma`), Crear Cotización Mayorista (`proforma-wholesale`), Cotizaciones vs Existencias (`product-demand-vs-stock`). | Oculta las opciones y el separador completo de sección de cotizaciones. |
| `useOrders` o `useQuotations` | `AnyGateFilter([QuotationsGateFilter(), OrdersGateFilter()])` | Cotizaciones (`quotation-order-search`): historial, filtros y conversión de cotizaciones y órdenes. | Solo se muestra si al menos una de las dos modalidades está activa en la configuración. |
| `useExpirationDates` | `ExpirationDateGateFilter` | Bitácora de Vencimientos (`expiration-logs`), columnas de lotes y fechas de caducidad. | Oculta la herramienta si la sucursal o las configuraciones globales tienen apagado el control de caducidad. |

---

## 6. Movimientos de Caja: Saldo Inicial

- **Denominación:** un movimiento de caja es "Saldo Inicial" cuando es una entrada (`in`) y su motivo, normalizado, coincide con `CashMovementPolicy.openingBalanceReason` (`"Saldo Inicial"`). La comparación (trim, colapsar espacios internos, minúsculas) vive en `CashMovementPolicy.isOpeningBalance`.
- **Captura:** el diálogo de creación agrega el chip "Saldo Inicial" como primera sugerencia de entrada **solo** cuando `AppSettingsCubit.policy.useShifts == false`. Con turnos activos no se muestra.
- **Visualización:** en todos los arqueos (turno, diario y por usuario) el saldo inicial se muestra en una sección/fila propia, separado de "Entradas de caja". Los totales conservan el saldo inicial en el efectivo esperado y en el total general.
- **Compatibilidad:** `cashInTotal` y `cashInMovementsTotal` siguen siendo inclusivos. Las vistas restan `initialBalanceTotal` (o usan `regularCashInMovementsTotal`) para mostrar solo entradas regulares. Si la lista de movimientos está disponible, el arqueo recalcula el saldo inicial con la policy aunque el turno antiguo no traiga los campos del backend.

