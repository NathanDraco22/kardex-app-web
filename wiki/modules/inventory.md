# Documentación del Módulo: Inventario (`inventory`)

El módulo **Inventario** gestiona el control de existencias, valuación de costos, movimientos entre sucursales y ajustes en `kardex_app_front`. Es uno de los módulos más robustos, integrando soporte para doble flujo: movimientos formales con Kárdex ponderado y movimientos directos sin kárdex.

---

## 1. Arquitectura y Submódulos

Ubicación: `lib/src/modules/inventory/`:

```text
lib/src/modules/inventory/
├── inventory_menu_screen.dart           # Menú principal de almacén/inventario
├── current_inventory/                   # Catálogo de stock y existencia en tiempo real
├── inventory_entry/                     # Entrada formal de mercancía por compra o recepción
├── inventory_exit/                      # Salida formal de mercancía por consumo o despacho
├── adjust_entry/ & adjust_exit/         # Ajustes de inventario (sobrantes y faltantes)
├── adjustment_request/                  # Solicitudes de ajuste con flujo de aprobación
├── history_entry/ & history_exit/       # Historial de entradas y salidas registradas
├── create_transfer/                     # Creación y emisión de traslados entre sucursales
├── current_tranfers/                    # Recepción y confirmación de traslados en tránsito
├── expiration_logs/                     # Bitácora y seguimiento de fechas de vencimiento
├── product_movements/                   # Deshabilitado en Lite: solo auditoría parcial
├── product_entry_history/               # Auditoría histórica de compras por ítem
└── product_inventory_catalog/           # Catálogo de inventario con edición directa (Lite)
```

---

## 2. Detalle de Submódulos Clave

### 2.1. Inventario Actual (`current_inventory`)
- **Propósito:** Visualización de stock de cada producto en la sucursal activa (`currentStock`, `promiseStock` comprometido en pedidos, y stock disponible real).
- **Vistas:**
  - `CurrentInventoryScreen`: Adaptable a Web y Móvil.
  - Integra tabla de alta densidad con filtros por categoría, búsqueda por nombre, código y código alternativo (`altCode`).
- **Cubits:** `CurrentInventoryCubit`, `ReadProductInBranchCubit`.
- **Editor de Inventario:** Permite abrir el diálogo `showProductInventoryEditor` para ajustar parámetros de inventario por sucursal, cambiar umbrales de reabastecimiento o abrir el editor completo de producto. Integra el editor de precios con 4 niveles, selector de unidad extra (caja, docena, etc.) y precio equivalente por unidad usando los componentes compartidos `PriceLevelSyncController`, `PriceLevelsSection`, `PriceUnitSelector` y `SuggestedPriceCard`. Incluye `UnitCostComparison` con costo promedio, última compra y costo máximo, en unidad base y en la unidad seleccionada. El banner de **Precio Sugerido** es reactivo a `AppSettings.useDefaultProfitMargin` y `AppSettings.defaultProfitMargin`, y aplica el precio en un solo toque. Al agregar o restar stock se usa la unidad de venta por defecto (`defaultUnitIndex`), con selector de unidad y conversión automática a unidad base; el costo del alta se ingresa por la unidad seleccionada. El indicador de existencia muestra la cantidad en la unidad de venta por defecto y, como referencia, la equivalencia en unidad base.

### 2.2. Entradas de Inventario (`inventory_entry` & `history_entry`)
- **Propósito:** Registro de documentos de entrada provenientes de proveedores o producción.
- **Vistas:** `InventoryEntryScreen`, `InventoryEntryMobileScreen`, `HistoryEntryScreen`.
- **Cubits:**
  - `WriteEntryDocCubit`: Gestiona la construcción del documento de entrada, proveedor asociado, costos unitarios, impuestos y cantidades.
  - **Doble Flujo (Kárdex vs Directo):** Dispone de la propiedad reactiva `useKardex`.
    - `createNewEntryDoc`: Flujo contable que recalcula costos promedio ponderados y genera registros en el libro kárdex.
    - `createNewEntryDocDirect`: Flujo ultrarrápido sin kárdex que incrementa el stock atómicamente y actualiza `averageCost` y `lastCost` sin generar transacciones contables complejas.
- **Historial:** `HistoryEntryScreen` permite filtrar por rango de fechas, proveedor, número de documento y reimprimir el comprobante.

### 2.3. Salidas de Inventario (`inventory_exit` & `history_exit`)
- **Propósito:** Registro de mermas, consumos internos, donaciones o salidas no comerciales.
- **Vistas:** `InventoryExitScreen`, `HistoryExitScreen`.
- **Cubits:**
  - `WriteExitDocCubit`: Gestiona los ítems de salida. Soporta `useKardex`:
    - `createNewExitDoc`: Salida formal con costo ponderado y registro kárdex.
    - `createNewExitDocDirect`: Salida rápida atómica validando disponibilidad (`currentStock - promiseStock >= 0`).

### 2.4. Ajustes de Entrada y Salida (`adjust_entry` & `adjust_exit`)
- **Propósito:** Regularización de discrepancias físicas identificadas durante conteos cíclicos o inventarios generales.
- **Vistas:** `AdjustEntryScreen`, `AdjustExitScreen`, junto con sus historiales `AdjustEntryHistoryScreen` y `AdjustExitHistoryScreen`.
- **Cubits:** `AdjustEntryCubit`, `AdjustExitCubit`.
- **Regla de Negocio:** Permite especificar motivo del ajuste (auditoría, rotura, merma, corrección de sistema) y actualiza el saldo contable.
- **En Lite:** Entrada por Ajuste, Salida por Ajuste, Mermas y sus historiales están activos. Usan el flujo estándar y generan transacciones de producto; no son equivalentes a la entrada/salida directa (`useKardex: false`).

### 2.4.1. Solicitudes de Ajuste (`adjustment_request`) — ⭐ Módulo Canónico de Referencia de Diseño y UX

> [!TIP]
> **Módulo de Ejemplo Canónico del Sistema:**
> Este módulo es la implementación de referencia recomendada para todo nuevo desarrollo o refactorización en `kardex_app_front`. Contiene la arquitectura modelo en Flutter (Cubit reactivo con stream del repositorio, separación Web/Mobile limpia), soporte integral de teclado para laptops sin numpad, y la aplicación perfecta de la identidad visual de la app: fondo índigo suave, cabecera de 2 tarjetas Bento, contenedor continuo de tarjetas sin márgenes flotantes, pastillas informativas `_InfoPill` y pie de tabla integrado.

> [!NOTE]
> **Disponibilidad:** activo en `main` y `lite`. En `lite` usa el mismo flujo estándar y las mismas reglas de aprobación; la pantalla de movimientos de producto sigue deshabilitada.

- **Propósito:** Registrar un conteo físico y someterlo a aprobación antes de afectar existencias.
- **Flujo:**
  1. El usuario crea una solicitud **Pendiente** con los productos, la existencia del sistema, el conteo real, la diferencia y el costo.
  2. Un **Supervisor o Admin** la **Aprueba**; el servidor aplica la diferencia original guardada. Los Operadores no pueden aprobar.
  3. Si hay sobrantes y faltantes en la misma solicitud, se generan **dos documentos**: un Ajuste de Entrada y un Ajuste de Salida, dentro de la misma transacción Mongo.
  4. Si se **Cancela**, no se toca el inventario.
- **Reglas:**
  - Solo los roles `Supervisor` y `Admin` pueden aprobar solicitudes de ajuste.
  - Un Supervisor no puede aprobar su propia solicitud. Un Admin sí puede aprobar la suya.
  - Las solicitudes creadas por un Admin también quedan en estado pendiente y requieren una aprobación explícita.
  - Solo las solicitudes pendientes se pueden editar, cancelar o eliminar lógicamente.
  - El backend vuelve a tomar la foto real del `ProductAccount` al crear/editar; no confía en la existencia enviada por el cliente.
  - La aprobación aplica la diferencia registrada, aunque el stock actual haya cambiado. Si una salida ya no tiene stock suficiente, el servidor rechaza la aprobación.
- **Arquitectura de Vistas (Modelo a Seguir):**
  - **Imágenes de producto:** las filas/tarjetas de producto del formulario y del detalle muestran la miniatura del artículo (`ImageViewerWidget`, 40–46 px) con icono de respaldo cuando no existe imagen. El backend guarda la URL de imagen como snapshot en cada `AdjustmentRequestItem` al crear o editar la solicitud; las solicitudes históricas sin el campo muestran el icono.
  - **1. Formulario de Creación / Edición (`AdjustmentRequestFormScreen`):**
    - **Web (`AdjustmentRequestFormWebScreen`):** Envuelto en `ShortcutContainer` para capturar atajos (`Ctrl+G` para guardar, `Ctrl+1` para agregar producto). Cabecera estandarizada de 2 tarjetas Bento (380px fija + flexible). Tabla de productos con filas de 75px, alternancia de colores (`RowColorTool`), navegación rápida por teclado con `Enter` (`FocusScope.nextFocus`) optimizada para laptops sin teclado numérico, y `_TableFooter` con totales al pie del `Card`.
    - **Mobile (`AdjustmentRequestFormMobileScreen`):** Tarjetas Bento de entrada de datos, `DateFieldSelector` sincronizado, `FloatingActionButton.extended` protegido contra solapamiento con el teclado virtual, y edición ágil de conteo real.
  - **2. Detalle de la Solicitud (`AdjustmentRequestDetailScreen`):**
    - **Web (`AdjustmentRequestDetailWebScreen`):** Cabecera Bento de 2 tarjetas con metadatos de solo lectura, chip de estado, panel informativo de aprobación/cancelación con acceso directo a los ajustes generados, y tabla de productos de 75px con `_TableFooter` integrado.
    - **Mobile (`AdjustmentRequestDetailMobileScreen`):** Padding perimetral estricto de 4px (`EdgeInsets.all(4.0)`). Metadatos en pastillas Bento `_MobileDetailPill`, contenedor continuo de productos dentro de un único `Card` con `RowColorTool`, divisores sutiles y pastillas Bento compactas `_InfoPill` (Existencia, Costo, Conteo real, Diferencia coloreada con icono y Subtotal). Totales consolidados siempre fijos en la base mediante `BottomAppBar(height: 60)` con `TitleLabel` (Sobrante verde, Faltante rojo, Total Neto bold). Botones de acción envueltos en tarjeta Bento contenedora (`_MobileActionsCard`).
  - **3. Listado de Solicitudes (`AdjustmentRequestListScreen`):**
    - **Web (`AdjustmentRequestListWebScreen`):** Cabecera de filtros compacta y tabla de solicitudes con alternancia de colores, badges de estado y `_TableFooter` integrado directamente al pie del `Card` de la tabla (sin barra flotante exterior).
    - **Mobile (`AdjustmentRequestListMobileScreen`):** Padding perimetral de 4px (`EdgeInsets.all(4.0)`). Agrupación continua de todas las solicitudes dentro de un único `Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias)` con `Divider` entre filas, tarjetas Bento compactas con pastillas `_ListInfoPill` (Sobrante verde, Faltante rojo, Total Neto bold) y barra inferior fija `BottomAppBar(height: 60)` con `TitleLabel` para Sobrante, Faltante y Total Neto (estándar del Buscador de Cotizaciones).
- **Cubits:** `ReadAdjustmentRequestsCubit`, `WriteAdjustmentRequestCubit`, `ReadAdjustmentRequestDetailCubit`.
- **Repositorio:** `AdjustmentRequestsRepository` (reactivo: notifica altas/cambios/bajas al `ReadCubit`).

### 2.5. Transferencias entre Sucursales (`create_transfer` & `current_tranfers`)
- **Propósito:** Despacho y recepción controlada de mercadería entre distintas bodegas o puntos de venta.
- **Vistas:**
  - `CreateTransferScreen`: Selección de sucursal destino, productos y cantidades.
  - `CurrentTranfersScreen` & `TransferDetailScreen`: Supervisión de traslados en estado `pending`, `accepted` o `rejected`.
- **Gestión Offline/Borradores:**
  - Utiliza `TransferDraftManager` para guardar estados intermedios antes de enviar la transferencia al servidor.

### 2.6. Bitácora de Vencimientos (`expiration_logs`)
- **Propósito:** Supervisión de lotes próximos a caducar para prevenir pérdidas operativas.
- **Vistas:** `ExpirationLogsScreen`.
- **Cubits:** `ExpirationLogsCubit`.
- **Relación con facturación:** el Vencimiento/Lote capturado en facturas u órdenes es **informativo**. No consume lotes de esta bitácora, no valida caducidad contra la fecha actual y no altera el stock por lote. Para el control real de caducidad sigue aplicando `useExpirationDates` + `ExpirationDateGateFilter`.

### 2.7. Entradas por Compra (`purchase_entries`)

> Módulo implementado en la rama `feat/purchase-entries`. Sustituye el registro manual de facturas de proveedor por un flujo con revisión previa.

- **Propósito:** registrar una compra a proveedor en estado `pending`, revisarla y aprobarla después. La aprobación aplica inventario (Kárdex o Directo), precios de venta, vencimientos y el gasto/CxP en una sola transacción del backend.
- **Vistas:**
  - **Listado (`PurchaseEntryListScreen`):** filtros por estado, fechas, proveedor, N° de compra, N° de factura y tipo de pago; botón `+ Nueva Compra`; scroll infinito sobre `ListResponse.count` (que es tamaño de página, no total).
  - **Formulario (`PurchaseEntryFormScreen`):** creación y edición solo `pending`; cabecera de proveedor, números interno y de factura, fecha, pago, Kárdex/Directo sugerido, Gastos/CxP, descuentos condicionados y observaciones.
  - **Producto (`showPurchaseProductDialog` / `showPurchaseProductModal`):** unidad, cantidades base, bonificación, costo, descuento de línea, costo final por unidad base, por unidad de precio y por la unidad seleccionada, precio de venta en la unidad seleccionada y vencimiento condicionados por settings.
  - **Detalle (`PurchaseEntryDetailScreen`):** badge de estado, panel de aprobación/cancelación, ítems, costos y acciones Editar/Aprobar/Cancelar/Eliminar solo en `pending`.
- **Settings:** `AppSettings.purchaseEntries` (`enabled`, `useBonus`, `useInvoiceDiscount`, `useAdditionalDiscount`, `useSalePriceUpdate`, `applyGlobalDiscountsToCost`). Configurables en `app_settings_screen.dart` con presets Farmacia y Estándar.
- **Gate:** `PurchaseEntriesGateFilter` lee `policy.purchaseEntries.enabled` y exige sesión autenticada.
- **Repositorio reactivo:** `PurchaseEntriesRepository` notifica altas/cambios/bajas; el listado y el detalle se actualizan sin refetch manual.
- **Unidades y costos:** cantidades en unidades base, `cost` en centavos por unidad de precio y los dos costos efectivos calculados por separado desde `finalLineTotal`. El costo mostrado en la unidad seleccionada no se deriva del costo por unidad base. `PurchaseEntryPricingPolicy.effectiveCostPresentations` decide el principal (base en empaque discreto, precio en escala decimal continua) y muestra la unidad seleccionada cuando difiere; el diálogo, la tabla del formulario, el detalle web y las tarjetas mobile usan esa misma presentación.
- **Precio de venta:** el diálogo y el formulario mobile muestran `displaySalePrice` en la unidad seleccionada con su nombre; el nivel de precio se elige entre los activos (`1..4`, o `1..6` con `useExtraPrices`) y se etiqueta con `priceLabels`. El valor persistido sigue en la unidad de precio del perfil y la aprobación actualiza `salePrice5`/`salePrice6` cuando corresponde.
- **Historial por producto (7.1):** `EntryHistoryInDb.source` con default `"entry"`; las compras aprobadas se muestran con badge "Compra" en `product_entry_history`.
- **Doble registro (7.2):** se mantiene "Entrada de Inventario" con advertencia visible en el menú de Inventario y en la propia pantalla. La decisión es conservadora: no se elimina ni se renombra porque sigue sirviendo para otras recepciones; solo se advierte que no debe usarse para la misma factura de proveedor.

---

## 3. Repositorios y Fuentes de Datos Involucrados

| Submódulo | DataSource | Repositorio |
| :--- | :--- | :--- |
| Cuentas de Producto | `ProductAccountsDataSource` | `ProductAccountsRepository` |
| Entradas | `EntryDocsDataSource` | `EntryDocsRepository` |
| Salidas | `ExitDocsDataSource` | `ExitDocsRepository` |
| Transferencias | `TransfersDataSource` | `TransfersRepository` |
| Ajustes de Entrada | `AdjustEntriesDataSource` | `AdjustEntriesRepository` |
| Ajustes de Salida / Mermas | `AdjustExitsDataSource` | `AdjustExitsRepository` |
| Solicitudes de Ajuste | `AdjustmentRequestsDataSource` | `AdjustmentRequestsRepository` |
| Entradas por Compra | `PurchaseEntriesDataSource` | `PurchaseEntriesRepository` |
| Lotes / Vencimientos | `ExpirationLogsDataSource` | `ExpirationLogsRepository` |

---

## 4. Rutas en `app_router.dart`

- `/inventory`: Menú principal de inventario.
- `/inventory/units-and-scales`: Pantalla combinada de Unidades y Escalas de Medida (`UnitsAndScalesScreen`). Acepta `?tab=units|scales`. En Lite es la ubicación principal de esta funcionalidad.
- `/inventory/current`: Inventario actual y existencias.
- `/inventory/entry`: Registro de entradas.
- `/inventory/exit`: Registro de salidas.
- `/inventory/create-transfer`: Crear transferencia entre sucursales.
- `/inventory/current-transfers`: Consultar transferencias activas.
- `/inventory/expiration-logs`: Bitácora de fechas de caducidad.
- `/inventory/product-inventory-catalog`: Catálogo de Inventario con edición directa (Lite).
- `/inventory/adjust-entry`: Entrada por Ajuste.
- `/inventory/history-adjust-entry`: Historial de Entradas por Ajuste.
- `/inventory/history-adjust-exit`: Historial de Salidas por Ajuste.
- `Salida por Ajuste` y `Mermas`: se abren con `Navigator` (`AdjustExitScreen`) y no tienen ruta propia.
- `/inventory/adjustment-requests`: Lista de solicitudes de ajuste.
- `/inventory/adjustment-requests/create`: Nueva solicitud de ajuste.
- `/inventory/adjustment-requests/:requestId`: Detalle de la solicitud.
- `/inventory/adjustment-requests/:requestId/edit`: Edición de una solicitud pendiente.
- `/inventory/purchase-entries`: Listado de entradas por compra.
- `/inventory/purchase-entries/create`: Nueva compra.
- `/inventory/purchase-entries/:purchaseEntryId`: Detalle de la compra.
- `/inventory/purchase-entries/:purchaseEntryId/edit`: Edición de una compra pendiente.
- `/inventory/history-entry` & `/inventory/history-exit`: Historiales de movimientos.
