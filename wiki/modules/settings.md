# Documentación del Módulo: Configuración del Sistema (`settings`)

El módulo **Configuración** centraliza la parametrización de sucursales, usuarios, roles, llaves de API, integraciones con hardware externo y reglas de asignación de precios en `kardex_app_front`.

---

## 1. Arquitectura y Submódulos

Ubicación: `lib/src/modules/settings/`:

```text
lib/src/modules/settings/
├── view/
│   ├── settings_screen.dart             # Menú general de ajustes y parámetros
│   ├── branches/                        # Gestión de sucursales comerciales y bodegas
│   ├── users/                           # Usuarios, cajeros y asignación de roles
│   ├── api_keys/                        # Llaves de acceso y tokens de servicios externos
│   ├── integrations/                    # Impresoras térmicas, básculas y pasarelas
│   ├── price_to_product/                # Matriz de precios por producto y sucursal
│   └── app_settings/                    # Configuraciones y reglas globales del sistema
```

---

## 2. Detalle de Submódulos Clave

### 2.1. Sucursales (`branches`)
- **Propósito:** Administración de los centros de operaciones de la empresa (tiendas, bodegas, sucursales comerciales).
- **Vistas:** `BranchesScreen`, `BranchesScreenWeb`, `CreateBranchDialog`.
- **Autorización root:** solo el usuario `root` puede crear sucursales y cambiar el valor de `isCommerce`; el resto de los datos sigue siendo editable por usuarios autorizados. La decisión vive en `BranchPolicy` (`packages/kardex_business/lib/src/core/policies/branches/branch_policy.dart`) y el backend la replica en `POST /branches` y `PATCH /branches/{id}`. En la UI se ocultan el botón de creación y el switch “Sucursal Comercial” para no-root.
- **Propiedad Crítica `isCommerce`:**
  - `isCommerce == true`: La sucursal opera como comercio con punto de venta, emisión de facturas y cuentas por cobrar. Icono identificativo de tienda comercial en tonos ámbar.
  - `isCommerce == false`: La sucursal es estrictamente una bodega/almacén logístico. El sistema oculta automáticamente las opciones de Comercio y Cuentas por Cobrar en el menú principal y bloquea el acceso en el router. Icono identificativo de bodega en tonos pizarra.

### 2.2. Usuarios y Roles (`users`)
- **Propósito:** Creación y mantenimiento de las credenciales de los operadores del sistema.
- **Vistas:** `UsersScreen`, `UsersWebScreen`.
- **Funcionalidades:**
  - Asignación de roles predefinidos (Admin, Cajero, Bodeguero, Vendedor, Supervisor).
  - Asociación de sucursales permitidas para cada usuario.
  - Activación/desactivación de cuentas y reseteo de contraseñas.
  - Integración con `Gate` y `RolePermissionGateFilter` (`lib/widgets/gates/`) para mostrar u ocultar componentes según los permisos del usuario activo.

### 2.3. Llaves de API (`api_keys`)
- **Propósito:** Configuración de tokens y credenciales para APIs externas de facturación electrónica gubernamental, pasarelas de pago o servicios de mensajería SMS/WhatsApp.
- **Vistas:** `ApiKeysScreen`.

### 2.4. Integraciones y Periféricos (`integrations`)
- **Propósito:** Configuración de periféricos locales y de los proveedores de notificaciones.
- **Periféricos locales:**
  - Impresoras de tickets térmicos (ancho 58mm / 80mm, USB o Bluetooth) con soporte de impresión directa nativa ESC/POS en 1 clic y fallback automático al diálogo del sistema.
  - Ver guía técnica completa, arquitectura y post-mortems en [Sistema de Impresión Térmica Directa](../sistema_impresion_termica.md).
  - Diálogo de configuración local interactivo: `LocalPrinterSettingsDialog` (`lib/src/modules/settings/view/local_printer_settings_dialog.dart`), accesible desde el menú de Ajustes en móvil y escritorio para vincular impresoras, calibrar papel, invertir polaridad, tramado halftone y pruebas de impresión.
  - El mismo diálogo se abre desde el **drawer del usuario → Impresora de este equipo**, disponible para cualquier usuario autenticado sin exigir el permiso `Modules.settings`. La configuración se guarda en Hive por equipo y se comparte entre usuarios.
  - Lectores de códigos de barras (modo emulación teclado o serial).
  - Balanzas electrónicas y cajones portamonedas.
- **Notificaciones (`Telegram` / `Mattermost` / `Discord`):**
  - `IntegrationsScreen` renderiza tres tarjetas independientes usando el widget reutilizable `IntegrationCard` (`lib/src/modules/settings/view/integrations/widgets/integration_card.dart`). Cada proveedor conserva su propio `isActive` y sus canales/webhooks; no se comparten estados.
  - **Telegram:** canal de reportes y canal de ajustes. El bot token vive en el backend como variable de entorno y no es editable desde la app. El botón **Enviar Prueba** llama a `POST /integrations/telegram/test`.
  - **Mattermost:** URL del servidor, bot token, canal de reportes y canal de ajustes. **Toda la configuración se captura al 100% desde la UI** y se persiste en el backend dentro del subdocumento `mattermost` (`url` y `botToken` incluidos); **no usa variables de entorno**. El botón **Enviar Prueba** llama a `POST /integrations/mattermost/test`.
  - **Discord:** dos webhooks por canal, uno de reportes y uno de ajustes. **Toda la configuración se captura desde la UI** y se persiste en el backend dentro del subdocumento `discord` (`reportWebhookUrl` y `adjustmentWebhookUrl`); **no usa variables de entorno**. Si un webhook queda vacío, ese tipo de notificación no se envía. El botón **Enviar Prueba** llama a `POST /integrations/discord/test`.
  - En la tarjeta, el bot token de Mattermost se muestra enmascarado (`••••••` + últimos 4 caracteres) y los webhooks de Discord se muestran enmascarados (`https://discord.com/api/webhooks/••••/` + últimos 4 del token); los valores completos solo aparecen en el diálogo de edición.
  - `EditIntegrationDialog` recibe `IntegrationProvider { telegram, mattermost, discord }`. Al guardar envía `UpdateIntegration(telegram: ...)`, `UpdateIntegration(mattermost: ...)` o `UpdateIntegration(discord: ...)` con el subdocumento completo vía `PATCH /integrations/{id}`. Si Mattermost está activo, exige URL con esquema `http://` o `https://` y bot token no vacío; los channel IDs pueden quedar vacíos. Si Discord está activo, exige al menos un webhook configurado; cada webhook no vacío debe ser `https`, usar un host oficial de Discord (`discord.com`, `discordapp.com` o sus subdominios) y una ruta que contenga `/api/webhooks/`. Telegram conserva su comportamiento previo.
- **Vistas:** `IntegrationsScreen`, `LocalPrinterSettingsDialog`, `EditIntegrationDialog`.

### 2.5. Matriz de Precios a Productos (`price_to_product`)
- **Propósito:** Parametrizar y sincronizar márgenes de ganancia, precios mínimos y precios mayoristas entre diferentes sucursales.
- **Vistas:** `PriceToProductScreen`.

### 2.6. Configuraciones del Sistema (`app_settings`)
- **Propósito:** Parametrizar reglas operativas y banderas globales que rigen el comportamiento comercial, logístico y financiero en toda la aplicación.
- **Vistas:** `AppSettingsScreen` (`lib/src/modules/settings/view/app_settings/app_settings_screen.dart`).
- **Ubicación en Navegación:**
  - Móvil (`SettingsScreen`): Tarjeta `MenuOptionCard` al final del listado, justo después de *Configuración de Impresora Local*.
  - Escritorio (`home_modules_registry.dart`): Submódulo `HomeSubmoduleItem` al final de la categoría `Modules.settings`, después de *Impresora Local*.
- **Guardado en el `AppBar`:** la acción principal es un `TertiaryMenuButton` “Guardar” (spinner y “Guardando...” mientras persiste) a la derecha de “Recargar”, fuera del alcance de la Zona de Peligro. Un `Badge` ámbar sobre el botón indica cambios pendientes; `_hasUnsavedChanges` compara solo los parámetros que guarda ese botón (la moneda, la tasa y el logo se guardan por su propio flujo inmediato).
- **Cubit / Estado:** `AppSettingsCubit` y `AppSettingsState` (`lib/cubits/app_settings/`), inyectado globalmente en `ProviderContainer` como Singleton en `getIt<AppSettingsCubit>()` y precargado en `SplashScreen`.
- **Parámetros Configurados (`AppSettingModel` / `UpdateAppSetting`):**
  - `useDefaultProfitMargin` (bool): Habilitar o no el cálculo automático de margen de ganancia por defecto.
  - `defaultProfitMargin` (double): Porcentaje de margen sugerido (ej. 20.0%).
  - `useExpirationDates` (bool): Habilitar seguimiento de lotes y alertas de caducidad.
  - `invoiceExpirationAndBatchMode` (`ProductFeatureScope`): Controla la captura informativa de **Vencimiento** (`MM/yy` o `MM/yyyy`) y **Lote** por línea en facturas y órdenes/cotizaciones (`none` por defecto). `none` no muestra los campos; `some` los muestra solo en productos con `trackExpirationAndBatchInInvoice`; `all` los muestra en todos los productos **inventariables** (nunca servicios ni no inventariables). No se integra con `expiration_logs` ni con el lote real descontado del inventario; tampoco se indexa. Límites: `expirationDate` 12 caracteres, `batchCode` 64.
  - `saleUniqueIdMode` (`ProductFeatureScope`): Controla el **Identificador Único** por línea (`none` por defecto). Con `none` todo se comporta como antes y la Terminal de Venta sigue visible. Con `all` o `some` la Terminal se oculta (Home, menú, atajos y ruta directa) y se aplica la regla de UID: si el campo está vacío la cantidad es normal; si tiene valor exige exactamente **1 unidad base**, sin bonificación (`bonQuantity == 0`), `conversionFactor == 1` y sin repetir el UID dentro del documento. `some` solo aplica a productos con `trackUniqueIdInSale`; `all` solo a productos inventariables. Límite: 64 caracteres.
  - `saleUniqueIdLabel` (String): Etiqueta visible del identificador único (`UID` por defecto, máx. 32). Se usa en captura, visores e impresión; no cambia la regla de negocio.
  - `useOrders` (bool): Habilitar módulo comercial de órdenes y pedidos.
  - `useQuotations` (bool): Habilitar emisión de cotizaciones y presupuestos/proformas.
  - `allowNegativeStock` (bool): Permitir ventas aun sin existencias físicas en la sucursal.
  - `alertMinStock` (bool): Activar alertas visuales de existencia mínima.
  - `defaultPaymentTermDays` (int): Días de crédito predeterminados para facturación.
  - `useHoldSales` (bool): Permitir pausar carritos en terminal de venta.
  - `useQuickProductSearch` (bool): Abrir directamente el buscador rápido con botones de agregar y quitar cantidad al agregar productos en móvil (facturas, órdenes y cotizaciones; por defecto: `false`).
  - `autoAddProductByCodeInTerminal` (bool): Permite que la Terminal de Venta agregue el producto al carrito cuando el texto escrito o escaneado coincide exactamente con su código (**`true` por defecto**). Apagada exige seleccionar el producto de la lista de resultados; el Enter con un único resultado sigue agregando. La decisión vive en `AppSettingsPolicy.autoAddProductByCodeInTerminal` y solo aplica a la Terminal de Venta; el backend solo persiste la bandera.
  - `currency` (`AppCurrency`): Moneda global del sistema (`NIO`, `USD`, `HNL`, `GTQ`, `CRC`, `COP`, `MXN`, `EUR`; por defecto `NIO`). Solo define el símbolo visual usado por `NumberFormatter` en pantallas, tickets y reportes; no convierte montos existentes.
    - El símbolo se resuelve mediante `NumberFormatter.configureCurrencyResolver`, registrado por `AppSettingsCubit` al construirse. Así, cualquier pantalla, PDF o ticket que use `NumberFormatter` adopta la moneda automáticamente.
    - El contador de efectivo (`cash_counter`) mantiene sus denominaciones físicas de Córdobas y Dólares y no cambia con esta configuración.
  - `secondaryCurrency` (`AppCurrency`): Moneda secundaria informativa (`USD` por defecto). Se muestra junto a la moneda principal en la tile superior de configuración; no convierte montos ni modifica precios.
  - `exchangeRate` (double): Tasa informativa donde `1` unidad de la moneda secundaria equivale a `exchangeRate` unidades de la moneda principal. `0.0` significa “sin configurar”. No se usa en cálculos, tickets ni reportes.
    - La tile “Moneda y tasa de cambio” es el primer elemento de `AppSettingsScreen`. Al tocarla se abre `showCurrencySettingsDialog`, que guarda únicamente `currency`, `secondaryCurrency` y `exchangeRate` mediante un PATCH parcial.
    - El botón “Guardar” del `AppBar` conserva el resto de parámetros y no sobrescribe la moneda ni la tasa.
  - `showInvoiceTotalInSecondaryCurrency` (bool): Muestra el equivalente del total de facturas en la moneda secundaria (`false` por defecto).
    - La opción se controla con el switch “Mostrar total de facturas en moneda secundaria (USD)” debajo de la tile de moneda y se guarda con el botón “Guardar” del `AppBar`.
    - El equivalente aparece después del total final en el visor de facturas, el ticket térmico (imprimir/compartir) y el PDF A4.
    - Solo se muestra si la moneda secundaria es distinta a la principal y la tasa es mayor que cero. No modifica montos, pagos, cuentas por cobrar ni inventario.
    - La línea usa el formato `Total(USD): US$27.31`.
  - `showInvoiceItemsSummary` (bool): Muestra el resumen de **Total ítems** y **Total cantidad** (incluyendo bonificaciones) en el visor, ticket térmico y PDF A4 de facturas (`false` por defecto).
  - `showInvoiceOrderCreator` (bool): Muestra el nombre de quien creó la orden o cotización de origen (`Tomado por: <nombre>`) en el visor, ticket térmico y PDF A4 de facturas (`false` por defecto).
  - `chargeConvertedOrdersToShift` (bool): Cuando `useShifts` está activo, si el usuario tiene un turno abierto en la sucursal de la orden o cotización, la factura se carga a su caja; si no tiene turno activo y `requireShiftForConvertedOrders` está desactivado, factura sin asignar turno (`false` por defecto).
  - `requireShiftForConvertedOrders` (bool): Cuando `useShifts` y `chargeConvertedOrdersToShift` están activos, exige un turno abierto en la sucursal antes de convertir una orden o cotización a factura; si no hay turno, la conversión se bloquea (`false` por defecto).
  - `allowCancellationsOutsideShift` (bool): Permite solicitar y aprobar la anulación de facturas y recibos aunque pertenezcan a un turno ya cerrado (`false` por defecto). Los arqueos de turnos cerrados conservan sus totales almacenados y no se recalculan; los reportes vivos de la fecha sí cambian y el reembolso de efectivo no se registra automáticamente, por lo que debe gestionarse fuera del sistema.
  - `roundUpInvoiceTotals` (bool): Activa el **modo legado** de redondeo: subtotal de línea hacia arriba y descuentos hacia abajo para que subtotal y total queden en unidades enteras de la moneda (`false` por defecto). La normalización normal de `InvoiceTotalsPolicy` (micro-centavos) se aplica siempre; esta bandera solo cambia el modo. No agrega una línea de redondeo; el ajuste queda integrado en los importes. Solo aplica a facturas nuevas (directas, anónimas y conversiones); no modifica órdenes, cotizaciones ni facturas existentes.
  - `useClientPreferredPrices` (bool): Habilita los precios preferenciales por cliente (**`true` por defecto** para conservar el comportamiento histórico). Encendido muestra el selector de nivel de precio en el alta/edición de clientes y aplica ese nivel al seleccionar el cliente en terminal de venta y facturación (incluidas órdenes y cotizaciones creadas desde esos flujos). Apagado oculta el selector y el carrito conserva los precios actuales. La decisión vive en `ClientPricePreferencePolicy`; “Sin Preferencia” se representa con `usePreferredPrice = false` y nivel `1`.
  - `useExtraPrices` (bool): Habilita los niveles **5** y **6** (`salePrice5`/`salePrice6`) en perfiles de venta, transferencias, compras, clientes y condiciones (`false` por defecto). Apagado oculta los niveles 5/6 pero **no borra** los datos; las policies los ignoran y los editores conservan los valores ocultos.
  - `priceLabels` (`PriceLabelsSettings`): Objeto anidado `price1..price6` con etiquetas visuales de hasta 8 caracteres. Se edita con el diálogo “Nombre de los Precios” (`price_labels_settings_dialog.dart`) y guardado parcial inmediato; no modifica cálculos ni nombres de campos en BD.
  - `useAbonoReceivedAmount` (bool): Muestra el campo "Dinero Recibido" en el abono rápido y calcula el cambio contra el monto abonado (`false` por defecto). Apagado conserva el flujo histórico de un solo monto; encendido permite abonar 300 y recibir 500 con cambio 200. La decisión vive en `AbonoPaymentPolicy`. Tarjeta/transferencia no cambian.
  - `companyLogoUrl` (`String?`): URL pública de la imagen corporativa global de la empresa. Es un parámetro **solo estético**; no se usa en facturas, tickets, reportes ni cálculos.

#### Regla de negocio: Vencimiento/Lote y UID

- **Vencimiento y Lote son informativos.** No consumen lotes reales, no validan caducidad contra la fecha actual y no se indexan. Su captura y visualización se controla con `invoiceExpirationAndBatchMode`; `all` solo cubre productos inventariables.
- **UID es opcional por línea.** Con `uniqueId` vacío se permite la cantidad y bonificación normales. Con `uniqueId` no vacío se exige una unidad base (`quantity == 1`, `bonQuantity == 0`, `conversionFactor == 1`) y el UID no puede repetirse dentro del mismo documento. Se permite otro `SaleItem` del mismo producto con otro UID.
- **Alcance por documento.** La unicidad del UID no es global y no usa índice; un serial devuelto puede volver a venderse en otro documento. La Terminal de Venta se oculta con `saleUniqueIdMode != none` porque agrupa líneas por producto y no puede representar dos unidades serializadas del mismo producto.
- **Aplicación transversal:** la regla vive en `SaleTrackingPolicy` y se valida en facturación de clientes, anónima, proforma/pedidos, notas de crédito y devoluciones; `WriteInvoiceCubit` valida también facturas, órdenes y cotizaciones. El backend repite la validación al escribir y deja tolerantes los modelos de lectura históricos.
- **Detalle operativo:** ver [`commercial.md`](./commercial.md#28-seguimiento-de-vencimientolote-y-uid-transversal) y las observaciones pendientes en [`observaciones_vencimiento_lote_uid.md`](../observaciones_vencimiento_lote_uid.md).

#### Reglas de negocio: conversión de órdenes/cotizaciones a factura con turnos

Aplica al endpoint `POST /api/v1/orders/make-invoice/{order_id}`, usado tanto para **órdenes** como para **cotizaciones**. Las banderas se evalúan en cascada:

| `useShifts` | `chargeConvertedOrdersToShift` | `requireShiftForConvertedOrders` | Resultado |
| :---: | :---: | :---: | :--- |
| `false` | cualquiera | cualquiera | La conversión no interactúa con turnos; la factura se guarda con `shiftId = null`. |
| `true` | `false` | cualquiera | La conversión **no se carga al turno**, aunque el cajero tenga uno abierto. El frontend no envía `shiftId` y el backend lo descarta. |
| `true` | `true` | `false` | Si el cajero tiene un turno abierto en la sucursal de la orden/cotización, la factura se carga a ese turno. Si no tiene turno, se factura con `shiftId = null`. |
| `true` | `true` | `true` | Se exige un turno abierto en la sucursal. Si no existe, `ShiftGuard.ensureShiftReady` ofrece abrirlo y cancela la conversión si el usuario no lo abre; el backend rechaza la petición con HTTP 400 si llega sin `shiftId`. |

- **Valores por defecto:** las tres banderas son `false`.
- **Precedencia:** `requireShiftForConvertedOrders` solo tiene efecto cuando `useShifts` y `chargeConvertedOrdersToShift` están activos.
- **Implementación:** `AppSettingsPolicy.convertedOrderShiftPolicy` en `current_orders` y `current_proforma`; `ShiftGuard.ensureShiftReady` y `ShiftCubit` aplican la decisión. El backend aplica la regla en `OrdersController.convert_order_to_invoice` y valida el turno en `InvoiceRegister`/`validate_shift_link`.
- **Alcance:** esta excepción aplica solo a la conversión de órdenes y cotizaciones. La facturación directa desde terminal de venta mantiene su propia validación de turno.

#### Regla de negocio: precios preferenciales de clientes

- **Bandera:** `useClientPreferredPrices` (`true` por defecto).
- **Origen de la decisión:** `ClientInDb.usePreferredPrice` + `ClientInDb.defaultPriceLevel`. `usePreferredPrice = true` aplica el nivel `1..maxPriceLevel` (`4` por defecto, `6` con `useExtraPrices`); `false` significa “Sin Preferencia” y se guarda con nivel `1`. Un nivel `0` o fuera del rango activo tampoco aplica preferencia.
- **Alta/edición:** el selector “Nivel de precio predeterminado” (widget compartido `ClientPriceLevelDropdown`) solo aparece con la bandera activa. Los clientes nuevos creados desde la app nacen en `false` + `1`; los existentes conservan su bandera y nivel, y un documento persistido/legacy sin `usePreferredPrice` se lee como `true` con su nivel actual (o `1` si falta). No hay migración de datos.
- **Selección:** al elegir un cliente en terminal de venta o facturación, `ClientPricePreferencePolicy` devuelve el nivel solo si la bandera global está activa, `AppSettingsCubit.currentSettings` ya está cargado, el cliente tiene `usePreferredPrice = true` y el nivel está dentro de `1..maxPriceLevel`. Con “Sin Preferencia” o con ajustes aún no cargados no se modifican el nivel seleccionado ni los precios del carrito. El acceso al ajuste se hace con `getIt<AppSettingsCubit>().policy` y guards `getIt.isRegistered<AppSettingsCubit>()` + `currentSettings != null` para tests unitarios y arranque.
- **Implementación:** `packages/kardex_business/lib/src/core/policies/clients/client_price_preference_policy.dart`; el backend solo persiste `useClientPreferredPrices`, `usePreferredPrice` y `defaultPriceLevel`, sin lógica de repreciso.

#### Regla de negocio: precios extra y nombres visuales

- **Bandera:** `useExtraPrices` (`false` por defecto). Activa los niveles `5` y `6` (`salePrice5`/`salePrice6`) en perfiles de venta, transferencias, compras, clientes y condiciones. `AppSettingsPolicy.maxPriceLevel` devuelve `4` o `6` y `activePriceLevels` alimenta los dropdowns.
- **Apagado:** los datos guardados en niveles 5/6 **no se migran ni se borran**. Se ocultan en los editores; en condiciones de precio el diálogo conserva internamente las condiciones ocultas y solo muestra las activas; el selector de cliente muestra “Sin Preferencia” sin mutar el nivel guardado; la terminal ignora borradores con nivel 5/6 al cargarlos.
- **Nombres:** `priceLabels.price1..price6` son etiquetas visuales con `PriceLabelsSettings.maxLength = 8`. Se editan en `price_labels_settings_dialog.dart` con guardado parcial inmediato y botón Restaurar; el backend solo persiste y no valida longitud.
- **Desactivación:** la opción está pensada para activarse y mantenerse encendida. Al intentar apagarla se muestra `extra_prices_disable_confirmation_dialog.dart`, que advierte que las cotizaciones, pedidos y ventas existentes con 5/6 pueden quedar inconsistentes y exige marcar una casilla de reconocimiento. **Riesgo aceptado:** si se desactiva y luego se editan/cobran líneas persistidas con nivel 5/6, la pantalla puede mostrar un nivel activo mientras el documento conserva el 5/6.
- **`lite`:** no habilitar `useExtraPrices` en producción hasta sincronizar o actualizar `lite`; sus editores actuales pueden borrar preferencias de cliente y condiciones 5/6.
- **Implementación:** `AppSettingsPolicy`, `PriceConditionPolicy`, `SalePriceResolver`, `ClientPricePreferencePolicy`, `ProductPriceEditorScreen`, `PriceLevelDropdown`, `TerminalPriceLevelDropdown`, `ClientPriceLevelDropdown`, `price_conditions_editor_dialog.dart`, `purchase_product_form.dart` y `TransferItem`.

#### Regla de negocio: redondeo y totales de factura

- **Policy:** `InvoiceTotalsPolicy` ([`../invoice_totals_policy.md`](../invoice_totals_policy.md)) normaliza subtotales, descuentos de línea y descuento global. Es pura, trabaja en micro-centavos y garantiza que la suma de líneas cuadre con la cabecera.
- **Modo normal (siempre activo):** con `roundUpInvoiceTotals=false`, la policy usa micro-centavos y reparte centavos residuales por mayor remainder. No es “sin cálculo”: es el modo exacto con reparto final.
- **Bandera:** `roundUpInvoiceTotals` (`false` por defecto). Solo activa el **modo legado** de la policy.
- **Modo legado:** subtotal de línea hacia arriba a la unidad entera de la moneda; descuentos de línea y global hacia abajo. Una línea de `C$10.12` pasa a `C$11.00` y un descuento de `C$1.01` pasa a `C$1.00`.
- **Sin línea adicional:** el ajuste queda integrado en subtotales/descuentos; no se agrega un campo ni una línea “Redondeo”.
- **Alcance:** solo facturas nuevas (facturación directa, anónima y conversión de órdenes/cotizaciones). Las órdenes, cotizaciones y facturas existentes no se recalculan.
- **Implementación frontend:** `InvoiceRounding` se configura desde `AppSettingsPolicy.roundUpInvoiceTotals`; `calculateInvoiceTotal` delega en la policy y `projectedInvoiceTotal` conserva el fallback cuando la bandera está apagada. El mixin `InvoiceTotalsRecalculator` aplica el resultado en terminal, anónimas y facturas de cliente; `CommercialProductResult` expone los overlays. Las conversiones de pedidos usan `projectedInvoiceTotal` para el pago y el total mostrado.
- **IVA:** la policy no calcula IVA. Con `useFiscal` activo, `AppSettingsPolicy` fuerza `roundUpInvoiceTotals=false`; el proveedor fiscal calcula el impuesto después sobre los subtotales normalizados.
- **Backend:** `InvoiceRegister` lee `AppSettingsTool` y `normalize_invoice_discounts` delega en la misma policy.

#### Capa de decisiones: `AppSettingsPolicy`

Las reglas anteriores no se evalúan en cada pantalla. Están centralizadas en una **Policy** pura:

- **Ubicación:** `packages/kardex_business/lib/src/core/policies/app_settings/`.
- **Acceso:** `getIt<AppSettingsCubit>().policy` o `context.watch<AppSettingsCubit>().policy`.
- **Cubit delgado:** `AppSettingsCubit` solo expone `policy` y `currentSettings`; no mantiene getters por bandera. Así hay una sola forma de consultar cada decisión.
- **Convención de retorno:**
  - `bool` para una decisión binaria (`hasExchangeRate`, `showsExchangeRateStatus`).
  - `enum` para varias salidas (`ConvertedOrderShiftPolicy`, `SecondaryCurrencyAvailability`).
  - objeto opcional cuando puede no existir (`SecondaryCurrencyPaymentTerms?`, `SecondaryCurrencyDisplay?`, `SuggestedPrice?`).
  - objeto respuesta cuando siempre hay un resultado compuesto (`InvoiceDisplayConfig`).
- **Decisiones cubiertas:**
  - `convertedOrderShiftPolicy`: traduce las tres banderas de turnos a `never`, `optional` o `required`.
  - `paymentAvailability`: `disabled`, `sameCurrency`, `missingExchangeRate` o `available`.
  - `invoiceDisplayAvailability`: mismas reglas para el total secundario.
  - `secondaryCurrencyPaymentTerms`: solo existe si se puede cobrar en moneda secundaria.
  - `invoiceSecondaryCurrencyDisplay`: solo existe si se puede mostrar el total secundario.
  - `suggestedPriceFor(...)`: devuelve `SuggestedPrice?` con el precio base y el equivalente por unidad.
  - `clientPricePreferenceFor(...)`: devuelve `ClientPricePreferencePolicy` con el nivel dentro de `1..maxPriceLevel` o `null` (“Sin Preferencia”).
  - `invoiceDisplayConfig`: objeto respuesta con las banderas de visualización.
- **Transiciones:** `policy` es una vista calculada de `currentSettings`. Durante `Saving` conserva la configuración anterior; en `Loaded` adopta la nueva; en `Error` usa `lastSettings`; en `clear` vuelve a defaults. El formulario de settings mantiene su draft local y solo se sincroniza en `Loaded`.

Ver [`../policy_object.md`](../policy_object.md) para el patrón completo.

#### Identidad de la Empresa (`companyLogoUrl`):
- La sección **“Identidad de la empresa”** es el primer bloque de `AppSettingsScreen`.
- Permite **subir, cambiar o quitar** una imagen desde la galería. Al elegirla se abre el mismo editor de recorte cuadrado (1:1) que usa el alta de productos (`showAdaptiveImageCropper` de `croppy`); el resultado se limita a 720 px y se codifica como PNG para conservar la transparencia original antes de subirse.
- Al confirmar el recorte, la imagen se sube mediante `ImageUploader` al almacenamiento de imágenes y se guarda la URL con un `PATCH` parcial inmediato de `companyLogoUrl`; no requiere pulsar “Guardar”.
- El logo se muestra en:
  - El `AppBar` del `HomeScreen` (si no existe, se usa el nombre de la empresa como fallback).
  - El `AppBar` del `AdminPanelScreen`.
  - El hero de `MultibranchHomeScreen`.
- La resolución de la imagen en la UI usa `CompanyLogo` (`lib/widgets/design_system/company_logo.dart`), que prioriza bytes locales para la previsualización y usa `CachedNetworkImage` + `AppImageCacheManager` para la URL remota.

#### Uso Operativo del Margen de Ganancia Sugerido:
1. **Editor de Precios de Producto (`ProductPriceEditorScreen`):**
   - El cálculo vive en `AppSettingsPolicy.suggestedPriceFor(...)`, que devuelve `SuggestedPrice?` o `null` si la función está apagada o el costo no es positivo.
   - Si `useDefaultProfitMargin` está encendido y el producto cuenta con costo registrado (`averageCost` o `lastCost`), se renderiza una tarjeta destacada con el porcentaje configurado y el precio sugerido calculado ($\text{Costo} \times [1 + \frac{\text{Margen}}{100}]$).
   - Al pulsar el botón **"Usar Precio Sugerido"**, `SuggestedPriceCard` aplica el valor al primer nivel mediante `PriceLevelSyncController.applySuggestedBasePrice`, actualizando el precio base y su equivalente por unidad extra.
2. **Creación Rápida de Producto con Datos (`CreateProductWithDataDialog`):**
   - Al tipear el costo unitario en el formulario, un `AnimatedBuilder` calcula en tiempo real el precio de venta sugerido y despliega el botón **"Usar Precio Sugerido"** para transferirlo directamente al campo `priceController`.


---

## 3. Repositorios y Fuentes de Datos Involucrados

| Submódulo | DataSource | Repositorio |
| :--- | :--- | :--- |
| Sucursales | `BranchesDataSource` | `BranchesRepository` |
| Usuarios | `UsersDataSource` | `UsersRepository` |
| Periféricos locales | Almacenamiento local / Preferencias | `SharedPreferences` / Hive |
| Notificaciones (Telegram / Mattermost / Discord) | `IntegrationsDataSource` | `IntegrationsRepository` |
| Configuraciones del Sistema | `AppSettingsDataSource` | `AppSettingsRepository` |

---

## 4. Rutas en `app_router.dart`

- `/settings`: Menú principal de configuraciones.
- `/settings/branches`: Listado y edición de sucursales.
- `/settings/users`: Administración de usuarios y roles.
- `/settings/api-keys`: Gestión de credenciales de API.
- `/settings/integrations`: Integraciones de periféricos y notificaciones (Telegram / Mattermost / Discord).
- `/settings/price-to-product`: Asignación de precios a productos.
- `/settings/app-settings`: Parámetros y reglas globales del sistema.
