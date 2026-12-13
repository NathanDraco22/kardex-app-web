## Variantes de Producto — UI Completa y Operación (2026-12-13)

- **Objetivo:** Implementar la configuración, creación, gestión y operación diaria (ventas, compras, entradas y salidas) de **variantes de producto** en `kardex_app_front` (`main`), documentando el módulo en `wiki/product_variants.md`.
- **Configuración (`AppSettings`):**
  - `app_settings_screen.dart`: agregado switch `useProductVariants` (*"Variantes de producto"*) y acceso a `VariantAttributesEditorDialog`.
  - `variant_attributes_editor_dialog.dart` y `lib/widgets/variants/variant_presets.dart`: CRUD de `VariantAttributeDefinition` + presets rápidos (`kBuiltInVariantPresets`: Ropa, Tallas, Calzado, Colores, Sabores, Tamaño).
- **Catálogo de productos (`product_list`):**
  - `write_product_cubit.dart` / `write_product_state.dart`: agregados `createProductWithVariants`, `addVariantsToParent` y `bulkUpdateVariantPrices`.
  - `form_section.dart`, `create_product_dialog.dart` y `variant_builder_section.dart`: toggle *"Este producto tiene variantes"* con tarjeta resumen compacta y diálogo `showVariantBuilderDialog` (presets en 1 clic, checkboxes *"Código distinto por variante"* apagado por defecto y *"Usar el mismo costo y precio para todas las variantes"* encendido por defecto, navegación por teclado con Tab/Enter/Flechas); eliminado listener duplicado de `WriteProductError` y bloqueado el cambio de `productType` al editar padres/hijos.
  - `manage_product_variants_dialog.dart`, `products_table.dart`, `product_list_screen_mobile.dart`: acción *"Variantes"* en productos padre para listar hijos, agregar combinaciones (validando límites 100/200) y actualizar precios en lote, refrescando `ReadProductCubit` al cerrar con cambios.
- **Operación diaria:**
  - `VariantEntryMatrixDialog` (`lib/widgets/variants/variant_entry_matrix_dialog.dart`): diálogo de entradas con checkbox *"Usar el mismo costo para todas las variantes"* (on por defecto) y navegación por teclado.
  - `VariantQuantityMatrixDialog` + `VariantCellInput` + `VariantMatrixGrid`: diálogos ampliados (94% de altura, 580 px mínimo en desktop), inputs de 44 px y sombreado `Colors.amber.shade200`.
  - `sale_terminal`: `ReadTerminalProductCubit` envía `onlyRootProducts: true, includeChildren: true` cuando `useProductVariants == true`; `TerminalProductTile` muestra badge de variantes y stock total; al seleccionar un padre abre `VariantQuantityMatrixDialog` y agrega las variantes al carrito.
  - `purchase_entries`, `inventory_entry` y `inventory_exit`: `SearchProductInBranchDialog` y `CustomProductSearchDelegate` soportan `onlyRootProducts`/`includeChildren`; `inventory_entry` y `purchase_entries` abren `VariantEntryMatrixDialog`, e `inventory_exit` abre `VariantQuantityMatrixDialog(restrictStock: true)` agregando las líneas automáticamente.
- **Pruebas y Documentación:**
  - Creados/actualizados `test/app_settings_variants_test.dart`, `test/create_product_variants_builder_test.dart`, `test/manage_product_variants_dialog_test.dart`, `test/purchase_entry_variants_test.dart`, `test/variant_entry_matrix_dialog_test.dart`, `test/variant_quantity_matrix_dialog_test.dart`, `test/read_terminal_product_cubit_test.dart` y mocks en `test/read_product_cubit_pagination_test.dart`.
  - Creada ficha `wiki/product_variants.md` y enlazada en `wiki/INDEX.md`.
- **Verificación:** `flutter analyze --no-pub` (`No issues found!`), `flutter test --no-pub` sobre variantes/terminal (`25 passed`; `5 passed` en matrices tras ajuste visual).
- **Regla `main`/`lite`:** implementado en `main`; sincronización a `lite` pendiente. Sin commit.

## BranchPolicy y ocultamiento de controles root (2026-12-11)

- **Objetivo:** replicar en frontend la autorización de sucursales y ocultar los controles que no corresponden al usuario `root`, sin bloquear la edición del resto de los datos.
- **Paquete `kardex_business`:** nueva `BranchPolicy` en `packages/kardex_business/lib/src/core/policies/branches/branch_policy.dart` con `creationDecision`, `commerceChangeDecision` e `isRootUser`; exportada en `core.dart`.
- **UI (`main`):** `branches_screen_web.dart` usa la policy para mostrar “Agregar Nueva Rama/Sucursal” solo a root; `create_branch_dialog.dart` recibe `canChangeCommerce` y oculta el switch “Sucursal Comercial” a no-root. El diálogo sigue enviando el valor actual de `isCommerce` para no romper la edición de otros campos.
- **Pruebas:** `test/branch_policy_test.dart` (4 tests) cubre creación, mismo valor, cambio real y comparación exacta de id.
- **Regla `main`/`lite`:** implementado en `main`; el paquete y la pantalla de sucursales son compartidos, por lo que la sincronización a `lite` queda pendiente con `git merge main`.
- **Verificación:** `flutter analyze` global (`No issues found!`), `flutter test test/branch_policy_test.dart` (4 passed).
- Sin commit.

## Documentación wiki de InvoiceTotalsPolicy (2026-12-11)

- **Objetivo:** documentar en `wiki/` la policy `InvoiceTotalsPolicy` del frontend, su espejo con backend, el mixin de recálculo, los overlays de `CommercialProductResult` y los flujos integrados, únicamente en `main`.
- **Nueva página:** `wiki/invoice_totals_policy.md` con contrato, `fromSaleItems`, modos normal/legado, integración UI, alcance, pruebas y paridad.
- **Enlaces actualizados:** `wiki/INDEX.md`, `wiki/project_index.md`, `wiki/policy_object.md`, `wiki/conventions.md`, `wiki/modules/commercial.md`, `wiki/modules/settings.md` y `wiki/fiscal.md`.
- **Aclaraciones:** la policy no calcula IVA; la capa fiscal lo obtiene después. `roundUpInvoiceTotals` solo activa el modo legado; pedidos/cotizaciones usan modo normal. `CreateInvoice.ensureCostAndTotal` es legado.
- **Sin cambios de código, tests ni contratos.** Sin commit.

## InvoiceTotalsPolicy y recálculo de totales de factura (2026-12-11)

- **Objetivo:** implementar en frontend la policy pura `InvoiceTotalsPolicy` (micro-centavos con `BigInt`, modo legado `roundUp`) y aplicarla en Terminal de Ventas, facturas anónimas (web/mobile) y facturas de cliente, manteniendo la paridad con el backend y sin cambiar los tipos `int` de los modelos.
- **Paquete `kardex_business`:**
  - Nueva policy `packages/kardex_business/lib/src/core/policies/invoices/invoice_totals_policy.dart` con `InvoiceLineInput`, `InvoiceTotalsInput`, `InvoiceLineResult` e `InvoiceTotalsResult`; exportada en `core.dart`.
  - `InvoiceTotalsInput.fromSaleItems` reproduce el fallback histórico del backend cuando `price <= 0` o `quantity <= 0` (`subTotal` como precio de una unidad base) y evita inferir dos veces el tipo de descuento.
  - `SaleItem.copyWith` acepta `subTotal`, `totalDiscount` y `total` opcionales para aplicar el resultado de la policy sin mutar el modelo.
- **Integración UI:** mixin `InvoiceTotalsRecalculator` en `lib/src/modules/commercial/shared/`; overlays en `CommercialProductResult`; recálculo en `sale_terminal`, `anon_invoices` (web/mobile) y `client_invoices`; el menú móvil de anónimas envía `saleItemsWithTotals` (líneas ajustadas) al `CreateInvoice`, al total de costo y al cálculo fiscal/pago.
- **Hallazgos OKF corregidos:** formato dirigido solo a los archivos de la implementación; limpieza de `netMicros` y de la doble inferencia de descuento; casos de paridad cross-stack (mixto `subTotal=299`, `itemDiscounts=14`, `itemsNetTotal=285`, `invoiceDiscount=14`, `total=271` y entrada vacía); bitácora agregada.
- **Verificación:** `dart analyze packages/kardex_business` (`No issues found!`), `flutter analyze --no-pub` (`No issues found!`), `flutter test --no-pub test/invoice_totals_policy_test.dart test/invoice_totals_controller_test.dart` (**23 passed**), tests relacionados de facturación/redondeo/controllers/price (**77 passed**). `dart format --output=none --set-exit-if-changed` sobre los 14 archivos de la implementación: sin cambios pendientes. No se ejecutó la suite completa; `flutter test --no-pub test/quotation_order_search_test.dart` confirma el fallo preexistente y ajeno en `test/quotation_order_search_test.dart:154` (`Bad state: No element`).
- **Pendientes:** el preview del diálogo de producto sigue usando el cálculo individual anterior (puede diferir 1 centavo antes de agregar la línea); `ensureCostAndTotal` legado se conserva para compatibilidad y no se usa en los tres flujos integrados. H3 resuelto con los tests de paridad cross-stack.
- **Regla `main`/`lite`:** implementado en `main`; el paquete y las policies son compartidos, por lo que la sincronización a `lite` queda pendiente con `git merge main`. Sin commit.

## Descuento global de factura en Cotizaciones y Órdenes (2026-12-10)

- **Objetivo:** Sincronizar `discountType`, `discountValue` e `invoiceDiscount` al crear cotizaciones/órdenes, permitir agregar, modificar o borrar el descuento global post-creación en `showProformaInvoiceCreatorDialog` (y al facturar en `current_orders`) cuando `useDiscounts` está activo, y reflejarlo en el modal de confirmación, PDF y ticket.
- **Paquete `kardex_business`:**
  - `BaseOrder`, `CreateOrder`, `UpdateOrder` (`clearDiscount`) y `OrderInDb` (`copyWith` con `clearDiscountType`, `itemsNetTotal`) actualizados en `order_model.dart`.
  - `OrdersDataSource.convertOrderToInvoice` y `OrderRepository.convertOrderToInvoice` soportan `discountType`, `discountValue` y `overrideDiscount`.
- **UI y Cubits (`main` únicamente):**
  - `WriteInvoiceCubit` (`client_invoices`) propaga `discountType`, `discountValue` e `invoiceDiscount` hacia `CreateOrder`.
  - `current_proforma/web/invoice_creator/invoice_creator_screen.dart` y `current_orders/web/invoice_creator/invoice_creator_screen.dart` integran `InvoiceDiscountActionChip` (protegido por `DiscountsGateFilter`) y proyectan `invoiceTotal` (estándar y Honduras SAR).
  - `confirm_order_invoice_modal.dart` proyecta `invoiceTotal` considerando `discountType`, `discountValue`, `invoiceDiscount` y régimen Honduras SAR.
  - `SingleOrderTemplate` y `order_printer.dart` suman `order.invoiceDiscount` al total de descuentos.
- **Regla `main`/`lite`:** implementado únicamente en `main` por indicación del usuario (pendiente sincronizar a `lite` si se requiere posteriormente).

## Reporte de Ventas y Flujos Multisucursal en Panel Administrativo (2026-12-08)

- **Objetivo:** Incorporar la versión multisucursal de **Reporte de Ventas y Flujos** en **Reportes del Panel Administrativo**, junto a **Reporte Financiero por Rango**, con un selector múltiple reutilizable de sucursales y desglose por sucursal.
- **Paquete `kardex_business`:**
  - `TotalsQueryParams` agrega `branchIds: List<String>?` e `includeBranchBreakdown: bool`.
  - Nuevo `BranchTotalsSummary` (`reports/branch_totals_summary.dart`) y `TotalsResult` actualizado (`branchId` nullable + `branchBreakdown`).
- **Componentes reutilizables (`lib/widgets/`):**
  - `MultiBranchFilterDialog` / `showMultiBranchFilterDialog` (`dialogs/selectors/multi_branch_selection_dialog.dart`) y `MultiBranchSelectorButton` (`buttons/multi_branch_selector_button.dart`), siguiendo el patrón de `MultiUserSelectionDialog`.
- **Módulo Administrativo (`lib/admin_panel/admin_modules/admin_reports/range_sales_flow_report/`):**
  - `ReadAdminRangeSalesFlowCubit`, `AdminRangeSalesFlowFilterBar`, `BranchBreakdownSectionCard` y vistas responsive (`AdminRangeSalesFlowReportScreen` para Desktop/Tablet/Mobile) reutilizando las 5 tarjetas de `range_finance_report` más el desglose por sucursal cuando hay más de una sucursal.
  - Registrada la ruta `range-sales-flow` (`admin-range-sales-flow-report`) en `app_router.dart` y agregada en `AdminReportsMenuScreen` junto a *Reporte Financiero por Rango*.
- **Verificación:** `dart analyze packages/kardex_business` (`No issues found!`), `flutter analyze --no-pub` (`No issues found!`), `flutter test --no-pub test/multi_branch_selection_dialog_test.dart test/admin_range_sales_flow_report_test.dart` (`2 passed`).
- **Regla `main`/`lite`:** implementado únicamente en `main` por indicación explícita del usuario (pendiente sincronizar a `lite` si se requiere posteriormente).

## Discord en Integraciones con webhooks por canal (2026-12-07)

- **Objetivo:** agregar Discord como tercer proveedor de notificaciones en la pantalla de Integraciones, configurado con dos webhooks (reportes y ajustes) capturados desde la UI, sin variables de entorno, sin alterar Telegram ni Mattermost.
- **Contrato backend:** `discord: { isActive, reportWebhookUrl, adjustmentWebhookUrl }`. `GET /integrations` devuelve el subdocumento; `PATCH /integrations/{id}` acepta `{ "discord": {...} }` con el subdocumento completo; prueba en `POST /integrations/discord/test` (requiere acceso a Configuraciones). Si un webhook está vacío, ese tipo de notificación no se envía.
- **Paquete `kardex_business`:**
  - Nuevo `DiscordIntegration` (`integration/discord_integration.dart`) con `isActive`, `reportWebhookUrl` y `adjustmentWebhookUrl`, constructor `const`, `fromJson` tolerante, `toJson` y `copyWith`; exportado en `models.dart`.
  - `IntegrationModel` incorpora `discord` con default `const DiscordIntegration()` (parámetro opcional, sin romper llamadas existentes) y lo serializa en `toJson`. `UpdateIntegration` agrega `DiscordIntegration? discord` y solo lo incluye si no es `null`.
  - `IntegrationsDataSource.sendDiscordTestNotification()` y `IntegrationsRepository.sendDiscordTestNotification()`.
- **UI (`lib/src/modules/settings/view/integrations/`):**
  - `integrations_screen.dart` agrega una tercera `IntegrationCard` "Discord" con Estado, **Webhook reportes** y **Webhook ajustes** enmascarados (`https://discord.com/api/webhooks/••••/` + últimos 4 del token) y botón **Enviar Prueba** que llama solo a `sendDiscordTestNotification`.
  - `EditIntegrationDialog` ahora recibe `IntegrationProvider { telegram, mattermost, discord }`; título "Editar Discord" y campos "Webhook reportes" / "Webhook ajustes" con `TextInputType.url`, precargados con los valores completos para editar.
  - **Validación:** con Discord activo se exige al menos un webhook no vacío (error bajo ambos campos); cada webhook no vacío debe ser una URI `https` con host oficial de Discord (`discord.com`, `discordapp.com` o subdominios) y ruta que contenga `/api/webhooks/`. Los errores se limpian al editar el campo o cambiar el switch. Al guardar envía `UpdateIntegration(discord: ...)` con `copyWith` de todos los campos.
  - Telegram y Mattermost conservan su comportamiento y validaciones previas.
- **Verificación:** `dart analyze packages/kardex_business` y `flutter analyze --no-pub` sin issues. Tests a cargo del agente QA (no se ejecutaron ni escribieron).
- **Documentación:** `wiki/modules/settings.md` §2.4, tabla de repositorios y descripción de la ruta `/settings/integrations` actualizadas.
- **Regla `main`/`lite`:** el cambio es código compartido (`kardex_business` + UI de settings) e entra por `main`; **sincronización `main` → `lite` pendiente** con `git merge main`. No se implementó en `lite` en esta sesión.

## Mattermost en Integraciones con credenciales editables desde la UI (2026-12-07)

- **Objetivo:** agregar Mattermost a la pantalla de Integraciones como proveedor independiente de Telegram, con URL del servidor y bot token editables desde la UI y persistidos en el backend (no son variables de entorno).
- **Contrato backend:** `mattermost: { isActive, url, botToken, reportId, adjustmentId }`. `GET /integrations` devuelve el subdocumento completo; `PATCH /integrations/{id}` acepta `{ "mattermost": {...} }` con el subdocumento completo; prueba en `POST /integrations/mattermost/test` (Telegram sigue en `POST /integrations/telegram/test`).
- **Paquete `kardex_business`:**
  - Nuevo `MattermostIntegration` (`integration/mattermost_integration.dart`) con `isActive`, `url`, `botToken`, `reportId`, `adjustmentId`, constructor `const`, `fromJson` tolerante, `toJson` y `copyWith`; exportado en `models.dart`.
  - `IntegrationModel` incorpora `mattermost` con default `const MattermostIntegration()` (parámetro opcional, sin romper llamadas existentes) y lo serializa en `toJson`. `UpdateIntegration` agrega `MattermostIntegration? mattermost` y solo lo incluye si no es `null`.
  - `IntegrationsDataSource.sendMattermostTestNotification()` y `IntegrationsRepository.sendMattermostTestNotification()`.
- **UI (`lib/src/modules/settings/view/integrations/`):**
  - Nuevo widget reutilizable `IntegrationCard` (`widgets/integration_card.dart`): título, icono, estado activo/inactivo, filas de información, botón editar y botón **Enviar Prueba** con callback `Future<void> Function()` y estado de carga propio.
  - `integrations_screen.dart` renderiza dos tarjetas independientes (Telegram y Mattermost), cada una con su `isActive`/`reportId`/`adjustmentId`. La tarjeta de Mattermost muestra Estado, URL, Token enmascarado (`••••••` + últimos 4), Report channel ID y Adjustment channel ID.
  - `EditIntegrationDialog` ahora recibe `IntegrationProvider { telegram, mattermost }`; título "Editar Telegram" / "Editar Mattermost" y campos de URL y bot token con `obscureText` + toggle mostrar/ocultar para Mattermost. Al guardar construye `UpdateIntegration(telegram: ...)` o `UpdateIntegration(mattermost: ...)` con `copyWith` de todos los campos.
  - **Validación:** con Mattermost activo se exige URL no vacía con esquema `http://`/`https://` y bot token no vacío (error bajo el campo); los channel IDs pueden quedar vacíos. Telegram conserva su comportamiento previo.
- **Verificación:** `dart analyze packages/kardex_business` y `flutter analyze --no-pub` sin issues. Tests a cargo del agente QA.
- **Documentación:** `wiki/modules/settings.md` §2.4, tabla de repositorios y descripción de la ruta `/settings/integrations` actualizadas.
- **Regla `main`/`lite`:** el cambio es código compartido (`kardex_business` + UI de settings) e entra por `main`; queda pendiente evaluarlo y aplicarlo en `lite` con `git merge main`. No se implementó en `lite` en esta sesión.

## Indicador de margen en el formulario de producto de compra (2026-12-04)

- **Cambio:** en `purchase_product_form.dart` (`_buildSalePrice`) el texto pasó de "Margen sobre costo" a "Margen (unidad): monto (porcentaje)" y el tamaño subió de 11.5 a 13.
- **Color semántico:** margen `<= 0%` en rojo (`Colors.red.shade700`) y margen `> 0%` en verde (`Colors.green.shade700`).
- **Alcance:** afecta al diálogo de producto (desktop/web) y al modal (móvil/tablet), que comparten `PurchaseProductForm`.
- **Verificación:** `flutter analyze --no-pub` del archivo: sin issues.
- **Regla `main`/`lite`:** el archivo es idéntico en ambas ramas; queda pendiente sincronizar con `git merge main`.

## Ajustes visuales en Ventas por Factura, Historial de Facturas y Recibos (2026-12-04)

- **Ventas por Factura (`daily_client_invoices`):** la columna "Hora/Fecha" ahora es "Fecha" y muestra solo la fecha (sin hora); "Monto pagado" se renombró a "Total". La columna Factura conserva `#docNumber` + nombre del cliente.
- **Historial de Facturas (`invoice_history`):** "Numero Factura" ahora es "Factura" con una sola celda de dos líneas (`#docNumber` y nombre del cliente, máx. 2 líneas con ellipsis). La columna Fecha conserva fecha + hora.
- **Historial de Recibos (`receipt_history`):** "Numero Recibo" ahora es "Recibo" con el mismo formato de dos líneas (`#docNumber` y nombre del cliente).
- **Export PDF Ventas por Factura (`invoice_by_user_template`):** encabezados "Fecha" y "Total"; la celda de fecha muestra solo el día. El PDF mantiene sus columnas separadas Factura y Cliente.
- **Verificación:** `flutter analyze --no-pub` sobre los tres módulos y el template del PDF: sin issues.
- **Regla `main`/`lite`:** las carpetas afectadas son idénticas en ambas ramas (`git diff main lite` sin diferencias); el cambio aplica a `lite` y queda pendiente de sincronizar con `git merge main`.

## Precios extra (5 y 6) y nombres visuales de precios (2026-12-02)

- **Objetivo:** Habilitar dos niveles de precio adicionales (`salePrice5`/`salePrice6`) apagados por defecto y permitir etiquetas visuales de hasta 8 caracteres para los seis niveles (`priceLabels`).
- **Paquete `kardex_business`:**
  - Nuevo `PriceLabelsSettings` (`price1..price6`, `maxLength = 8`, defaults `"Precio N"`, normalización/truncado defensivo, `labelFor`, `fromJson`/`toJson`, `copyWith`, equality).
  - `AppSettingModel`/`UpdateAppSetting` con `useExtraPrices` y `priceLabels`; `ProductSaleProfile` y `TransferItem` con `salePrice5/6`.
  - `AppSettingsPolicy` expone `useExtraPrices`, `maxPriceLevel`, `activePriceLevels`, `priceLabels`, `priceLabelFor`; `ClientPricePreferencePolicy`, `PriceConditionPolicy` y `SalePriceResolver` reciben `maxPriceLevel` y los niveles 5/6 se ignoran con la opción apagada.
- **UI de configuración:** nuevo `price_labels_settings_dialog.dart` con guardado parcial inmediato, contador de 8 caracteres y botón Restaurar; switch “Habilitar Precios Extra (Precio 5 y 6)” y tile “Nombre de los Precios” en `AppSettingsScreen`.
- **Desactivación con advertencia:** nuevo `extra_prices_disable_confirmation_dialog.dart` con checkbox de reconocimiento y confirmación explícita antes de apagar el switch. Advierte que las cotizaciones, pedidos y ventas existentes con 5/6 pueden quedar inconsistentes. La feature está pensada para activarse y mantenerse encendida.
- **Riesgos aceptados:** no se corrigieron **ALTO-1** (líneas persistidas en nivel 5/6 si se desactiva) ni **ALTO-2** (transferencias legacy/lite sin `salePrice5/6`). `priceLabels` se valida solo en frontend; `lite` no debe habilitarse en producción hasta sincronizarse.
- **UI comercial:** editor y visor de precios, `PriceLevelDropdown`, terminal (dropdown y badge P5/P6), clientes, condiciones de precio, compras y transferencias adaptados a 4/6 niveles. Con `useExtraPrices` apagado los niveles 5/6 se conservan en BD pero no se muestran; el diálogo de condiciones los mantiene ocultos y el terminal ignora borradores con nivel 5/6.
- **Verificación:** `dart analyze packages/kardex_business` y `flutter analyze --no-pub` sin issues; suite `flutter test --no-pub` **766 passed**, con el fallo preexistente de `test/quotation_order_search_test.dart:154`. Tests nuevos: `extra_prices_and_labels_test.dart`, `price_labels_settings_dialog_test.dart`, `extra_prices_disable_confirmation_dialog_test.dart`, `price_conditions_editor_dialog_test.dart`, `product_in_branch_info_dialog_test.dart`.
- **Regla `main`/`lite`:** implementado en `main`; sincronización con `lite` pendiente por decisión de la tarea.

## Impuesto global en AppSettings e integración en Entradas por Compra (2026-12-01)

- **Objetivo:** Permitir configurar el nombre y porcentaje del impuesto en `AppSettings` (por defecto `IVA` y `15%`, enfocado en México, Centroamérica y Colombia) y usarlo en **Entradas por Compra** para calcular el costo efectivo de inventario y el total de la compra.
- **Paquete `kardex_business`:**
  - Nuevo enum `AppTaxLabel` (`IVA`, `ISV`, `ITBMS` + personalizado) en `lib/src/domain/models/app_setting/app_tax_label.dart`.
  - Agregados `taxName` y `taxRate` en `AppSettingModel`, `UpdateAppSetting` y `AppSettingsPolicy` (`taxName`, `taxRate`, `formattedTaxLabel`).
  - Extendidos `PurchaseEntryPricingPolicy` (`taxAmount`, `taxBasisPoints`, `applyTaxFlags`) y `purchase_entry_model.dart` (`applyTax`, `taxAmount`, `taxName`, `taxRate`).
- **UI de Configuración (`app_settings`):** nuevo diálogo `showTaxSettingsDialog` (`tax_settings_dialog.dart`) y tarjeta resumen `_buildTaxSettingsSummaryTile` en `AppSettingsScreen` con guardado parcial inmediato.
- **UI de Entradas por Compra (`purchase_entries`):** switch por línea **"Aplica \<taxName\> (\<taxRate>%)"** en `PurchaseProductForm` (`PurchaseProductDialog` / `PurchaseProductModal`), actualización en vivo de `_CostSummaryCard`, `_LineTotalsCard`, `_BottomBar`, `PurchaseEntryViewController` y desglose de impuesto en pies de tabla/detalle web y mobile.
- **Regla `main`/`lite`:** implementado en `main`; sincronización con `lite` pendiente.

## Corrección de costos efectivos en Ingreso por Compras (2026-12-01)

- **M-01 (MEDIO):** el resumen del diálogo/modal de producto ahora presenta el costo efectivo por la unidad seleccionada (`displayEffectiveCost`) además de los costos por unidad base y por unidad de precio. La regla de presentación se centralizó en `PurchaseEntryPricingPolicy.effectiveCostPresentations`: empaque discreto → `effectiveBaseUnitCost` como principal; escala decimal continua → `effectivePriceUnitCost` como principal; la unidad seleccionada se muestra cuando difiere y no se duplica. La tabla del formulario, el detalle web y las tarjetas mobile consumen la misma presentación.
- **Mobile:** las tarjetas del formulario y del detalle muestran el costo secundario y el de la unidad seleccionada cuando `conversionFactor != priceUnitFactor`; antes solo mostraban el primario.
- **M-02 (MEDIO):** el formulario mobile muestra “Precio venta / {unidad seleccionada}” con `displaySalePrice` (precio convertido a la unidad seleccionada), igual que la tabla web. Antes mostraba el precio por unidad de precio sin etiqueta. El valor enviado al backend no cambia.
- **Tests:** `test/purchase_entry_effective_cost_ui_test.dart` cubre farmacia (10+2 cajas, 214/tableta y 6,413/caja), unidad intermedia (media caja, factor 15) y mobile; `test/purchase_product_result_test.dart` valida la regla de principal en escala decimal y empaque discreto; `test/purchase_entry_mobile_sale_price_test.dart` valida el precio de venta en unidad seleccionada.
- **Documentación:** `wiki/modules/inventory.md` §2.7 actualizado.
- **Regla `main`/`lite`:** cambio de UI y policy compartida; la sincronización con `lite` queda pendiente.

## Cierre de venta en Terminal sin bloqueos por impresión o borrador (2026-11-30)

- **Objetivo:** evitar que una venta ya facturada en la Terminal quede sin visor, sin aviso y con el carrito lleno cuando falla o se cuelga la impresión, la eliminación de una venta en espera o la apertura del visor.
- **Carrito:** `handleTerminalSaleCompletion` ahora ejecuta `viewController.clear()` inmediatamente después del éxito de la factura, antes de imprimir o abrir el visor. Así se evita el riesgo de volver a cobrar la misma venta y generar una factura duplicada.
- **Venta en espera:** el borrado deja de ser bloqueante. Se ejecuta con `unawaited` y hasta 3 intentos con backoff (2 s y 5 s), timeout de 8 s por intento y 404 tratado como éxito. Si todos fallan, se muestra un diálogo advirtiendo que la factura ya se creó y que no se debe volver a cobrar ese borrador.
- **Impresión:** se lanza en segundo plano con `unawaited`, timeout de 15 s y captura de errores. Si `autoPrintIfEnabled` devuelve `false`, lanza o expira, se muestra un toast de advertencia con el número de factura y se recuerda que puede reimprimirse desde el visor o el historial. La impresión ya no bloquea la apertura del visor.
- **Visor:** `showInvoiceViewerDialog` queda dentro de `try/catch`. Si falla, se muestra un diálogo con “Factura #N creada”, opción “Reintentar visor” y recordatorio del historial; el fallo ya no es silencioso.
- **Verificación:** `flutter analyze --no-pub` sin issues; `flutter test --no-pub` 575 OK.
- **Regla `main`/`lite`:** cambio en código compartido del POS; entra por `main` y se sincroniza a `lite` con `git merge main` en esta misma sesión.

## Sincronización `main` → `lite`: Vencimiento/Lote y UID (2026-11-29)

- **Alcance:** merge local de `main` (`67c29d9d`) en `lite`, integrando Vencimiento/Lote informativos y UID por línea (`eacafc0b`): modelos, policy, app settings, terminal oculta, facturación, órdenes/cotizaciones, notas de crédito, devoluciones, visores y PDFs. Incluye el ajuste de `wiki/INDEX.md` para marcar la feature como disponible en ambas ediciones.
- **Conflicto resuelto:** `GEMINI.md` (ambas ramas agregaron entradas al inicio). Se conservó la entrada de `main` y la entrada previa de sincronización de `lite`.
- **Ajustes exclusivos de lite:**
  - `create_product_with_data_dialog.dart`: switches de Vencimiento/Lote y UID en “Nuevo Producto con Datos”, con gating por policy, advertencia de unidad base y reset al cambiar a servicio/no inventariable.
  - `product_in_branch_factory.dart`: `productInBranchFromProduct` ahora copia `showBasicUnit`, `trackExpirationAndBatchInInvoice` y `trackUniqueIdInSale`; evita perderlos al editar desde el Catálogo de Inventario.
- **Test:** `test/product_type_test.dart` cubre la preservación de flags y `showBasicUnit` en `updateWithProduct`.
- **Invariantes de lite preservadas:** `applicationId` lite; `product-inventory-catalog` activo; `product-movements`, `product-price-catalog` y `advanced-tools` siguen comentados/no expuestos; el Home conserva sus 8 categorías y las rutas lite-only no se tocaron.
- **Verificación:** `flutter analyze --no-pub` sin issues; `dart analyze packages/kardex_business` sin issues; `flutter test --no-pub` 594/594 aprobados.
- **Alcance Git:** merge local en `lite`; sin push a `origin/lite`.


## Vencimiento/Lote informativos y UID por unidad base (2026-11-29)

- **Objetivo:** capturar Vencimiento/Lote de forma informativa y un identificador único (UID/IMEI/Serie) por línea, con reglas de unidad base y unicidad por documento.
- **Configuración:** `invoiceExpirationAndBatchMode` y `saleUniqueIdMode` (`none`/`all`/`some`) más `saleUniqueIdLabel` en `AppSettingModel`, `UpdateAppSetting` y `AppSettingsPolicy`. `all` solo aplica a productos inventariables; servicios y no inventariables quedan fuera. Los switches de producto solo existen para inventariables.
- **Terminal de Venta:** se oculta (Home, menú comercial, atajos y ruta directa) cuando `saleUniqueIdMode != none`; `SaleTerminalGateFilter` se suscribe a `AppSettingsCubit`. También se agregó fallback en `SaleTerminalScreen` y redirect en `app_router.dart`.
- **Regla UID:** `uniqueId` vacío permite cantidad/bonificación normales. Con UID se exige exactamente `quantity == 1`, `bonQuantity == 0`, `conversionFactor == 1` y UID único dentro del documento; se permite otro `SaleItem` del mismo producto con otro UID. `SaleTrackingPolicy` centraliza la validación y se aplica en facturación de clientes, anónima, proforma/pedidos, notas de crédito y devoluciones; `WriteInvoiceCubit` valida también antes de crear factura/orden/cotización.
- **UI de captura:** `ProductSaleTrackingFields` muestra UID/Lote/Vencimiento, advertencia de unidad base y acciones “Usar 1 unidad base” y “Quitar UID”. `QuantityField` sincroniza cambios externos de `initialValue`. La facturación anónima web bloquea la cantidad inline cuando hay UID y valida el documento antes de cobrar.
- **Documentos:** nota de crédito y devolución copian y muestran los campos; viewers/PDFs de factura, orden, nota de crédito y devolución usan `InvoiceDisplayConfig.showExpirationAndBatch/showUniqueId` y omiten valores vacíos.
- **Límites:** `uniqueId` 64, `batchCode` 64, `expirationDate` 12 (`MM/yy` o `MM/yyyy`). Sin índices para los tres campos.
- **Tests:** `test/invoice_item_tracking_test.dart` (11), `test/quantity_field_sync_test.dart`; suite completa 574 OK.
- **Verificación:** `flutter analyze --no-pub` sin issues; `flutter test --no-pub` 574 OK.
- **Documentación:** `wiki/modules/settings.md`, `wiki/modules/commercial.md`, `wiki/modules/product_catalog.md`, `wiki/modules/inventory.md`, `wiki/modules/credit_notes.md` y nuevo `wiki/observaciones_vencimiento_lote_uid.md`.
- **Regla `main`/`lite`:** cambios compartidos de `kardex_business`, POS y viewers; pendiente evaluar/sincronizar `lite`.

## Sincronización `main` → `lite`: Auto Agregar con Código y mejoras de Terminal (2026-11-29)

- **Alcance:** merge de `main` (`80e7a9d4`) en `lite`, integrando el lote: bandera `autoAddProductByCodeInTerminal` (modelo, policy, Ajustes y gating en `processTerminalSearch`), paginación/generación de búsqueda en la Terminal y mejoras de `daily_product_sales` con sus tests.
- **Bandera global:** nuevo `autoAddProductByCodeInTerminal` (bool, `true` por defecto) en `AppSettingModel`, `UpdateAppSetting` y `AppSettingsPolicy` (`packages/kardex_business`). `fromJson` cae a `true` cuando el backend no envía la clave; `UpdateAppSetting.toJson` solo incluye la clave si no es nula.
- **Terminal de Venta:** `processTerminalSearch` (`sale_terminal/shared_actions.dart`) solo ejecuta la búsqueda de coincidencia exacta de código si `AppSettingsCubit` está registrado, `currentSettings` ya cargó y la bandera está activa. La rama `isSubmitted && results.length == 1` (Enter con un único resultado) queda fuera de la condición y no cambia. Aplica a web, tablet y móvil.
- **Ajustes:** `SwitchListTile` “Auto Agregar con Código en Terminal de Venta” en “Módulos y Operaciones”, sincronizado en `_syncWithSettings`, `_hasUnsavedChanges` y PATCH parcial.
- **Tests:** grupo nuevo en `test/app_settings_policy_test.dart` y `testWidgets` en `test/app_settings_screen_test.dart`; se integran también los tests de paginación de Terminal y de `daily_product_sales`.
- **Conflicto resuelto:** `GEMINI.md` (ambas ramas agregaron entradas al inicio).
- **Invariantes de lite preservadas:** `applicationId` lite; `product-inventory-catalog` activo; `product-movements`, `product-price-catalog` y `advanced-tools` siguen comentados/no expuestos; el Home y las rutas lite-only no se tocaron.
- **Verificación:** `flutter analyze` sin issues; `flutter test` 581/581 aprobados en `lite` tras el merge.
- **Alcance Git:** merge local en `lite`; sin push a `origin/lite`.

## Sincronización `main` → `lite`: Arqueo de Usuarios y Movimientos de Caja (Noviembre 2026)

- **Alcance:** merge completo de `main` (`45288e51`) en `lite`, integrando los 3 commits pendientes: selector múltiple de usuarios, movimientos de caja sin turnos (con policy, gate y ajustes de UI) y el arqueo de usuarios con su cliente composite. Merge de 57 archivos (+7,768 / −390).
- **Conflicto resuelto:** `lib/config/app_router.dart`. El auto-merge insertó la ruta `users-arqueo` dentro del bloque comentado de `lite` (junto a `product-price-setting`) y duplicó el import de `user_operations_results`; se movió la ruta fuera del comentario, después de `user-operations-results`, y se dejó un solo import.
- **Exposición en lite:** “Arqueo de Usuarios” y “Movimientos de Caja” quedaron visibles en el Home y en el menú Comercial. “Movimientos de Caja” usa `CashMovementsGateFilter` (solo con turnos apagados); “Arqueo de Usuarios” usa el gate `CommercialSubModules.createInvoice`. El selector múltiple se reutiliza desde `lib/widgets/dialogs/selectors/multi_user_selection_dialog.dart` con búsqueda global.
- **Invariantes de lite preservadas:** `applicationId` lite; `product-inventory-catalog` activo; `product-movements`, `product-price-catalog` y `advanced-tools` siguen comentados/no expuestos; el Home conserva sus 8 categorías de módulo y las rutas lite-only no se tocaron.
- **Verificación:** `flutter analyze --no-pub` limpio; `dart analyze packages/kardex_business` limpio; 74 pruebas dirigidas aprobadas en `cash_movement_and_arqueo_test`, `users_arqueo_cubit_test`, `user_cash_arqueo_card_test`, `users_cash_arqueo_total_card_test`, `user_cash_arqueo_policy_test`, `user_cash_arqueo_pdf_template_test`, `users_cash_arqueo_pdf_template_test`, `multi_user_selection_dialog_test`, `gate_test` y `shift_cubit_test`.
- **Alcance Git:** merge local en `lite`; sin push a `origin/lite` por instrucción del usuario.

## Sincronización completa `main` → `lite` (Noviembre 2026)

- **Alcance:** merge único de `main` (`486456ee`) en `lite`, integrando los 5 commits pendientes: policy de abono con recibido/cambio, grupos de clientes reactivos, niveles de precio de cliente, categorías de producto reactivas, ventas por producto, configuración de impresora y la unificación de **Cotizaciones**.
- **Resultado:** merge sin conflictos textuales; 97 archivos integrados (+4,812 / −1,148).
- **Ajuste semántico:** en `lib/widgets/dialogs/create_product_with_data_dialog.dart` (exclusivo de lite) se eliminó el bloque de precarga con `productCateRepo`, porque `main` migró la selección de categorías al `ProductCategorySelectorField` global. El auto-merge había dejado referencias sin declaración.
- **Invariantes de lite preservadas:** `applicationId` lite, `product-inventory-catalog` activo; `product-movements`, `product-price-catalog` y `advanced-tools` siguen comentados/no expuestos; el Home conserva sus 8 módulos.
- **Verificación:** `flutter analyze --no-pub` limpio; `dart analyze packages/kardex_business` limpio; `flutter test --no-pub` 512/512 aprobados.
- **Alcance Git:** merge local únicamente; sin push a `origin/lite`.
## Cotizaciones unificadas en una sola entrada (Noviembre 2026)

- **Objetivo:** eliminar la duplicidad entre `Cotizaciones (Historial)` y `Buscador de Cotizaciones/Órdenes`, dejando una sola entrada visible llamada **Cotizaciones**.
- **Home:** se retiró el `HomeSubmoduleItem` de `proforma-history`; el ítem `quotation-order-search` ahora se muestra como **Cotizaciones**, en primer lugar de la sección, con el subtítulo "Consulta y búsqueda por cliente o fecha".
- **Menú Comercial:** se retiró la tarjeta de historial (`RouteNames.proformaHistory`) y se renombró el buscador a **Cotizaciones**, ubicándolo antes de "Crear Cotización".
- **Pantallas:** AppBar web/móvil, encabezado móvil y título del PDF del módulo `quotation_order_search` ahora dicen **Cotizaciones**.
- **Atajos:** se eliminó `RouteNames.proformaHistory` de `shortcut_registry.dart` y se renombró el atajo de `quotation-order-search` a **Cotizaciones**.
- **Legado:** la ruta `proforma-history` y `CurrentProformaScreen` se conservan ocultas; no se modificó el filtro inicial del buscador, que sigue abriendo con la fecha de hoy.
- **Documentación:** actualizados `wiki/modules/commercial.md` y `wiki/sistema_gates.md`.
- **Verificación:** `flutter analyze --no-pub` sin issues; `flutter test test/gate_test.dart --no-pub` 7/7 aprobados.
- **Regla `main`/`lite`:** cambio de UI/navegación compartido; la sincronización con `lite` queda pendiente.

## Categorías de Producto Reactivas y Selector Global (Noviembre 2026)

- **Repositorio:** `ProductCategoriesRepository` usa `ReactiveRepository<ProductCategoryInDb>` y elimina su caché interna, el getter `productCategories` y `searchProductCategoryByKeywordLocal`; `createProductCategory`, `updateProductCategoryById` y `deleteProductCategoryById` notifican por `eventStream`. Se conserva la búsqueda remota `searchProductCategoryByKeyword`.
- **Cubits:** `ReadProductCategoryCubit` y `WriteProductCategoryCubit` se movieron a `lib/src/cubits/product_category_cubit/` (se borró la carpeta antigua del módulo) y son globales en `GlobalCubitProvider` (registrados en `getIt` y con `RepositoryProvider.dispose` para el stream). El read cubit escucha eventos, ordena A-Z, expone `ensureLoaded`/`clear`, descarta cargas viejas con contador de generación y emite `HighlightedProductCategory` para conservar el resaltado de creados/actualizados. `AuthCubit` carga categorías al inicializar sesión y las limpia en logout/exit.
- **UI:** nuevo selector `lib/widgets/dialogs/selectors/product_category_selection_dialog.dart` con filtrado local por nombre, opción "Sin categoría", reintento y botón "Crear Categoría de Producto" (crea y selecciona). Nuevo `product_category_selector_field.dart` reutilizable, exportado desde `widgets.dart`; reemplaza los autocompletados de categoría en `create_product_dialog.dart` y `create_product_with_data_dialog.dart`.
- **Listado de productos:** `ReadProductCubit` ya no recibe ni carga categorías; la pantalla de categorías usa los cubits globales y solo llama `ensureLoaded()`, y las acciones de crear/editar dependen del evento del repositorio (se eliminaron `putProductCategoryFirst`, `markProductCategoryUpdated` y `refreshProductCategory`).
- **Tests:** nuevo `product_category_reactive_test.dart` (carga única, alta por evento sin reconsultar); `product_list_visual_test.dart` ajustado al `ReadProductCubit` sin repositorio de categorías.
- **Verificación:** `flutter analyze --no-pub` y `dart analyze packages/kardex_business` sin issues; tests dirigidos 24/24 aprobados. Sin commit.
- **Documentación:** actualizados `wiki/modules/product_catalog.md`, `packages/kardex_business/README.md` y `README_ES.md`.
- **Regla `main`/`lite`:** cambio de código compartido; la sincronización con `lite` queda pendiente.

## Grupos de Clientes Reactivos y Selector Global (Noviembre 2026)

- **Repositorio:** `ClientGroupsRepository` usa `ReactiveRepository<ClientGroupInDb>` y elimina su caché interna; `createClientGroup`, `updateClientGroupById` y `deleteClientGroupById` notifican por `eventStream`.
- **Cubits:** `ReadClientGroupCubit` y `WriteClientGroupCubit` se movieron a `lib/src/cubits/client_group_cubit/` y son globales en `GlobalCubitProvider` (registrados en `getIt`). El read cubit escucha eventos, ordena alfabéticamente y expone `ensureLoaded`/`clear`; `AuthCubit` carga los grupos en la inicialización de sesión y los limpia en logout/exit.
- **UI:** nuevo selector `lib/widgets/dialogs/selectors/client_group_selection_dialog.dart` con búsqueda local, opción "Sin grupo" y botón "Crear Grupo de Clientes"; reemplaza el autocompletado en `create_client_dialog.dart`. La pantalla de grupos y el formulario usan los cubits globales y la lista se refresca por eventos.
- **Listado de clientes:** `ReadClientCubit` ya no carga grupos; solo clientes.
- **Tests:** nuevo `client_group_reactive_test.dart` (carga única y actualización por evento); `gate_test`, `invoice_cancellation_requests_test`, `role_capabilities_test` y `app_settings_screen_test` se ajustaron al `AuthCubit` sin repositorio de grupos.
- **Verificación:** `flutter analyze --no-pub` y `dart analyze packages/kardex_business` limpios; tests dirigidos 22/22 aprobados. Sin commit.
- **Regla `main`/`lite`:** cambio de código compartido; la sincronización con `lite` queda pendiente.

## Abono Rápido con Dinero Recibido y Cambio (Noviembre 2026)

- **Objetivo:** permitir que el abono rápido capture por separado el monto a abonar y el dinero recibido, y que el recibo muestre `Recibido` y `Cambio` contra el abono (no contra la deuda total).
- **Policy:** nueva `AbonoPaymentPolicy` en `packages/kardex_business/lib/src/core/policies/receipts/abono_payment_policy.dart`, con `AbonoCaptureMode`, `AbonoPaymentError` y `AbonoPaymentDecision`. Decide el modo, valida los montos, convierte moneda secundaria, calcula el cambio y construye el `PaymentDetail`. `AppSettingsPolicy.abonoPaymentPolicy` la expone.
- **Bandera:** `useAbonoReceivedAmount` (bool, `false` por defecto) en `AppSettingModel`/`UpdateAppSetting` y `AppSettingsPolicy`; switch "Capturar dinero recibido y cambio en abonos" en `AppSettingsScreen`.
- **Comportamiento:** con la bandera apagada, `FastPaymentModal` conserva el flujo histórico de un solo monto y el sobrepago sobre la deuda; con la bandera activa, muestra "Monto a Abonar" y "Dinero Recibido", exige recibido ≥ abono y calcula el cambio. Tarjeta/transferencia no cambian.
- **Recibo:** sin cambios; `receipt_viewer`, `receipt_printer` y `single_receipt_template` ya muestran `Recibido`/`Cambio` cuando existe `paymentDetail`.
- **Tests:** `abono_payment_policy_test.dart` (tabla completa), `fast_payment_modal_test.dart` (ambos modos, 360 px), `app_settings_policy_test.dart` y `app_settings_screen_test.dart`.
- **Verificación:** `dart analyze packages/kardex_business` y `flutter analyze --no-pub` limpios; `flutter test --no-pub` 465/465.
- **Regla `main`/`lite`:** la bandera, la policy y el modal son código compartido; la sincronización con `lite` queda pendiente por los cambios locales sin commit en `main`.

## Convención transversal de policies (Noviembre 2026)

- **Regla documentada:** toda policy vive en `packages/kardex_business/lib/src/core/policies/<dominio>/`, con una subcarpeta por dominio. El backend replica la estructura en `packages/kardex-business/src/kardex/core/policies/<dominio>/`.
- **Alcance:** no se crean policies en `lib/`, `lib/src/modules/` ni fuera del paquete de negocio. Las decisiones compartidas van en la subcarpeta común equivalente.
- **Documentación:** actualizados `wiki/policy_object.md`, `AGENTS.md` del workspace, `wiki/conventions.md` del servidor y el OKF (`AGENTS.md`, `README.md`, `policy_object.md` front/back y `log.md`).
- **Regla `main`/`lite`:** cambio de documentación compartida; no modifica código ni requiere sincronización de código.

## Acceso a configuración de impresora desde el drawer (Noviembre 2026)

- **Alcance:** agregado un acceso directo a la configuración de impresora local en el drawer del usuario, disponible para cualquier usuario autenticado y sin exigir el permiso `Modules.settings` (`main`; sincronización con `lite` pendiente por instrucción del usuario).
- **UI:** `home_screen.dart` pasa el callback `onOpenLocalPrinterSettings` a `HomeEndDrawer`; el drawer muestra el ítem **"Impresora de este equipo"** con el subtítulo "Ajustes compartidos por todos los usuarios". El diálogo existente se reutiliza sin cambios de persistencia.
- **Alcance del ajuste:** se agregó al diálogo la nota "Estos ajustes se guardan en este equipo y aplican a todos los usuarios".
- **Persistencia:** sin cambios; se conserva la caja Hive `LocalPrintSettings` y sus claves, por lo que no hay migración.
- **Verificación:** `flutter analyze --no-pub` limpio y `flutter test --no-pub` con 439 pruebas aprobadas.
- **Documentación:** actualizados `wiki/sistema_impresion_termica.md` y `wiki/modules/settings.md`.
- **Regla `main`/`lite`:** cambios solo en `main`; la sincronización con `lite` queda pendiente por instrucción del usuario.

## Fix del test de devoluciones (Noviembre 2026)

- **Problema:** `devolutions_selection_test.dart` fallaba porque `DevolutionsScreenWeb._openDevolutionSelection` lee `CreditNotesRepository` del contexto y el test solo proveía `InvoicesRepository`.
- **Fix:** se agregó `_FakeCreditNotesRepository` (devuelve una lista vacía en `getCreditNotesByInvoiceId`) y un `RepositoryProvider<CreditNotesRepository>` en el árbol de prueba; el repositorio se libera con `disposeReactiveRepo` en `addTearDown`.
- **Verificación:** `flutter analyze` limpio; `flutter test test/devolutions_selection_test.dart` (2/2), suite completa de `main` (431 pruebas) y suite completa de `lite` (450 pruebas) aprobadas.

## Sincronización completa `main` → `lite` (Noviembre 2026)

- **Alcance:** merge completo de `main` en `lite` (no solo la policy): `AppSettingsPolicy`, `added settings`, redondeo de facturas, cambios de pagos/recibos, modelos compartidos, tests y documentación.
- **Adaptación lite-only:** `lib/widgets/dialogs/product_inventory_editor_dialog.dart` migrado a `policy.allowNegativeStock` y `SuggestedPriceCard(suggestion: ...)`.
- **Rutas e identidad preservadas:** `product-movements`, `product-price-catalog` y `advanced-tools` siguen comentadas/no expuestas en `lite`; `product-inventory-catalog` permanece activa; `applicationId`, manifests y scripts de la edición lite intactos.
- **Verificación inicial:** `flutter analyze` limpio. `flutter test` ejecutó 449 pruebas; único fallo el preexistente de `devolutions_selection_test.dart`, corregido después en `main` y sincronizado en el merge siguiente.
- **Rama de trabajo:** `sync/main-policy-into-lite`; al validar se actualiza `lite` por fast-forward. Sin push.
- **Regla `main`/`lite`:** el merge baja todo `main`; las diferencias operativas de `lite` se conservan explícitamente.

## Simplificación de `AppSettingsCubit`: solo `policy` (Noviembre 2026)

- **Alcance:** eliminados todos los getters de decisión de `AppSettingsCubit` (`useShifts`, `useOrders`, `useQuotations`, `useExpirationDates`, `useDiscounts`, `useInvoiceCancellations`, `useReceiptCancellations`, `useQuickProductSearch`, `companyLogoUrl`, `hasCompanyLogo`, `currency`, `secondaryCurrency`, `exchangeRate`, etc.). El cubit queda con `policy`, `currentSettings`, `loadSettings`, `updateSettings`, `clear` y `close`.
- **Motivo:** evitar dos formas de acceder a la misma decisión y una superficie pública que crecía con cada ajuste. La policy es la única fuente de lectura.
- **Consumidores migrados:** 7 `GateFilter` (`shifts`, `orders`, `quotations`, `expirationDate`, `discounts`, `invoiceCancellations`, `receiptCancellations`), `ShiftCubit`, `ShiftGuard`, `home_quick_search_dialog`, `home_screen`, `login_screen`, `admin_panel_screen`, `multibranch_home_screen` y `client_invoices_screen_mobile`; todos usan `.policy.<decisión>`.
- **Excepción:** `currentSettings` se conserva porque el formulario de ajustes y el quick search necesitan saber si la configuración ya se cargó (los defaults de `useOrders`/`useQuotations` son `true`).
- **Verificación:** `flutter analyze` limpio; 48 pruebas dirigidas aprobadas (`gate_test`, `shift_cubit_test`, `invoice_cancellation_requests_test`, `invoice_discounts_test`, `app_settings_cubit_policy_test`, `app_settings_screen_test`, `payment_detail_test`).
- **Documentación:** actualizados `wiki/policy_object.md`, `wiki/conventions.md` y `wiki/modules/settings.md` para fijar que el cubit no replica getters.
- **Regla `main`/`lite`:** cambios solo en `main`; al sincronizar `lite`, buscar consumidores de getters eliminados y migrarlos a `.policy`.

## Patrón `Policy Object` y `AppSettingsPolicy` (Noviembre 2026)

- **Alcance:** Implementación del patrón `Policy Object` en `packages/kardex_business` y migración de las decisiones derivadas de `AppSettings` (`main`; sin sincronización a `lite` por instrucción explícita).
- **Dominio (`packages/kardex_business`):** Nuevo `AppSettingModel.defaults`; nueva capa `lib/src/core/policies/app_settings/` con `AppSettingsPolicy`, `ConvertedOrderShiftPolicy`, `SecondaryCurrencyAvailability`, `SecondaryCurrencyPaymentTerms`, `SecondaryCurrencyDisplay` y `SuggestedPrice`; exportada desde `kardex_business.dart`. `BaseBranch.configureTaxIdLabelResolver` ahora acepta `null` y restaura `'RUC'`.
- **Cubit:** `AppSettingsCubit.policy` deriva la policy de `currentSettings`; los getters existentes delegan en ella. Los resolvers de `NumberFormatter`, `InvoiceRounding`, `BaseInvoice` y `BaseBranch` leen `policy`; `close()` limpia todos (incluido `BaseBranch`). `currentSettings` contempla `AppSettingsError.lastSettings`.
- **Puntos migrados:** conversión de órdenes/cotizaciones (`convertedOrderShiftPolicy`), selector de moneda secundaria (`paymentAvailability`), botón de tasa (`showsExchangeRateStatus`), tarjeta y diálogos de precio sugerido (`suggestedPriceFor`), y configuración de visualización de factura (`invoiceDisplayConfig`).
- **Tests:** Nuevos `test/app_settings_policy_test.dart` (22 casos) y `test/app_settings_cubit_policy_test.dart` (6 casos: transiciones Initial/Loaded/Saving/Error/clear + integración de resolvers); `test/payment_detail_test.dart` actualizado a `SecondaryCurrencyAvailability`. `flutter analyze` limpio y tests nuevos aprobados. El suite completo conserva un fallo preexistente en `devolutions_selection_test.dart` (falta `CreditNotesRepository` en el árbol de prueba; no tocado en esta sesión).
- **Documentación:** Nueva `wiki/policy_object.md`; actualizados `wiki/conventions.md`, `wiki/project_index.md`, `wiki/modules/settings.md`, `wiki/modules/commercial.md` y `wiki/INDEX.md`.
- **Regla `main`/`lite`:** cambios solo en `main`; la sincronización con `lite` queda pendiente por instrucción del usuario.

## Reglas de Negocio de Conversión con Turnos (Noviembre 2026)

- **Alcance:** documentación de la cascada `useShifts` → `chargeConvertedOrdersToShift` → `requireShiftForConvertedOrders` para la conversión de órdenes/cotizaciones a factura (`main`; pendiente de sincronizar en `lite`).
- **Wiki:** nueva sección en `wiki/modules/settings.md` y referencia en `wiki/modules/commercial.md`.
- **Reglas:** con `useShifts` solo la conversión no se carga al turno; `chargeConvertedOrdersToShift` habilita la carga; `requireShiftForConvertedOrders` exige turno abierto y bloquea la conversión si falta.
- **Sin cambios de código:** solo documentación.

## Devoluciones en Facturas a Crédito Sin Abonos (Noviembre 2026)

- **Alcance:** Eliminada la restricción que obligaba a usar Notas de Crédito en devoluciones de facturas a crédito; ahora se permiten devoluciones directas sobre facturas a crédito sin abonos (`amountPaid == 0` y `status == open`) manteniendo intacto el comportamiento habitual de contado (`main` y `lite`).
- **Dominio (`packages/kardex_business`):** Agregado `originalInvoicePaymentType` (`String?`) en `BaseDevolution`, `CreateDevolution` y `DevolutionInDb`; agregado `SaleItem.copyWith({int? invoiceItemIndex})`.
- **Elegibilidad y cruce acumulado:** Nuevo helper `lib/src/modules/commercial/devolutions/devolution_eligibility.dart` (`validateInvoiceForDevolution` y `computePreviouslyReturnedByLine`) aplicado en `devolutions`, `client_devolution` y `create_credit_note_dialog.dart`, adjuntando `invoiceItemIndex` y sumando cantidades devueltas entre Devoluciones y Notas de Crédito.
- **Cobranza (`pending_invoice`):** En `ReadPendingInvoiceCubit` (ruta fallback sin composite), filtradas `devolutions` a las vinculadas con facturas pendientes.
- **Correcciones de Auditoría (Críticos `C1–C5` y Altos `A1–A4`):**
  - **C1 / C4:** `DevolutionsRepository.getAllActiveDevolutions` ahora admite `branchId` opcional para operar multi-sucursal en Cuentas por Cobrar; `InvoiceDevolutionTile`, `ViewController`, `PendingInvoiceWebScreen`, `FastReceiptLogic`, `ReceiptCreatorScreen` y los estados de cuenta PDF/PNG solo descuentan devoluciones `confirmed` y bloquean facturas con devoluciones `open`.
  - **C2:** `InvoiceAcreditViewer` y el botón **Abono** (`header_section.dart`) habilitan la liquidación directa en `\$0.00` (**"Liquidar con Devolución / Nota ($0.00)"**) cuando devoluciones confirmadas / NC cubren el 100% de una factura aún abierta.
  - **C3:** Corregido el exceso de `Navigator.pop` (de 3 a 2) en `DevolutionsConfirmationScreen`.
  - **C5:** `InvoiceViewer` / `InvoiceViewerContent` cargan y desglosan devoluciones vinculadas en **Total Neto**, avisan si hay `open` y ocultan **"Solicitar anulación"** ante devoluciones o NC activas.
  - **A1:** `totalCost` en `DevolutionsConfirmationScreen` y `DevolutionConfirmationScreen` usa `SaleItem.lineCost` (incluyendo `bonQuantity`).
- **Verificación:** `dart analyze packages/kardex_business`, `flutter analyze --no-pub` (`No issues found!`) y `flutter test --no-pub` (`22/22 passed` en `devolution_credit_eligibility_test.dart`, `invoice_display_settings_test.dart` y `pending_invoices_statement_test.dart`) en `main` y `lite`.

## Visibilidad Configurable de Anulaciones (`AppSettings`) y Anulación de Recibos (Noviembre 2026)

- **Alcance:** Ocultamiento por defecto desde `AppSettings` (`useInvoiceCancellations = false`, `useReceiptCancellations = false`) e implementación completa de **Solicitudes de Anulación de Recibos** (`main` y `lite`).
- **Dominio y Datos (`packages/kardex_business`):** `useInvoiceCancellations` / `useReceiptCancellations` en `AppSettingModel`/`UpdateAppSetting`; campos de cancelación e `isCancelled` en `ReceiptInDb`; `CommercialSubModules.approveReceiptCancellation`; `cancelledReceiptTotal`/`cancelledReceiptCount` en `ShiftModel`/`ShiftArqueoComposite`; y `ReceiptCancellationRequestsRepository` registrado en `provider_container.dart`.
- **Gates y Configuración:** Nuevos `InvoiceCancellationsGateFilter` y `ReceiptCancellationsGateFilter` aplicados al menú comercial, `home_modules_registry.dart` y botones de solicitar anulación en `invoice_viewer.dart` y `receipt_viewer.dart`; switches agregados en `app_settings_screen.dart`.
- **UI de Recibos y Turnos:** Nuevo módulo `lib/src/modules/commercial/receipt_cancellation_requests/` con cubits reactivos, filtros por estado y botones Aprobar/Rechazar protegidos con `RolePermissionGateFilter([CommercialSubModules.approveReceiptCancellation])`; banner **"RECIBO ANULADO"** en `receipt_viewer.dart`; línea informativa de recibos anulados en `shift_viewer_dialog.dart`, `close_shift_dialog.dart` y `shift_printer.dart`.
- **Verificación:** `dart analyze` en `packages/kardex_business` (`No issues found!`), `flutter analyze --no-pub` (`No issues found!`) y `flutter test --no-pub test/invoice_cancellation_requests_test.dart` (`5 passed`) en `main` y `lite`.

## Solicitudes de Anulación de Factura e Integración en Turnos (Noviembre 2026)

- **Alcance:** Flujo completo de solicitudes de anulación de facturas en `packages/kardex_business` y `kardex_app_front` (`main` y sincronizado en `lite`).
- **Dominio y Datos (`packages/kardex_business`):** Campos `cancelledAt`, `cancelledBy`, `cancellationReason`, `cancellationRequestId` y `isCancelled` en `InvoiceInDb`; `TransactionSubType.invoiceCancellation` en `product_transaction.dart` y `client_transaction.dart`; `CommercialSubModules.approveInvoiceCancellation`; 8 campos `cancelledInvoice*` en `ShiftModel` y `ShiftArqueoComposite`; nuevos `InvoiceCancellationRequestModel`, `InvoiceCancellationRequestQueryParams`, `InvoiceCancellationRequestsDataSource` e `InvoiceCancellationRequestsRepository` (reactivo, registrado en `provider_container.dart`).
- **UI y Seguridad:** Visor de factura (`invoice_viewer.dart`) con banner **"Factura Anulada"** y botón **"Solicitar anulación"**; módulo `lib/src/modules/commercial/invoice_cancellation_requests/` con cubits reactivos, filtros por estado y acciones **Aprobar** / **Rechazar** protegidas con `Gate(RolePermissionGateFilter([CommercialSubModules.approveInvoiceCancellation]))`; rutas y accesos en `route_names.dart`, `app_router.dart`, `commercial_menu_screen.dart` y `home_modules_registry.dart`.
- **Turnos:** Sección **"Facturas Anuladas"** en `shift_viewer_dialog.dart`, `close_shift_dialog.dart` y `shift_printer.dart` (informativa, sin doble resta en arqueo), y badge **"Anulada"** en documentos del arqueo.
- **Verificación:** `dart analyze` en `packages/kardex_business` (`No issues found!`), `flutter analyze --no-pub` (`No issues found!`) y `flutter test --no-pub test/invoice_cancellation_requests_test.dart` (`3 passed`) en `main` y `lite`.

## Sistema Unificado `Gate` con `GateFilter` Componibles (Noviembre 2026)

- **Alcance:** Consolidación de los 7 widgets Gate independientes (`ExpirationDateGate`, `OrdersGate`, `QuotationsGate`, `QuotationsOrOrdersGate`, `RolePermissionGate`, `RootUserGate`, `ShiftsGate`) en un único widget `Gate` (`lib/widgets/gates/gate.dart`) que recibe `List<GateFilter>` (patrón análogo a `inputFormatters`).
- **Filtros y combinadores:** `GateFilter` base, `AnyGateFilter`, `NotGateFilter`, `PredicateGateFilter` y filtros en `lib/widgets/gates/filters/` (`RolePermissionGateFilter`, `RootUserGateFilter`, `ExpirationDateGateFilter`, `OrdersGateFilter`, `QuotationsGateFilter`, `ShiftsGateFilter`), exportados en `lib/widgets/gates/gates.dart` y `lib/widgets/widgets.dart`.
- **Navegación y menús:** `HomeSubmoduleItem` reemplaza las 6 banderas booleanas y `permissions` por `List<GateFilter> gates`, eliminando la duplicación en `HomeShortcutResolver` y la anidación en `DesktopSubmenuPanel`.
- **Documentación y verificación:** Apartado técnico completo en `wiki/sistema_gates.md` (enlazado desde `agents.md`, `wiki/INDEX.md`, `wiki/security.md` y `wiki/sistema_navegacion.md`). `flutter analyze` limpio y `flutter test` (`267` tests en `main`, `286` tests en `lite` tras migrar `add_product_inventory_dialog.dart`).

## Sync `main` → `lite` + Ajustes/Mermas/Solicitudes (Noviembre 2026)

- **Objetivo:** sincronizar `lite` con `main` y reactivar Ajustes, Mermas y Solicitudes de Ajuste.
- **Alcance:** 17 commits de `main`; 276 archivos. Se conservaron branding Lite, catálogo de inventario, edición directa y `useKardex: false`.
- **Conflictos (6):** `app_router.dart`, `home_modules_registry.dart` e `inventory_menu_screen.dart` se resolvieron conservando la estructura Lite y agregando las rutas/menús de ajustes, mermas y solicitudes; los 3 archivos de Gastos se tomaron de `main` (FAB, filtros, layouts).
- **Ajustes/Mermas/Solicitudes:** activos. Usan el flujo estándar y generan transacciones de producto. `product-movements` sigue deshabilitado porque la auditoría sería parcial.
- **Sincronizado desde `main`:** rediseño de Gastos, totales de gastos en Reporte Financiero, banner de vencimientos, `RowColorTool`, preview de importaciones CSV, recorte cuadrado del logo, color del hero desktop y Regla 7 de FAB.
- **Regla FAB:** móvil/listas con `FloatingActionButton.extended` oculto al abrir el teclado; web con `PrimaryMenuButton` en toolbar/cabecera; sin `+` en `AppBar.actions`.
- **Verificación:** `flutter analyze` sin issues; `dart analyze packages/kardex_business` sin issues; `flutter test` 237/237.
## Control de Turnos y Caja (`Shifts` & `ShiftCashMovements`) (Noviembre 2026)

- **Alcance:** Implementación completa del módulo opcional de Control de Turnos y Caja en `packages/kardex_business` y `kardex_app_front` (rama `main`), alineado con `kardex-server`.
- **Dominio y Datos (`packages/kardex_business`):** `useShifts` en `AppSettingModel`/`UpdateAppSetting`; modelos `ShiftModel` y `ShiftCashMovementModel`; `shiftId` opcional en modelos y query params de `Invoice`, `Receipt`, `Devolution`, `CreditNote` y `Expense`; `HttpService.getNullableQuery`, `ShiftsDataSource`, `ShiftCashMovementsDataSource`, `ShiftsRepository` y `ShiftCashMovementsRepository`.
- **Estado Global y Guards:** `ShiftCubit` global en `getIt`/`MultiBlocProvider` enlazado a `AuthCubit` y `AppSettingsCubit.useShifts`; `ShiftsGate` para visibilidad de menú/atajos; `ShiftGuard.ensureShiftReady` e inyección de `shiftId` en terminal de ventas, facturación, cobros, devoluciones y notas de crédito.
- **UI, Impresión y PDF:** `ShiftsView` (`/shifts`), `ShiftStatusButton`, `ShiftManagementDialog`, `OpenShiftDialog`, `CreateCashMovementDialog`, `CloseShiftDialog` (reutilizando `CashCounterDialog`), `ShiftViewerDialog` (optimizado con `GET /composite/shift-arqueo/{shiftId}` para cargar totales, movimientos y pestaña de Documentos en una sola petición), `shift_printer.dart` y `ShiftClosePdfTemplate`.
- **Verificación:** `dart analyze` en `packages/kardex_business` sin issues; `flutter analyze` en `kardex_app_front` sin issues; `flutter test test/shift_cubit_test.dart` con 6/6 pruebas aprobadas.
- **Regla `main`/`lite`:** Cambios implementados en `main` (pendiente commit en `main` y posterior `git merge main` en `lite` para sincronizar).

## Guardar Configuraciones en el AppBar (Noviembre 2026)

- **Problema:** en `AppSettingsScreen` el botón "Guardar Configuraciones" vivía al final del `ListView`, justo antes de la Zona de Peligro; en móvil quedaba al fondo del scroll y en desktop pegado a las acciones destructivas.
- **UI:** el guardado se movió al `AppBar` como `TertiaryMenuButton` blanco (label "Guardar" / "Guardando..." con spinner) a la derecha de "Recargar". Se eliminó el botón inferior.
- **Cambios pendientes:** un `Badge` ámbar sobre el botón indica que hay parámetros sin guardar; `_hasUnsavedChanges` compara solo los campos que guarda ese botón (moneda, tasa y logo se guardan aparte). Los campos numéricos usan `onChanged` para refrescar el indicador sin listeners de controller, evitando `setState` durante el build.
- **Verificación:** `flutter analyze lib/src/modules/settings/view/app_settings/app_settings_screen.dart` sin issues. No había app en ejecución para hot reload.
- **Regla `main`/`lite`:** la pantalla es compartida y debe entrar por `main` y sincronizarse con `git merge main` en `lite`.

## Recorte Cuadrado del Logo de Empresa (Noviembre 2026)

- **Problema:** en Configuraciones → Identidad de la empresa, el logo se elegía con `ImagePicker` directo y se subía sin recorte.
- **Solución:** `AppSettingsScreen` reutiliza `showImageSelectorDialog` / `showAdaptiveImageCropper` (croppy) con proporción 1:1, igual que el alta de productos. El selector admite salida PNG (`encodeAsPng`) para conservar la transparencia del logo; luego se sube con `ImageUploader`.
- **UX:** se conserva el botón Quitar con confirmación; el diálogo también permite cambiar o eliminar el logo. La previsualización pasó a formato cuadrado.
- **Sincronización:** aplica a `lite`; ya entró con el sync `main` → `lite`.

## Imágenes de Producto en Solicitudes de Ajuste (Noviembre 2026)

- **Backend:** `AdjustmentRequestItem` ahora guarda `image` como snapshot tomado del producto al crear/editar la solicitud.
- **Frontend:** `AdjustmentRequestItem` incluye `image`; el formulario y el detalle (web y móvil) muestran la miniatura con `ImageViewerWidget` y un icono de respaldo.
- **Compatibilidad:** las solicitudes históricas sin imagen muestran el icono; no requiere migraciones de Mongo.
- **Archivos:** `adjustment_request_editor_cards.dart`, `adjustment_request_editor_table.dart`, `adjustment_request_item_cards.dart`, `adjustment_request_item_table.dart` y `view_controller.dart`.
- **Regla `main`/`lite`:** el módulo de Solicitudes de Ajuste ya está sincronizado y activo en `lite`; las imágenes aplican a ambas ramas.

## Detalle de Solicitud de Ajuste: Documentos en Columna (Noviembre 2026)

- **Web:** `_ApprovedPanel` ahora muestra `Entrada #...` y `Salida #...` en una columna a ancho completo, con mayor padding y tipografía (11.5 px); el header del detalle subió de 160 a 172 px para evitar overflow.
- **Mobile:** `_ApprovedInfo` reemplazó la fila de botones por una columna; cada `OutlinedButton.icon` ocupa todo el ancho con altura mínima de 40 px y sin `VisualDensity.compact`.
- **Comportamiento:** si solo existe uno de los documentos, el botón único también ocupa todo el ancho.
- **Verificación:** `flutter analyze` sin issues, `flutter test` 214/214, hot reload OK y sin errores de runtime.

## Restricción de Aprobación en Solicitudes de Ajuste (Noviembre 2026)

- **Regla:** solo los roles `Supervisor` y `Admin` pueden aprobar solicitudes de ajuste; `Operador` no puede aprobar.
- **Autoaprobación:** un `Supervisor` no puede aprobar su propia solicitud; un `Admin` sí puede. Toda creación queda en estado `pending` y requiere aprobación explícita.
- **Backend:** `AdjustmentRequestManager` resuelve el rol del aprobador con `UsersRepository` (rechaza usuarios inexistentes o inactivos); el pipeline recibe `approver_role` y `ValidateRequestStep` aplica la regla.
- **Frontend:** `AdjustmentRequestActions` oculta “Aprobar” a Operadores y a Supervisores en sus propias solicitudes; los Admins la ven siempre.
- **Errores:** se agregaron traducciones para `APPROVAL_REQUIRES_SUPERVISOR_OR_ADMIN` y `APPROVER_NOT_FOUND`, y se ajustó el mensaje de `SELF_APPROVAL_NOT_ALLOWED`.
- **Verificación:** `ruff check`, `ty check` y `pytest test/test_adjustment_request_pipeline.py` (10/10) OK; `flutter analyze lib/src/modules/inventory/adjustment_request` sin issues.
- **Regla `main`/`lite`:** es una regla de negocio compartida; debe evaluarse y sincronizarse en `lite`.

## Rediseño del Módulo de Gastos (Noviembre 2026)

- **Contexto:** rediseño completo del módulo de Gastos (Fases 1–3) en la rama `feat/expenses-redesign`.
- **Commits:** `32d93f6c` (base compartida y listas), `c4ddfad9` (reporte y categorías), `9c340903` (formularios, visores y hub).
- **Fase 1:** se creó `expenses/shared/` con configuración de lista, orquestador responsive, métricas, badges, acciones, filtros, KPIs y tabla/tarjetas; se eliminaron las vistas Web/Móvil duplicadas de gastos operativos y de proveedores.
- **Fase 2:** se rediseñaron el reporte (dos campos Fecha Inicio/Fin con presets como atajos, KPIs, detalle paginado 100, consolidado con dona/ranking, exportación CSV/PDF) y el catálogo de categorías (grid responsive, búsqueda, badges, diálogo moderno).
- **Fase 3:** formularios adaptativos (diálogo desktop con `AppDialogHeader`, pantalla completa móvil), parser robusto de montos, preservación de estado/vencimiento, visor compartido de solo lectura y hub renovado.
- **Listas:** `ExpenseListScreen` reutiliza `ExpenseListConfig` para operativos y proveedores; incluye AppBar con título específico, tarjeta compacta de totales/filtros, tabla desktop/tarjetas móvil, skeletons, empty/error, paginación y acciones editar/eliminar con regla de 4 horas; “Marcar como pagado” se habilita solo si el gasto está pendiente.
- **Paginación:** `ReadExpenseCubit.loadMore` deriva el offset de `_serverCountedIds`, usa generaciones de petición/mutación y `loadMoreError`; `loadAll` carga hasta 20 páginas para el reporte.
- **Formularios:** el N° Documento es read-only en edición; `dateId` se genera como `YYYY-MM-DD`; se conservan estado y vencimiento originales si el usuario no cambia el crédito.
- **Fechas:** listas y reporte filtran/muestran `createdAt` como “Registro”; `date` queda como fecha del documento. CSV/PDF también usan `createdAt` y la etiqueta “Registro”.
- **Ajuste posterior (filtros de fechas):** las listas y el reporte usan dos campos separados “Fecha Inicio” y “Fecha Fin” con calendarios individuales, extraídos al componente compartido `ExpenseDateRangeFields`. En el reporte los presets siguen como atajos que rellenan ambos campos; en las listas cada extremo es opcional y el filtro se aplica al cambiar una fecha. Se retiró el `showDateRangePicker` combinado y el pill “Personalizado”. También se corrigieron el desborde del dropdown de categorías con nombres largos y el desborde del estado vacío en ventanas bajas.
- **Ajuste posterior (UI compacta de listas):** el título específico vive en el AppBar junto a refrescar y “Nuevo Gasto”; se retiró el header grande y las cuatro tarjetas KPI. La tarjeta de filtros ahora incluye una barra de totales compacta, dropdown de estado (Todos/Pendientes/Pagados/Vencidos), fechas separadas y el buscador al final. Aplica a Gastos Operativos y Gastos de Proveedores; el reporte conserva su diseño.
- **Reporte:** máximo 2,000 registros cargados (20 × 100); si queda `hasMore`, la vista avisa y la exportación solo incluye los cargados.
- **Verificación:** `flutter analyze` sin issues; `flutter test` completo con **214 tests passed**; `dart analyze packages/kardex_business` sin issues; los tests específicos de Gastos cubren métricas, listas, filtros, reportes, categorías, formularios, visores y hub.
- **Limitación backend (categorías):** `description` e `isActive` no están en el modelo base de Pydantic (`expense_category_model.py` solo declara `name`; no declara `description` ni `isActive`); el frontend los incluye en su modelo/payload, pero el servidor los descarta y la UI usa fallback.
- **Limitación backend (`UpdateExpense`):** el backend no incluye `docNumber`, `expirationDate` ni `supplierName`; el DTO Dart envía vencimiento/proveedor cuando tienen valor, pero el servidor los ignora, y `docNumber` no existe en el DTO de actualización.
- **Limitación backend (`amountPaid`):** existe en el backend y en `AddToAmountRequest`, pero no en `ExpenseInDb` de Dart; los abonos parciales no se muestran ni editan en esta fase.
- **Visor y KPIs:** el visor es de solo lectura; las acciones de escritura están en la lista. Los KPIs de lista se calculan sobre registros cargados/visibles, no sobre el total global del backend.
- **Regla `main`/`lite`:** es UI compartida de Gastos; aplica a `lite` y debe sincronizarse con `git merge main` en esa rama. No hay cambios lite-only.
- **Documentación:** detalle completo en [`wiki/modules/expenses.md`](wiki/modules/expenses.md).

## Gemini Added Memories
- Se identificó la causa de pérdida de datos en la pantalla de Facturación Anónima (`anon_invoices`): a diferencia de `client_invoices` (que mantiene `ClientInvoiceViewController` en su estado padre `_ClientInvoiceScreenState`), `anon_invoices` instanciaba dos controladores independientes en Web y Móvil (`AnonInvoiceTableController` en Web y `AnonInvoiceMobileViewController` en Móvil). Al alternar modo Web a Móvil o redimensionar la ventana, la vista Web se destruía junto con sus datos. Se elaboró el plan de implementación para unificar `AnonInvoiceViewController` en el widget raíz `AnonInvoicesScreen`.
- Se actualizó [shorcut_container.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/shorcut_container.dart) para soportar tanto las teclas de la fila superior de números (`LogicalKeyboardKey.digit0`..`9`) como las teclas del teclado numérico (`LogicalKeyboardKey.numpad0`..`9`). Se cambió la estructura de `keyMapper` a una lista de teclas asociadas por atajo y se iteró sobre cada una en `initState()` para registrar ambas variantes en `activatorMapper`.
- Se implementó el despliegue programático del selector de unidades (`CommercialProductUnitSelector`) al presionar **CTRL+1** en [commercial_product_dialog.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/dialogs/search_products/commercial/commercial_product_dialog.dart). Se vinculó un `FocusNode` (`unitFocusNode`) al `DropdownButtonFormField` en [commercial_product_unit_selector.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/dialogs/search_products/widgets/commercial_product_unit_selector.dart) y en la llamada `onShortcut` de `CtrlKeyTip` se invocó `unitFocusNode.requestFocus()` y `Actions.invoke(unitFocusNode.context!, const ActivateIntent())` para desplegar automáticamente el menú. Se generó además el documento explicativo en `docs/shortcut_dropdown_activation.md`.
- Se generó el archivo de documentación [DIRECTORY_INDEX.md](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/DIRECTORY_INDEX.md) en la raíz del proyecto, detallando el propósito, la arquitectura Onion/BLoC y la distribución de cada carpeta y subcarpeta dentro de `lib/`.
- Se realizó un análisis completo del estado del repositorio (`git status`) y de los cambios en los archivos modificados. Se verificó la implementación de `UnitConversionTool` en los módulos de inventario (entradas, salidas y transferencias) para centralizar la conversión de cantidades y costos base, confirmando que protege contra divisiones por cero. Se validó la corrección en `sale_item_row.dart` para evitar divisiones por cero (`conversionFactor > 1`) y el control de límites en `CommercialProductResult` para `extraUnits`. El análisis estático (`flutter analyze` y `dart analyze`) finalizó sin advertencias ni errores ("No issues found!").
- Se configuró el parámetro `restrictStock` (por defecto `true`) en los diálogos y modales de productos comerciales ([commercial_product_dialog.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/dialogs/search_products/commercial_product_dialog.dart), [commercial_product_modal.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/dialogs/search_products/commercial_product_modal.dart), [search_product_commercial_dialog.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/dialogs/search_products/search_product_commercial_dialog.dart) y [custom_product_commercial_search_delegate.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/dialogs/search_products/custom_product_commercial_search_delegate.dart)). Se corrigió el evento de teclado ENTER en `SearchProductCommercialDialog` para propagar de forma consistente `restrictStock: widget.restrictStock`. En modo Cotización / Proforma (`CommercialDocumentType.quote`), `restrictStock` se establece en `false`, permitiendo ingresar cantidades superiores a las existencias actuales tanto en Web como en Móvil por mouse o teclado, mientras que en Facturación normal se mantiene la restricción estricta de existencias.








- Se implementó el nuevo módulo **Reporte de Ventas y Flujos** ([FinanceRangeReportScreen](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/src/modules/finance/range_finance_report/range_finance_report_screen.dart)) que permite consultar información financiera consolidada en un rango de fechas. Utiliza el componente reutilizable [DatePickerListTile](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/date_picker_listile.dart) en duplas para la Fecha Inicio y Fin (manteniendo coherencia estética y de interacción con el historial de facturas liquidadas) y calcula ventas al contado y a crédito (con costos y utilidades), ingresos reales de caja (flujo de efectivo, tarjeta y transferencia), abonos recibidos y el estado de cuentas por cobrar (créditos liquidados vs pendientes).

- Se implementó la tercera card **Ingresos (Flujo de Caja)** en la pantalla de resumen de finanzas ([totals_summary_view.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/src/modules/finance/daily_operations_results/web/components/totals_summary_view.dart)), desglosando los montos reales ingresados clasificados por **Tarjetas**, **Transferencias**, **Facturas Contado** y **Abonos Contado** con su cantidad de movimientos y total consolidado general.
- Se actualizó el visor de recibos de pago ([receipt_viewer.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/dialogs/viewers/receipt_viewer.dart)) para mostrar el método de pago (`receipt.paymentMethod.display`) debajo del nombre de la sucursal, y si el método de pago no es Efectivo y cuenta con una referencia bancaria no vacía, visualizarla al lado con el formato `" - Ref: ${receipt.bankReference}"`, replicando el comportamiento estético del visor de facturas ([invoice_viewer.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/dialogs/viewers/invoice_viewer.dart)).
- Se integró el flujo de selección de método de pago (`showPaymentConfirmationDialog`) en la creación de facturas a clientes fijos ([client_invoices_screen.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/src/modules/commercial/client_invoices/client_invoices_screen.dart)) tanto en la versión Web como en la Móvil. Este diálogo se activa únicamente cuando se trata de una factura normal (`CommercialDocumentType.invoice`) y el tipo de pago seleccionado es al contado (`PaymentType.cash`), permitiendo al cajero registrar si el pago fue en efectivo, tarjeta o transferencia con su respectivo número de referencia.
- Se actualizó el cubit `WriteInvoiceCubit` ([write_invoice_cubit.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/src/modules/commercial/client_invoices/cubit/write_invoice_cubit.dart)) para marcar las facturas como pagadas y con monto total pagado en el backend si el método resultante es cualquier tipo que no sea crédito (`paymentType != PaymentType.credit`).
- Se agregaron los botones de Exportar PDF (A4), Compartir e Imprimir en los creadores de facturas web tanto para Proformas ([invoice_creator_screen.dart (Proformas)](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/src/modules/commercial/current_proforma/web/invoice_creator/invoice_creator_screen.dart)) como para Órdenes ([invoice_creator_screen.dart (Órdenes)](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/src/modules/commercial/current_orders/web/invoice_creator/invoice_creator_screen.dart)), integrando `SingleOrderTemplate` y `PdfExportTool` para generar el PDF A4.
- Se integraron las devoluciones en el visor de facturas a crédito ([invoice_acredit_viewer.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/dialogs/viewers/invoice_acredit_viewer.dart)). Ahora calcula correctamente el saldo restante restando las devoluciones asociadas a la factura, y añade una fila detallada de devoluciones en el desglose si su total es mayor a cero.
- Se solucionó un bug en [ReadProductCubit](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/src/modules/product_catalog/product_list/cubit/read_product_cubit.dart) al actualizar, agregar o eliminar productos mientras se visualiza un resultado de búsqueda. Se modificó el cubit para actualizar de forma segura e independiente tanto la caché en memoria como la lista visible actual (`currentState.products`), previniendo errores de rango (`RangeError`) y manteniendo la visualización de los resultados de búsqueda activos resaltando correctamente en azul los elementos modificados.
- Se investigaron las causas de incompatibilidad de `image_cropper` (`image_cropper_for_web` / `cropper.js`) en Flutter Web al ejecutarse en dispositivos iOS (Safari e iOS WebViews), identificando problemas de interceptación de gestos táctiles con CanvasKit, límites estrictos de memoria de canvas en Safari para imágenes de cámara de alta resolución, y errores de CORS (`SecurityError`) debido a políticas estrictas de blobs en WebKit. Se plantearon alternativas escritas puramente en Dart (`crop_your_image`, `crop_image` o `croppy`) como soluciones definitivas para eludir el puente HTML/JS en navegadores móviles.
- Se integró de manera global el `ImageViewerWidget` en 16 archivos críticos del sistema para desplegar previsualizaciones de imágenes de productos (en catálogo de precios, buscadores web/móvil, tarjetas de facturación móvil, diálogos de selección de cantidad/descuento comercial, y flujos de transferencias, ajustes de inventario, consulta por sucursal, edición de precios y consulta de inventario actual web/móvil), permitiendo a los usuarios tocar las miniaturas para abrirlas a pantalla completa con soporte táctil completo.
- Se implementó un visor de imágenes compuesto por un widget de previsualización (`ImageViewerWidget` en [image_viewer_widget.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/super_widgets/image_viewer_widget.dart)) y su diálogo a pantalla completa (`showImageViewerDialog` en [image_viewer_dialog.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/dialogs/viewers/image_viewer_dialog.dart)). El widget muestra la miniatura de la primera imagen con efecto hover, y si hay más de una, añade una insignia en la esquina inferior derecha (ej. `+2`). Al hacer tap, abre el diálogo a pantalla completa mostrando un carrusel de imágenes con soporte interactivo para hacer zoom con gestos táctiles (`InteractiveViewer`) y deslizar horizontalmente (`PageView`).
- Se integró la selección y carga de imágenes en el formulario de creación y edición de productos (`CreateProductDialog` en [create_product_dialog.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/src/modules/product_catalog/product_list/dialogs/create_product_dialog.dart) y [form_section.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/src/modules/product_catalog/product_list/dialogs/form_section.dart)). Se agregó el `ImageSelectorWidget` centrado en la parte superior del formulario, enlazando el flujo de estados con variables locales (`_currentImageProvider`, `_selectedImageBytes` y `_isImageDeleted`). Asimismo, se centralizó el envío del formulario en la función asíncrona transaccional `_submitForm()`, la cual realiza la subida de la imagen seleccionada mediante `ImageUploader` y actualiza la URL en el DTO de creación/actualización enviado al cubit, previniendo subidas huérfanas en caso de cancelación.
- Se diseñó e implementó un widget interactivo y premium de selección de imágenes (`ImageSelectorWidget`) en [image_selector_widget.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/super_widgets/image_selector_widget.dart) y su diálogo asociado (`showImageSelectorDialog`) en [image_selector_dialog.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/dialogs/selectors/image_selector_dialog.dart). Este diálogo integra `image_picker` e `image_cropper` configurados con un recorte cuadrado fijo de `1.0:1.0`, límites de resolución máxima de `800x800` píxeles para optimización de catálogo, y compresión forzada a formato **JPG** y calidad **80**. Se crearon las clases selladas de intenciones del usuario `NewImageIntent`, `ChangeImageIntent` y `DeleteImageIntent` para propagar el resultado del diálogo al callback `onIntent` de forma limpia y tipada, logrando una paridad completa de compatibilidad para Web y Móvil. Asimismo, se integró un botón temporal de acceso directo en el `AppBar` de `HomeScreen` (icono `image_search_outlined`) para probar interactivamente el flujo completo del diálogo y sus intenciones de salida.
- Se implementó un Buscador Calculadora interactivo estilo Spotlight de macOS en [spotlight_calculator.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/dialogs/spotlight_calculator.dart) que evalúa expresiones matemáticas en tiempo real mientras el usuario escribe, con soporte avanzado y personalizado para porcentajes comerciales (como "100 - 10%", "10 - 20%" y "(10 + 2) / 3 - 50%"). la tecla ENTER funciona de forma interactiva: si hay operaciones pendientes las calcula y actualiza el campo de texto (estilo "="), y si el campo ya muestra un resultado limpio, vuelve a presionar ENTER para copiarlo al portapapeles y cerrar el diálogo. Cuenta con soporte inteligente de análisis de comas (ej. remueve comas de miles en "15,000" y traduce comas de decimales en "15,5" a puntos) y los resultados se muestran formateados con un máximo de 2 decimales. Se resolvió un bug de doble pop al presionar Escape delegando el descarte al comportamiento nativo de rutas de Flutter.
- Se unificó la lógica del Numpad Calculator táctil en [numpad.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/calculator/numpad.dart) para heredar el mismo preprocesador de porcentajes comerciales y hacer que el botón check (`✓`) funcione interactively: calcula la expresión si hay operaciones pendientes, y retorna/cierra si la barra ya muestra un resultado limpio. Se removió el botón `=` por ser redundante, se configuró el botón `✓` a `flex: 2` para hacerlo el doble de ancho y se aumentó la tipografía general de los números y visualización para mayor legibilidad.
- Se añadió un botón de acceso directo (`IconButton` con icono `calculate_outlined`) en el `AppBar` de `HomeScreen` para permitir lanzar e interactuar con la calculadora de manera directa.
- Se implementó el atajo de teclado global `Ctrl + Space` (Control + Espacio) en [material_app_builder.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/material_app_builder.dart) mediante widgets de `Shortcuts` y `Actions` combinados con la `rootNavigatorKey` de GoRouter. Esto permite llamar a la calculadora Spotlight flotante de forma global e interactiva desde cualquier pantalla de la aplicación.
- Se integró el soporte para el cuarto precio de venta (`salePrice4`) en el flujo de transferencias de inventario, actualizando el modelo `TransferItem` (constructor, `fromJson` y `toJson`) en `packages/kardex_business` y los mapeos web/móvil en el frontend.
- Se añadió la visualización de "Precio 4" en el diálogo informativo de stock del producto por sucursal (`product_in_branch_info_dialog.dart`).
- Se verificó y validó la migración completa al paquete local `kardex_business` (ubicado en `packages/kardex_business`). Tanto el análisis del paquete (`dart analyze`) como el del proyecto principal de Flutter (`flutter analyze`) se ejecutaron de manera exitosa y no reportaron ningún error ni advertencia estática ("No issues found!").
- Se movieron las constantes de `lib/constants/default_values.dart` (como `kSaleClientId` y `kOriginBranchId`) al paquete independiente `kardex_business` (dentro de `packages/kardex_business/lib/constants/default_values.dart`), eliminando el archivo local duplicado de la raíz y adaptando las importaciones en `auth_cubit.dart` de forma limpia.
- Se migró exitosamente la clase `TokenManager` (decodificación y control de expiración de tokens JWT) al subpaquete `kardex_business` (en `packages/kardex_business/lib/src/tools/token_manager.dart`), instalando la dependencia `dart_jsonwebtoken` en el paquete de lógica pura, eliminando el archivo duplicado del frontend y limpiando las importaciones correspondientes en `auth_cubit.dart` y `app_kardex_config.dart`.
- He revisado y tengo en mi contexto el contenido de los modelos de `receipt` y `invoice`: `receipt_model.dart`, `receipt_total.dart`, `invoice_model.dart`, y `invoice_totals.dart`.
- He revisado y tengo en mi contexto el contenido del modelo `devolution.dart`.
- He revisado y tengo en mi contexto el contenido de los archivos `invoice_printer.dart` y `receipt_printer.dart` de la carpeta `tools/printers`.
- He revisado y tengo en mi contexto el contenido de los archivos `devolution_viewer.dart`, `_viewer.dart` y `receipt_viewer.dart` de la carpeta `widgets/dialogs`.
- El usuario quiere que siempre le responda en español.
- El usuario quiere que anote el contexto de nuestra conversación en el archivo GEMINI.md.
- Se han creado las features completas de 'Historial de Recibos' y 'Historial de Devoluciones', replicando la estructura de UI y Cubit de 'Historial de Facturas'.
- Se ha rediseñado la cabecera en `single_invoice_template.dart` para incluir de forma limpia y estética la información completa de la sucursal (logo, dirección, teléfono, email).
- Se han creado las plantillas PDF en tamaño de hoja normal (A4) para Pedidos (`single_order_template.dart`), Recibos de pago (`single_receipt_template.dart`) y Devoluciones (`single_devolution_template.dart`), compartiendo la misma estructura de cabecera premium y datos de la sucursal.
- Se integraron los botones "Exportar PDF (A4)" en los visores de Pedidos (`order_viewer.dart`), Recibos (`receipt_viewer.dart`) y Devoluciones (`devolution_viewer.dart`) para garantizar paridad de funciones en la exportación de documentos con respecto a las Facturas.
- Se realizaron ajustes de diseño en los 4 templates PDF A4 (`single_invoice_template.dart`, `single_order_template.dart`, `single_receipt_template.dart` y `single_devolution_template.dart`) para:
  - Eliminar el prefijo textual `"Fecha: "` de la cabecera superior derecha, dejando solo el valor de fecha y hora.
- Se ha implementado un botón de ordenamiento alfabético toggle (A-Z / Z-A) en las pantallas de creación de factura para Pedidos (`current_orders/invoice_creator_screen.dart`) y Proformas (`current_proforma/invoice_creator_screen.dart`).
- Dicho botón ordena visualmente los items al instante mediante `setState` de forma local (evitando llamar al servidor por ahora).
- Se sincronizó esta ordenación en el `OrderContainer` mutable expuesto por el `InvoiceCreateMediator` en ambos módulos, lo cual garantiza que las operaciones que leen de la cabecera (como "Imprimir", "Compartir" o modales de confirmación de facturación/cancelación) tengan acceso inmediato a la lista ordenada.
- Se implementó el mismo botón de ordenamiento alfabético toggle (A-Z / Z-A) en la tabla de facturación a clientes (`client_invoice_table.dart`) al lado de la columna "Producto". Ordena localmente a través de `ClientInvoiceViewController` y se limpia su estado visual (`_isAscending = null`) al detectar cambios externos por parte del usuario (adiciones, ediciones, remociones).
- Se realizó la migración del control de acceso basado en constantes de tipo String (`lib/constants/const_modules.dart`) hacia enums fuertemente tipados (`Modules` y `CommercialSubModules`) en `lib/src/domain/models/user_role/modules.dart`.
- Se introdujo el widget `RolePermissionGate` en `lib/widgets/gates/role_permission_gate.dart` para manejar de forma declarativa el control de acceso visual (whitelist/blacklist) en la UI de Flutter, integrándose con `AccessManager` de forma limpia.
- Se refactorizaron múltiples pantallas del sistema (`HomeScreen`, menús principales de finanzas, inventario, comercio, configuración, clientes y proveedores) para emplear esta nueva infraestructura declarativa basada en Enums y `.name` en lugar de strings sueltos.
- Se actualizó el formulario de creación y edición de proveedores (`create_supplier_dialog.dart`) para incluir el campo `creditDays` (Días de Crédito), validándolo y formateándolo mediante `IntegerTextInputFormatter` para permitir únicamente valores numéricos.
- Se actualizó la guía `agents.md` agregando una directriz que instruye a los agentes a verificar la disponibilidad de formateadores de entrada predefinidos en `input_formatters.dart` antes de crear nuevos campos de entrada numéricos o decimales.
- Se creó el componente `supplier_selection_dialog.dart` en `lib/widgets/dialogs/selectors/`, el cual funciona similar al selector de clientes, permitiendo buscar y seleccionar proveedores mediante `SuppliersRepository`.
- Se integró el endpoint POST `/products/branch/{branch_id}/by-ids` en el frontend, agregando la nueva entidad de petición `GetProductsInBranchRequest` en `product_model.dart`, el método correspondiente en `ProductsDataSource` y la llamada tipada en `ProductsRepository`.
- Se implementó la persistencia de borradores para la creación de transferencias utilizando `HiveService` en la box `transferDraftBox` a través de la clase [TransferDraftManager](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/src/core/transfer_draft_manager.dart).
- Los borradores se guardan de forma independiente por sucursal, utilizando como clave (`key`) de Hive el ID de la sucursal de origen actual (`getIt<AuthCubit>().currentBranchId`), previniendo inconsistencias al cambiar de sucursal.
- Se refactorizó [CreateTransferNotifier](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/src/modules/inventory/create_transfer/mediator.dart) para permitir una construcción dinámica, aceptando listas de productos, sucursal destino y observaciones previas.
- Se unificó la instanciación de [CreateTransferNotifier](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/src/modules/inventory/create_transfer/mediator.dart) convirtiendo la pantalla Web en un `StatelessWidget` y eliminando la duplicación del notifier, compartiendo el mismo mediador heredado con móvil.
- Se integró `PopScope` en [CreateTransferScreen](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/src/modules/inventory/create_transfer/create_transfer_screen.dart) para interceptar intentos de salida con cambios no vacíos, desplegando un diálogo de confirmación interactivo con las opciones exactas: "Salir y Guardar Borrador", "Salir y no guardar", y "Cancelar".
- Se sincronizó la eliminación del borrador de la sucursal actual cuando la transferencia se crea con éxito en el backend.
- Se crearon las funciones utilitarias `showCommercialProductDialogFromId` y `showCommercialProductModalFromId` en los respectivos diálogos comerciales de productos para encapsular el loader, la consulta del producto por ID y la apertura segura de los diálogos.
- Se integraron los campos de gastos (`expensesTotal`, `expensesPaid`) y el cálculo de gastos pendientes (`expensesOwed`) en el modelo `ExecutiveSummaryInDb`, asegurando total retrocompatibilidad con fallback seguro en `fromJson`.
- Se diseñó e integró la tarjeta de "Resumen de Gastos / Egresos" en `ExecutiveSummaryDetailScreen`, aplicando un estilo premium con fondo en degradado de tonos rojizos/naranjas sutiles y mostrando el desglose de gastos totales, pagados y pendientes.
- Se integraron los campos de gastos por sucursal en el modelo `CommercialBranchDetail` con fallback seguro en `fromJson` para retrocompatibilidad.
- Se implementó el gráfico de pastel de "Gastos por Sucursal" (`_ExpensesPieChartCard`) en el reporte global de administración en `ExecutiveSummaryDetailScreen`.
- Se agregó la sección de desglose de "Gastos / Egresos" en la tarjeta de resumen específico por sucursal en `BranchExecutiveSummaryScreen`.
- Se han implementado e integrado los componentes de visualización `showOperativeExpenseViewerDialog` y `showSupplierExpenseViewerDialog` en `lib/widgets/dialogs/viewers/`, que permiten cargar y visualizar los detalles de gastos operativos y a proveedores. Se integraron con gestos tap (`InkWell`) en los listados Web y Móvil de cada módulo.
- Se implementó el scroll automático centrado (mediante `Scrollable.ensureVisible` con `alignment: 0.5`) y enfoque del teclado para el primer producto móvil que tenga cantidad 0 al intentar guardar una transferencia en `create_transfer_screen_mobile.dart`. Las `GlobalKey<MobileProductCardState>` se aprovisionan a nivel de constructor de `MobileProductCard` para resolver problemas de `currentState == null` y permitir llamar a `setCardColorError()`, pintando la tarjeta de color rojo suave e invalidando el error al ingresar cantidades válidas.
- Se refactorizó la vista de creación de transferencia en móvil extrayendo la tarjeta del producto (`MobileProductCard`), el botón de guardado (`SaveButton`) y sus componentes relacionados al nuevo archivo `mobile/widgets.dart`, aligerando el archivo de pantalla principal. Asimismo, se incorporó la visualización del Stock Disponible (`availableStock`) y el Costo Unitario con iconos informativos estilizados dentro de la tarjeta móvil de cada producto.
- Se ha implementado el módulo **Historial de Entradas por Producto** en `lib/src/modules/inventory/product_entry_history/` con soporte responsivo para Web y Móvil. Permite seleccionar un producto y visualiza un listado con Fecha, Proveedor y Costo Unitario (formateado sin símbolo de moneda a través de `NumberFormatter.convertFromCentsToUnitsCurrency`) de todas las entradas asociadas a dicho producto. Al presionar sobre un elemento, se abre el visor detallado `showEntryHistoryViewerDialog(context, entryHistory)`.
- Se corrigió el problema en el diálogo y modal comercial (`showCommercialProductDialogFromId` y `showCommercialProductModalFromId`) donde al editar un ítem existente (`SaleItem`) no se seleccionaba automáticamente la unidad correspondiente ni la cantidad según el factor de conversión (`previousSaleItem.conversionFactor`). Ahora se busca e identifica la unidad de medida coincidente en `product.extraUnits` (o la unidad base), resolviendo de forma transparente `selectedUnitIndex`, `selectedUnitName`, `conversionFactor` y la cantidad por unidad (`quantity ~/ conversionFactor`). Asimismo, en `invoice_creator_screen.dart` (Proformas/Cotizaciones), se pasó adecuadamente `conversionFactor` y `unitName` al instanciar o actualizar el `SaleItem`.

## Arquitectura de Módulos
La arquitectura de un módulo en este proyecto Flutter incluye:
1.  **Vista (UI):** `lib/src/modules/<nombre_del_modulo>/<nombre_del_modulo>_screen.dart`.
2.  **Cubit (Lógica y Estado):** `lib/src/cubits/<nombre_del_modulo>/` con `_cubit.dart` y `_state.dart`.
3.  **Fuente de Datos (Data Source):** `lib/src/data/<nombre_del_modulo>_data_source.dart`.
4.  **Modelos:** `lib/src/domain/models/`.
5.  **Navegación:** Registro en `lib/config/app_router.dart`.
Esta estructura se ha seguido para módulos como 'Historial de Facturas', 'Historial de Recibos' y 'Historial de Devoluciones'.

- He revisado y aprendido de `lib/widgets/tables/inventory_movement_product_table.dart`. Es una tabla interactiva para movimientos de inventario que usa `ProductTableController` (ChangeNotifier) y `InheritedNotifier` para el estado. Soporta agregar, editar (cantidad/costo) y eliminar filas (`ProductRow`). Usa `NotificationListener` para eventos personalizados.

## Módulo de Unidades
- **Data & Repository**: Sigue la arquitectura estándar. `UnitsDataSource` maneja el CRUD y `UnitsRepository` gestiona el estado local y el mapeo a modelos.
- **Modelos**: `CreateUnit`, `UpdateUnit` y `UnitInDb`. Existe paridad total con el backend FastAPI.
- **Sincronización Backend**: Los endpoints de FastAPI (`POST`, `GET`, `PATCH`, `DELETE` en `/units`) están correctamente mapeados en el frontend.
- **UI & Lógica**: El módulo se encuentra en `lib/src/modules/product_catalog/units/` con sus respectivos Cubits para lectura (`ReadUnitCubit`) y escritura (`WriteUnitCubit`).

## Learnings from Adjust Entries (Dec 2025)
- **Product Search**: Use `showSearchProductInBranchDialog` (renamed from Commercial) for searching products within a branch context.
- **Adjust Entries Cost**: For inventory adjustments (`AdjustEntry`), the cost is **not editable** (`editableCost: false`) and defaults to `product.account.averageCost`.
- **Cost Display**: Non-editable costs in tables/lists should be formatted as `(value / 100).toStringAsFixed(2)` instead of showing "--".
- **UserInfo**: When creating entries, prefer explicit construction of `UserInfo(id: user.id, name: user.name)` over passing the Auth User object directly.
- **Confirmation**: Use `DialogManager.slideToConfirmActionDialog` for critical save actions.

## Widgets Genéricos
- Se han creado widgets atómicos en `lib/widgets/elements/` para ser reutilizados en componentes más grandes.
- `ClientShortInfo`: Muestra ID, Nombre, Cédula, Ubicación y Dirección de un cliente con iconos y estilos estandarizados.
- Se ha refactorizado `ClientListTile` y `ClientsTable` para utilizar `ClientShortInfo`, asegurando consistencia visual y eliminando código duplicado.
- `ClientListTile` en `lib/widgets/client_list_tile.dart` usa una estructura basada en `Row` e `InkWell` para mayor flexibilidad. Soporta un `backgroundColor` personalizado.
## Catálogo de Clientes
- **Límite de Crédito**: Se ha habilitado la visualización y edición del campo `creditLimit`.
  - En `client_full_details_dialog.dart`, se muestra el límite formateado como moneda (`C\$`).
  - En `create_client_dialog.dart`, se ha añadido un campo de entrada numérica que se activa solo si "Crédito Activo" está habilitado.
  - El valor se almacena como `int` (multiplicado por 100) para manejar decimales de forma consistente con otros campos financieros del proyecto.

## Historial de Facturas por Producto (Mayo 2026)
- **Endpoint**: Se añadió soporte en el frontend para el endpoint del servidor `/invoices/byProduct/{product_id}` con query parameters `InvoiceQueryParams`.
- **Capa de Datos**: Modificado `InvoicesDataSource` agregando `getInvoicesByProduct`.
- **Capa de Dominio**: Modificado `InvoicesRepository` agregando `getInvoicesByProduct` retornando `ListResponse<InvoiceInDb>`.
- **Capa de Lógica**: Creado el cubit `ReadInvoiceByProductCubit` (`read_invoice_by_product_cubit.dart` y `read_invoice_by_product_state.dart`) para cargar paginadamente las facturas asociadas a un producto.
- **Módulo UI**: Creado el módulo `Buscar facturas por producto` en `lib/src/modules/commercial/invoice_by_product/` compuesto por `invoice_by_product_screen.dart`, `invoice_by_product_web_screen.dart` y sus subsecciones (`header_section.dart` y `content_section.dart`).
- **Navegación y Menú**: Registrada la ruta `invoices-by-product` en `app_router.dart` y agregada la opción en el menú principal de comercio en `commercial_menu_screen.dart`.

## Onion CLI Helper
- La herramienta `onion` CLI ya está correctamente instalada y disponible en el `PATH` global del sistema.
- Se puede ejecutar directamente en cualquier terminal escribiendo:
  `onion --help`
- Si en algún momento deja de funcionar de forma global, se puede recurrir a su ruta absoluta del entorno virtual:
  `C:\Users\sytru\Developer\Python\onion-cli\.venv\Scripts\onion.exe`

### Convenciones de Nombres
- Pasar siempre la entidad en **singular** (ej. `product`). La CLI genera las variaciones de PascalCase y snake_case para singular y plural de forma automática.

### Comandos Clave (Flutter / Dart)
- `onion dart <entidad>`: Genera modelo, datasource y repositorio en una sola ejecución.
- `onion flutter-module <entidad>`: Crea la carpeta del módulo Flutter con cubits, vista base, dialogs y widgets stubs.
- `onion dart-cubit <entidad>`: Genera los cubits de lectura/escritura y sus estados.
- `onion dart-model <entidad>`: Genera solo los archivos de modelo en Dart.
- `onion dart-view <entidad>`: Genera solo el StatelessWidget básico de vista.

### Comandos Clave (FastAPI / Python)
- `onion crud <entidad> --version <n>`: Genera router, controller, repos, datasource, model (stubs).
- `onion crud-mongo <entidad> --version <n>`: Genera CRUD completo integrado con persistencia MongoDB.

## Migración a Inyección de Dependencias con GetIt (Mayo 2026)
- Se realizó un refactor masivo (más de 200 archivos modificados) para integrar la inyección de dependencias utilizando `GetIt` (`get_it: ^9.2.1`).
- Se eliminaron las clases utilitarias legacy `BranchesTool` y `SessionTool`. Su funcionalidad de lectura de estado y sucursal actual se delegó directamente a las propiedades reactivas expuestas por `AuthCubit` (`currentBranchId`, `currentBranch`, etc.).
- Se reemplazaron todas las referencias contextuales de `context.read<AuthCubit>()` y `context.watch<AuthCubit>()` por el acceso global `getIt<AuthCubit>()`.
- Se adaptaron las llamadas visuales como `BlocBuilder<AuthCubit, AuthState>` para pasar el parámetro explícito `bloc: getIt<AuthCubit>()`, evitando la necesidad de un `BlocProvider<AuthCubit>` en el árbol de widgets.
- Se corrigió un posible bug en `GlobalCubitProvider` ([provider_container.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/provider_container.dart)): originalmente era un `StatelessWidget` que creaba y registraba `AuthCubit` en `getIt` en cada ejecución de `build`. Se convirtió en un `StatefulWidget` para instanciar, registrar y limpiar (`dispose/close`) el cubit de manera única y segura durante el ciclo de vida de la aplicación, previniendo crashes por registros duplicados y pérdida del estado de sesión en reconstrucciones del árbol.
- Se refactorizó [auth_cubit.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/cubits/auth/auth_cubit.dart) para eliminar duplicación de código en la inicialización de la sesión autenticada (`_initializeSession`), centralizar la actualización de la configuración de red estática (`_updateNetworkConfig`), arreglar un bug en la captura de excepciones donde `UnauthorizedException` emitía `Unauthenticated` pero no interrumpía la ejecución del método (lo que provocaba la emisión errónea de un posterior `AuthError` sobreescribiendo el estado), y aprovechar la sintaxis de desestructuración de listas de Dart 3 en llamadas concurrentes `Future.wait`.

## Submódulo de Categorías de Gastos (Mayo 2026)
- **Generación y Estructura**: Se utilizó `onion flutter-module expense_category --output-dir lib/src/modules/expenses` para generar la base estructurada en `lib/src/modules/expenses/expense_categories/`.
- **Capa de Lógica (Cubit)**: Se eliminó la carpeta local `cubit/` autogenerada dentro del submódulo, reutilizando los cubits globales existentes en `lib/src/cubits/expense_category_cubit` (`ReadExpenseCategoryCubit` y `WriteExpenseCategoryCubit`).
- **Inyección de Dependencias**: Se inyectó `ExpenseCategoriesRepository` y su DataSource en el `provider_container.dart` principal.
- **Vistas**: Se crearon las vistas `ExpenseCategoriesScreen`, `ExpenseCategoryWeb` y `ExpenseCategoryTable` en español. No se incluyó versión móvil ya que la vista sencilla no la requiere (sigue el mismo patrón que el catálogo de categorías de productos).
- **Diálogos**: Se implementó `CreateExpenseCategoryDialog` para gestionar la creación y edición de categorías de gastos con validaciones y confirmaciones.









## Arquitectura de Módulos
La arquitectura de un módulo en este proyecto Flutter incluye:
1.  **Vista (UI):** `lib/src/modules/<nombre_del_modulo>/<nombre_del_modulo>_screen.dart`.
2.  **Cubit (Lógica y Estado):** `lib/src/cubits/<nombre_del_modulo>/` con `_cubit.dart` y `_state.dart`.
3.  **Fuente de Datos (Data Source):** `lib/src/data/<nombre_del_modulo>_data_source.dart`.
4.  **Modelos:** `lib/src/domain/models/`.
5.  **Navegación:** Registro en `lib/config/app_router.dart`.
Esta estructura se ha seguido para módulos como 'Historial de Facturas', 'Historial de Recibos' y 'Historial de Devoluciones'.

- He revisado y aprendido de `lib/widgets/tables/inventory_movement_product_table.dart`. Es una tabla interactiva para movimientos de inventario que usa `ProductTableController` (ChangeNotifier) y `InheritedNotifier` para el estado. Soporta agregar, editar (cantidad/costo) y eliminar filas (`ProductRow`). Usa `NotificationListener` para eventos personalizados.

## Módulo de Unidades
- **Data & Repository**: Sigue la arquitectura estándar. `UnitsDataSource` maneja el CRUD y `UnitsRepository` gestiona el estado local y el mapeo a modelos.
- **Modelos**: `CreateUnit`, `UpdateUnit` y `UnitInDb`. Existe paridad total con el backend FastAPI.
- **Sincronización Backend**: Los endpoints de FastAPI (`POST`, `GET`, `PATCH`, `DELETE` en `/units`) están correctamente mapeados en el frontend.
- **UI & Lógica**: El módulo se encuentra en `lib/src/modules/product_catalog/units/` con sus respectivos Cubits para lectura (`ReadUnitCubit`) y escritura (`WriteUnitCubit`).

## Learnings from Adjust Entries (Dec 2025)
- **Product Search**: Use `showSearchProductInBranchDialog` (renamed from Commercial) for searching products within a branch context.
- **Adjust Entries Cost**: For inventory adjustments (`AdjustEntry`), the cost is **not editable** (`editableCost: false`) and defaults to `product.account.averageCost`.
- **Cost Display**: Non-editable costs in tables/lists should be formatted as `(value / 100).toStringAsFixed(2)` instead of showing "--".
- **UserInfo**: When creating entries, prefer explicit construction of `UserInfo(id: user.id, name: user.name)` over passing the Auth User object directly.
- **Confirmation**: Use `DialogManager.slideToConfirmActionDialog` for critical save actions.

## Widgets Genéricos
- Se han creado widgets atómicos en `lib/widgets/elements/` para ser reutilizados en componentes más grandes.
- `ClientShortInfo`: Muestra ID, Nombre, Cédula, Ubicación y Dirección de un cliente con iconos y estilos estandarizados.
- Se ha refactorizado `ClientListTile` y `ClientsTable` para utilizar `ClientShortInfo`, asegurando consistencia visual y eliminando código duplicado.
- `ClientListTile` en `lib/widgets/client_list_tile.dart` usa una estructura basada en `Row` e `InkWell` para mayor flexibilidad. Soporta un `backgroundColor` personalizado.
## Catálogo de Clientes
- **Límite de Crédito**: Se ha habilitado la visualización y edición del campo `creditLimit`.
  - En `client_full_details_dialog.dart`, se muestra el límite formateado como moneda (`C\$`).
  - En `create_client_dialog.dart`, se ha añadido un campo de entrada numérica que se activa solo si "Crédito Activo" está habilitado.
  - El valor se almacena como `int` (multiplicado por 100) para manejar decimales de forma consistente con otros campos financieros del proyecto.

## Historial de Facturas por Producto (Mayo 2026)
- **Endpoint**: Se añadió soporte en el frontend para el endpoint del servidor `/invoices/byProduct/{product_id}` con query parameters `InvoiceQueryParams`.
- **Capa de Datos**: Modificado `InvoicesDataSource` agregando `getInvoicesByProduct`.
- **Capa de Dominio**: Modificado `InvoicesRepository` agregando `getInvoicesByProduct` retornando `ListResponse<InvoiceInDb>`.
- **Capa de Lógica**: Creado el cubit `ReadInvoiceByProductCubit` (`read_invoice_by_product_cubit.dart` y `read_invoice_by_product_state.dart`) para cargar paginadamente las facturas asociadas a un producto.
- **Módulo UI**: Creado el módulo `Buscar facturas por producto` en `lib/src/modules/commercial/invoice_by_product/` compuesto por `invoice_by_product_screen.dart`, `invoice_by_product_web_screen.dart` y sus subsecciones (`header_section.dart` y `content_section.dart`).
- **Navegación y Menú**: Registrada la ruta `invoices-by-product` en `app_router.dart` y agregada la opción en el menú principal de comercio en `commercial_menu_screen.dart`.

## Onion CLI Helper
- La herramienta `onion` CLI ya está correctamente instalada y disponible en el `PATH` global del sistema.
- Se puede ejecutar directamente en cualquier terminal escribiendo:
  `onion --help`
- Si en algún momento deja de funcionar de forma global, se puede recurrir a su ruta absoluta del entorno virtual:
  `C:\Users\sytru\Developer\Python\onion-cli\.venv\Scripts\onion.exe`

### Convenciones de Nombres
- Pasar siempre la entidad en **singular** (ej. `product`). La CLI genera las variaciones de PascalCase y snake_case para singular y plural de forma automática.

### Comandos Clave (Flutter / Dart)
- `onion dart <entidad>`: Genera modelo, datasource y repositorio en una sola ejecución.
- `onion flutter-module <entidad>`: Crea la carpeta del módulo Flutter con cubits, vista base, dialogs y widgets stubs.
- `onion dart-cubit <entidad>`: Genera los cubits de lectura/escritura y sus estados.
- `onion dart-model <entidad>`: Genera solo los archivos de modelo en Dart.
- `onion dart-view <entidad>`: Genera solo el StatelessWidget básico de vista.

### Comandos Clave (FastAPI / Python)
- `onion crud <entidad> --version <n>`: Genera router, controller, repos, datasource, model (stubs).
- `onion crud-mongo <entidad> --version <n>`: Genera CRUD completo integrado con persistencia MongoDB.

## Migración a Inyección de Dependencias con GetIt (Mayo 2026)
- Se realizó un refactor masivo (más de 200 archivos modificados) para integrar la inyección de dependencias utilizando `GetIt` (`get_it: ^9.2.1`).
- Se eliminaron las clases utilitarias legacy `BranchesTool` y `SessionTool`. Su funcionalidad de lectura de estado y sucursal actual se delegó directamente a las propiedades reactivas expuestas por `AuthCubit` (`currentBranchId`, `currentBranch`, etc.).
- Se reemplazaron todas las referencias contextuales de `context.read<AuthCubit>()` y `context.watch<AuthCubit>()` por el acceso global `getIt<AuthCubit>()`.
- Se adaptaron las llamadas visuales como `BlocBuilder<AuthCubit, AuthState>` para pasar el parámetro explícito `bloc: getIt<AuthCubit>()`, evitando la necesidad de un `BlocProvider<AuthCubit>` en el árbol de widgets.
- Se corrigió un posible bug en `GlobalCubitProvider` ([provider_container.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/provider_container.dart)): originalmente era un `StatelessWidget` que creaba y registraba `AuthCubit` en `getIt` en cada ejecución de `build`. Se convirtió en un `StatefulWidget` para instanciar, registrar y limpiar (`dispose/close`) el cubit de manera única y segura durante el ciclo de vida de la aplicación, previniendo crashes por registros duplicados y pérdida del estado de sesión en reconstrucciones del árbol.
- Se refactorizó [auth_cubit.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/cubits/auth/auth_cubit.dart) para eliminar duplicación de código en la inicialización de la sesión autenticada (`_initializeSession`), centralizar la actualización de la configuración de red estática (`_updateNetworkConfig`), arreglar un bug en la captura de excepciones donde `UnauthorizedException` emitía `Unauthenticated` pero no interrumpía la ejecución del método (lo que provocaba la emisión errónea de un posterior `AuthError` sobreescribiendo el estado), y aprovechar la sintaxis de desestructuración de listas de Dart 3 en llamadas concurrentes `Future.wait`.

## Submódulo de Categorías de Gastos (Mayo 2026)
- **Generación y Estructura**: Se utilizó `onion flutter-module expense_category --output-dir lib/src/modules/expenses` para generar la base estructurada en `lib/src/modules/expenses/expense_categories/`.
- **Capa de Lógica (Cubit)**: Se eliminó la carpeta local `cubit/` autogenerada dentro del submódulo, reutilizando los cubits globales existentes en `lib/src/cubits/expense_category_cubit` (`ReadExpenseCategoryCubit` y `WriteExpenseCategoryCubit`).
- **Inyección de Dependencias**: Se inyectó `ExpenseCategoriesRepository` y su DataSource en el `provider_container.dart` principal.
- **Vistas**: Se crearon las vistas `ExpenseCategoriesScreen`, `ExpenseCategoryWeb` y `ExpenseCategoryTable` en español. No se incluyó versión móvil ya que la vista sencilla no la requiere (sigue el mismo patrón que el catálogo de categorías de productos).
- **Diálogos**: Se implementó `CreateExpenseCategoryDialog` para gestionar la creación y edición de categorías de gastos con validaciones y confirmaciones.
- **Rutas y Menú**: Se registró la ruta `expense-categories` en `app_router.dart` y se añadió un botón de acceso directo en `expenses_menu_screen.dart`.
- **Autocompletado de Categorías en Gastos Operativos**: Se modificó `CreateExpenseDialog` de gastos operativos para utilizar `CustomAutocompleteTextfield<ExpenseCategoryInDb>` en el campo de categorías, permitiendo a los usuarios buscar y seleccionar categorías mediante autocompletado interactivo.
- **Carga Concurrente de Datos**: Se modificó `ReadExpenseCubit` (`getAll`) para cargar concurrentemente tanto los gastos como las categorías mediante `Future.wait`, asegurando que la lista de categorías esté lista al instante para el autocompletado.
- **Reestructuración y Diseño Adaptativo (Web vs. Móvil)**: Se dividió el archivo del diálogo de gastos operativos en `create_expense_dialog.dart` (controlador principal) y `form_section.dart` (parte conteniendo `_FormContent`), emulando la estructura de `product_list/dialogs`. El diálogo ahora es adaptativo utilizando `context.isMobile()`: muestra un `AlertDialog` emergente en Web/Escritorio y conserva la pantalla completa con Scaffold en dispositivos móviles.
- **Estado de Pago y Fecha de Vencimiento en Gastos**: Se agregaron los campos `status` y `expirationDate` al DTO `UpdateExpense`. En el formulario del diálogo de gastos operativos, se añadió un selector Switch "¿Pagado?" que al desactivarse (estado `open`) despliega un `DatePickerButton` adicional para seleccionar la fecha de vencimiento (`expirationDate`).
- **Resaltado de Filas en Lista Web de Gastos**: Se adaptó el listado web de gastos operativos en `_ExpensesRows` (`operative_expenses_screen.dart`) para evaluar `state.newItems` y `state.updatedItems`, resaltando visualmente los gastos agregados (en amarillo) o modificados (en azul) al igual que en la vista móvil y la lista de clientes.
- **Filtro por Estado en Gastos Operativos**: Se integró un selector dropdown (`DropdownButtonFormField`) en la vista Web (al lado del buscador) y en la vista Móvil (debajo del buscador) para filtrar los gastos operativos por su estado: **Todos**, **Pendiente** (`open`) y **Pagado** (`paid`). Este dropdown actualiza el objeto `queryParams` del cubit y refresca los resultados desde el backend.
- **Búsqueda por Palabra Clave en Repositorio de Gastos**: Se corrigió un bug en `ExpensesRepository.getAllExpenses` que no almacenaba el listado en la variable local `_expenses`. Ahora la búsqueda local por palabras clave (`searchByKeyword`) funciona correctamente en tiempo real sin arrojar listas vacías.
- **Flujo de Crédito en Gastos Operativos**: Se reemplazó el Switch "¿Pagado?" en el formulario de creación/edición de gastos por el Switch "¿Crédito?". Si es de crédito (`isCredit = true`), se despliega la opción de fecha de vencimiento (`expirationDate`) y el gasto se guarda con estado `open` (pendiente). Si no es crédito, se registra como de contado (`status = paid`) y sin vencimiento.
- **Acciones Rápidas y Pago Directo**: Se reemplazó el icono del lápiz de edición en el listado de gastos (tanto en Web como en Móvil) por un menú de 3 puntos (`PopupMenuButton`). Este menú permite:
  - **Editar**: Abre el formulario correspondiente.
  - **Marcar como Pagado** (solo disponible si el gasto tiene estado `open`): Pide confirmación al usuario y actualiza directamente el estado en el backend a `paid` (estableciendo la fecha de vencimiento en `null`), refrescando la interfaz local al instante.
- **Eliminación y Marcado Visual en Rojo Suave**: Se añadió la opción **Eliminar** en el menú de 3 puntos (`PopupMenuButton`) de la lista de gastos operativos. Al eliminar un gasto, se solicita confirmación deslizante (`slideToConfirmActionDialog`), se realiza el borrado en el backend y visualmente la fila del gasto no se elimina de la pantalla, sino que se resalta con un fondo rojo suave (`Colors.red.shade200`) y se oculta su menú de acciones rápidas para evitar interacciones adicionales.
- **Sincronización Reactiva de Cubits vía UI (Estándar)**: Se documentó formalmente en `agents.md` la recomendación de envolver los listados en un `BlocListener<WriteCubit, WriteState>` para capturar la creación, edición o eliminación de entidades y actualizar reactivamente el `ReadCubit`. Se refinó este patrón en la pantalla de gastos operativos moviendo el `BlocListener` "hasta arriba" en `_BaseScaffold` (`operative_expenses_screen.dart`), cubriendo de forma limpia y centralizada tanto la vista Web como la Móvil, y eliminándolo de las tablas y listas individuales.
- **Modularización de Widgets en Gastos Operativos**: Se crearon los widgets públicos `ExpensesTable`, `ExpensesRows` y `StatusBadge` en `lib/src/modules/expenses/operative_expenses/widgets/operative_expenses_widgets.dart` y se eliminaron las implementaciones privadas redundantes dentro de `operative_expenses_screen.dart`, actualizando sus llamadas y mejorando la legibilidad.
- **Rutas y Menú**: Se registró la ruta `expense-categories` en `app_router.dart` y se añadió un botón de acceso directo en `expenses_menu_screen.dart`.
- **Autocompletado de Categorías en Gastos Operativos**: Se modificó `CreateExpenseDialog` de gastos operativos para utilizar `CustomAutocompleteTextfield<ExpenseCategoryInDb>` en el campo de categorías, permitiendo a los usuarios buscar y seleccionar categorías mediante autocompletado interactivo.
- **Carga Concurrente de Datos**: Se modificó `ReadExpenseCubit` (`getAll`) para cargar concurrentemente tanto los gastos como las categorías mediante `Future.wait`, asegurando que la lista de categorías esté lista al instante para el autocompletado.
- **Reestructuración y Diseño Adaptativo (Web vs. Móvil)**: Se dividió el archivo del diálogo de gastos operativos en `create_expense_dialog.dart` (controlador principal) y `form_section.dart` (parte conteniendo `_FormContent`), emulando la estructura de `product_list/dialogs`. El diálogo ahora es adaptativo utilizando `context.isMobile()`: muestra un `AlertDialog` emergente en Web/Escritorio y conserva la pantalla completa con Scaffold en dispositivos móviles.
- **Estado de Pago y Fecha de Vencimiento en Gastos**: Se agregaron los campos `status` y `expirationDate` al DTO `UpdateExpense`. En el formulario del diálogo de gastos operativos, se añadió un selector Switch "¿Pagado?" que al desactivarse (estado `open`) despliega un `DatePickerButton` adicional para seleccionar la fecha de vencimiento (`expirationDate`).
- **Resaltado de Filas en Lista Web de Gastos**: Se adaptó el listado web de gastos operativos en `_ExpensesRows` (`operative_expenses_screen.dart`) para evaluar `state.newItems` y `state.updatedItems`, resaltando visualmente los gastos agregados (en amarillo) o modificados (en azul) al igual que en la vista móvil y la lista de clientes.
- **Filtro por Estado en Gastos Operativos**: Se integró un selector dropdown (`DropdownButtonFormField`) en la vista Web (al lado del buscador) y en la vista Móvil (debajo del buscador) para filtrar los gastos operativos por su estado: **Todos**, **Pendiente** (`open`) y **Pagado** (`paid`). Este dropdown actualiza el objeto `queryParams` del cubit y refresca los resultados desde el backend.
- **Búsqueda por Palabra Clave en Repositorio de Gastos**: Se corrigió un bug en `ExpensesRepository.getAllExpenses` que no almacenaba el listado en la variable local `_expenses`. Ahora la búsqueda local por palabras clave (`searchByKeyword`) funciona correctamente en tiempo real sin arrojar listas vacías.
- **Flujo de Crédito en Gastos Operativos**: Se reemplazó el Switch "¿Pagado?" en el formulario de creación/edición de gastos por el Switch "¿Crédito?". Si es de crédito (`isCredit = true`), se despliega la opción de fecha de vencimiento (`expirationDate`) y el gasto se guarda con estado `open` (pendiente). Si no es crédito, se registra como de contado (`status = paid`) y sin vencimiento.
- **Acciones Rápidas y Pago Directo**: Se reemplazó el icono del lápiz de edición en el listado de gastos (tanto en Web como en Móvil) por un menú de 3 puntos (`PopupMenuButton`). Este menú permite:
  - **Editar**: Abre el formulario correspondiente.
  - **Marcar como Pagado** (solo disponible si el gasto tiene estado `open`): Pide confirmación al usuario y actualiza directamente el estado en el backend a `paid` (estableciendo la fecha de vencimiento en `null`), refrescando la interfaz local al instante.
- **Eliminación y Marcado Visual en Rojo Suave**: Se añadió la opción **Eliminar** en el menú de 3 puntos (`PopupMenuButton`) de la lista de gastos operativos. Al eliminar un gasto, se solicita confirmación deslizante (`slideToConfirmActionDialog`), se realiza el borrado en el backend y visualmente la fila del gasto no se elimina de la pantalla, sino que se resalta con un fondo rojo suave (`Colors.red.shade200`) y se oculta su menú de acciones rápidas para evitar interacciones adicionales.
- **Sincronización Reactiva de Cubits vía UI (Estándar)**: Se documentó formalmente en `agents.md` la recomendación de envolver los listados en un `BlocListener<WriteCubit, WriteState>` para capturar la creación, edición o eliminación de entidades y actualizar reactivamente el `ReadCubit`. Se refinó este patrón en la pantalla de gastos operativos moviendo el `BlocListener` "hasta arriba" en `_BaseScaffold` (`operative_expenses_screen.dart`), cubriendo de forma limpia y centralizada tanto la vista Web como la Móvil, y eliminándolo de las tablas y listas individuales.
- **Modularización de Widgets en Gastos Operativos**: Se crearon los widgets públicos `ExpensesTable`, `ExpensesRows` y `StatusBadge` en `lib/src/modules/expenses/operative_expenses/widgets/operative_expenses_widgets.dart` y se eliminaron las implementaciones privadas redundantes dentro de `operative_expenses_screen.dart`, actualizando sus llamadas y mejorando la legibilidad.
- **Patrón de Carga Condicional para Evitar Parpadeos en Read Cubits**: Se documentó formalmente en `agents.md` la práctica de evaluar si el estado actual es `ReadSuccess` antes de emitir un `ReadLoading()` en `getAll()`. Si ya hay datos exitosos, se emite un estado de transición como `ReadSearching` conservando las listas en memoria. Esto permite mostrar un indicador de carga superior sutil en la UI en lugar de borrar toda la pantalla y mostrar un spinner principal, mejorando radicalmente la experiencia de usuario.
- **Módulo de Gastos de Proveedores (Supplier Expenses)**: Se creó el módulo de gastos por proveedor en `lib/src/modules/expenses/supplier_expenses/` replicando la arquitectura modular de Gastos Operativos. Se adaptaron los componentes de listado Web y Móvil para mostrar `supplierName` en lugar de la categoría, y se integró el diálogo selector `showSupplierSelectionDialog` en el formulario para asociar los gastos al proveedor correspondiente. Se configuró para iniciar con crédito activo por defecto y calcular automáticamente la fecha de vencimiento sumando los días de crédito del proveedor (`supplier.creditDays`) a la fecha del documento, recalculando interactivamente en tiempo real si se cambia la fecha o el estado del crédito. Además, se integró el widget reutilizable `SupplierSelector` como filtro interactivo superior en Web y Móvil a través del query param `supplierId`, logrando simplificar los listados de vuelta a `StatelessWidget`. Se mantiene la misma lógica reactiva con `WriteExpenseCubit` y `ReadExpenseCubit`.
- **Selector de Proveedores (Junio 2026)**: Se implementó `supplier_selection_dialog.dart` en `lib/widgets/dialogs/selectors/`, diseñado para realizar búsquedas de proveedores usando la palabra clave de búsqueda de `SuppliersRepository` y ofreciendo una interfaz limpia y similar al diálogo de selección de clientes.
- **Módulo de Reporte de Gastos (Expenses Reports - Junio 2026)**: Se creó el módulo de reportes de gastos en `lib/src/modules/expenses/expenses_reports/` con un diseño adaptativo Web y Móvil. Integra un selector de fechas de inicio y fin (BOM UTF-8 para Excel), segmented button para alternar entre vista detallada (tabla con tipo de gasto, número, concepto, fecha y monto) y consolidada (gastos agrupados y sumados por categoría para operativos y por proveedor para proveedores, subtotalizados y con gran total general), y soporte para exportación en formato CSV y PDF (A4) compartiendo el `ReadExpenseCubit` global sin repeticiones de red innecesarias.
- **Límite de Tiempo para Eliminar Gastos (Junio 2026)**: Se implementó una validación en los listados de gastos operativos y de proveedores (tanto en Web como en Móvil) para ocultar la opción "Eliminar" del menú si el gasto tiene más de 12 horas de haber sido creado (`createdAt`), garantizando consistencia en las políticas de auditoría del sistema.
- **Rango de Fechas por Defecto en Reporte de Gastos (Junio 2026)**: Se configuró el reporte de gastos para que, de forma inicial y al limpiar filtros, use la fecha actual filtrando desde `startOfDay()` hasta `endOfDay()`, aprovechando las extensiones del objeto `DateTime`.
- Se implementó un widget dropdown reusable de categorías de gastos (`ExpenseCategoryDropdown`) en `lib/widgets/dropdown/expense_category_dropdown.dart` que filtra las categorías activas (`isActive && !isDeleted`) y ordenadas alfabéticamente.
- Se integró `ExpenseCategoryDropdown` en los listados Web (`operative_expenses_widgets.dart`) y Móvil (`operative_expenses_mobile.dart`) como filtro por categoría, y se reemplazó el autocomplete de categorías (`CustomAutocompleteTextfield`) en el formulario de creación/edición de gastos operativos (`form_section.dart`), simplificando la interfaz del usuario.


## Arquitectura de Módulos
La arquitectura de un módulo en este proyecto Flutter incluye:
1.  **Vista (UI):** `lib/src/modules/<nombre_del_modulo>/<nombre_del_modulo>_screen.dart`.
2.  **Cubit (Lógica y Estado):** `lib/src/cubits/<nombre_del_modulo>/` con `_cubit.dart` y `_state.dart`.
3.  **Fuente de Datos (Data Source):** `lib/src/data/<nombre_del_modulo>_data_source.dart`.
4.  **Modelos:** `lib/src/domain/models/`.
5.  **Navegación:** Registro en `lib/config/app_router.dart`.
Esta estructura se ha seguido para módulos como 'Historial de Facturas', 'Historial de Recibos' y 'Historial de Devoluciones'.

- He revisado y aprendido de `lib/widgets/tables/inventory_movement_product_table.dart`. Es una tabla interactiva para movimientos de inventario que usa `ProductTableController` (ChangeNotifier) y `InheritedNotifier` para el estado. Soporta agregar, editar (cantidad/costo) y eliminar filas (`ProductRow`). Usa `NotificationListener` para eventos personalizados.

## Módulo de Unidades
- **Data & Repository**: Sigue la arquitectura estándar. `UnitsDataSource` maneja el CRUD y `UnitsRepository` gestiona el estado local y el mapeo a modelos.
- **Modelos**: `CreateUnit`, `UpdateUnit` y `UnitInDb`. Existe paridad total con el backend FastAPI.
- **Sincronización Backend**: Los endpoints de FastAPI (`POST`, `GET`, `PATCH`, `DELETE` en `/units`) están correctamente mapeados en el frontend.
- **UI & Lógica**: El módulo se encuentra en `lib/src/modules/product_catalog/units/` con sus respectivos Cubits para lectura (`ReadUnitCubit`) y escritura (`WriteUnitCubit`).

## Learnings from Adjust Entries (Dec 2025)
- **Product Search**: Use `showSearchProductInBranchDialog` (renamed from Commercial) for searching products within a branch context.
- **Adjust Entries Cost**: For inventory adjustments (`AdjustEntry`), the cost is **not editable** (`editableCost: false`) and defaults to `product.account.averageCost`.
- **Cost Display**: Non-editable costs in tables/lists should be formatted as `(value / 100).toStringAsFixed(2)` instead of showing "--".
- **UserInfo**: When creating entries, prefer explicit construction of `UserInfo(id: user.id, name: user.name)` over passing the Auth User object directly.
- **Confirmation**: Use `DialogManager.slideToConfirmActionDialog` for critical save actions.

## Widgets Genéricos
- Se han creado widgets atómicos en `lib/widgets/elements/` para ser reutilizados en componentes más grandes.
- `ClientShortInfo`: Muestra ID, Nombre, Cédula, Ubicación y Dirección de un cliente con iconos y estilos estandarizados.
- Se ha refactorizado `ClientListTile` y `ClientsTable` para utilizar `ClientShortInfo`, asegurando consistencia visual y eliminando código duplicado.
- `ClientListTile` en `lib/widgets/client_list_tile.dart` usa una estructura basada en `Row` e `InkWell` para mayor flexibilidad. Soporta un `backgroundColor` personalizado.
## Catálogo de Clientes
- **Límite de Crédito**: Se ha habilitado la visualización y edición del campo `creditLimit`.
  - En `client_full_details_dialog.dart`, se muestra el límite formateado como moneda (`C\$`).
  - En `create_client_dialog.dart`, se ha añadido un campo de entrada numérica que se activa solo si "Crédito Activo" está habilitado.
  - El valor se almacena como `int` (multiplicado por 100) para manejar decimales de forma consistente con otros campos financieros del proyecto.

## Historial de Facturas por Producto (Mayo 2026)
- **Endpoint**: Se añadió soporte en el frontend para el endpoint del servidor `/invoices/byProduct/{product_id}` con query parameters `InvoiceQueryParams`.
- **Capa de Datos**: Modificado `InvoicesDataSource` agregando `getInvoicesByProduct`.
- **Capa de Dominio**: Modificado `InvoicesRepository` agregando `getInvoicesByProduct` retornando `ListResponse<InvoiceInDb>`.
- **Capa de Lógica**: Creado el cubit `ReadInvoiceByProductCubit` (`read_invoice_by_product_cubit.dart` y `read_invoice_by_product_state.dart`) para cargar paginadamente las facturas asociadas a un producto.
- **Módulo UI**: Creado el módulo `Buscar facturas por producto` en `lib/src/modules/commercial/invoice_by_product/` compuesto por `invoice_by_product_screen.dart`, `invoice_by_product_web_screen.dart` y sus subsecciones (`header_section.dart` y `content_section.dart`).
- **Navegación y Menú**: Registrada la ruta `invoices-by-product` en `app_router.dart` y agregada la opción en el menú principal de comercio en `commercial_menu_screen.dart`.

## Onion CLI Helper
- La herramienta `onion` CLI ya está correctamente instalada y disponible en el `PATH` global del sistema.
- Se puede ejecutar directamente en cualquier terminal escribiendo:
  `onion --help`
- Si en algún momento deja de funcionar de forma global, se puede recurrir a su ruta absoluta del entorno virtual:
  `C:\Users\sytru\Developer\Python\onion-cli\.venv\Scripts\onion.exe`

### Convenciones de Nombres
- Pasar siempre la entidad en **singular** (ej. `product`). La CLI genera las variaciones de PascalCase y snake_case para singular y plural de forma automática.

### Comandos Clave (Flutter / Dart)
- `onion dart <entidad>`: Genera modelo, datasource y repositorio en una sola ejecución.
- `onion flutter-module <entidad>`: Crea la carpeta del módulo Flutter con cubits, vista base, dialogs y widgets stubs.
- `onion dart-cubit <entidad>`: Genera los cubits de lectura/escritura y sus estados.
- `onion dart-model <entidad>`: Genera solo los archivos de modelo en Dart.
- `onion dart-view <entidad>`: Genera solo el StatelessWidget básico de vista.

### Comandos Clave (FastAPI / Python)
- `onion crud <entidad> --version <n>`: Genera router, controller, repos, datasource, model (stubs).
- `onion crud-mongo <entidad> --version <n>`: Genera CRUD completo integrado con persistencia MongoDB.

## Migración a Inyección de Dependencias con GetIt (Mayo 2026)
- Se realizó un refactor masivo (más de 200 archivos modificados) para integrar la inyección de dependencias utilizando `GetIt` (`get_it: ^9.2.1`).
- Se eliminaron las clases utilitarias legacy `BranchesTool` y `SessionTool`. Su funcionalidad de lectura de estado y sucursal actual se delegó directamente a las propiedades reactivas expuestas por `AuthCubit` (`currentBranchId`, `currentBranch`, etc.).
- Se reemplazaron todas las referencias contextuales de `context.read<AuthCubit>()` y `context.watch<AuthCubit>()` por el acceso global `getIt<AuthCubit>()`.
- Se adaptaron las llamadas visuales como `BlocBuilder<AuthCubit, AuthState>` para pasar el parámetro explícito `bloc: getIt<AuthCubit>()`, evitando la necesidad de un `BlocProvider<AuthCubit>` en el árbol de widgets.
- Se corrigió un posible bug en `GlobalCubitProvider` ([provider_container.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/provider_container.dart)): originalmente era un `StatelessWidget` que creaba y registraba `AuthCubit` en `getIt` en cada ejecución de `build`. Se convirtió en un `StatefulWidget` para instanciar, registrar y limpiar (`dispose/close`) el cubit de manera única y segura durante el ciclo de vida de la aplicación, previniendo crashes por registros duplicados y pérdida del estado de sesión en reconstrucciones del árbol.
- Se refactorizó [auth_cubit.dart](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/cubits/auth/auth_cubit.dart) para eliminar duplicación de código en la inicialización de la sesión autenticada (`_initializeSession`), centralizar la actualización de la configuración de red estática (`_updateNetworkConfig`), arreglar un bug en la captura de excepciones donde `UnauthorizedException` emitía `Unauthenticated` pero no interrumpía la ejecución del método (lo que provocaba la emisión errónea de un posterior `AuthError` sobreescribiendo el estado), y aprovechar la sintaxis de desestructuración de listas de Dart 3 en llamadas concurrentes `Future.wait`.

## Submódulo de Categorías de Gastos (Mayo 2026)
- **Generación y Estructura**: Se utilizó `onion flutter-module expense_category --output-dir lib/src/modules/expenses` para generar la base estructurada en `lib/src/modules/expenses/expense_categories/`.
- **Capa de Lógica (Cubit)**: Se eliminó la carpeta local `cubit/` autogenerada dentro del submódulo, reutilizando los cubits globales existentes en `lib/src/cubits/expense_category_cubit` (`ReadExpenseCategoryCubit` y `WriteExpenseCategoryCubit`).
- **Inyección de Dependencias**: Se inyectó `ExpenseCategoriesRepository` y su DataSource en el `provider_container.dart` principal.
- **Vistas**: Se crearon las vistas `ExpenseCategoriesScreen`, `ExpenseCategoryWeb` y `ExpenseCategoryTable` en español. No se incluyó versión móvil ya que la vista sencilla no la requiere (sigue el mismo patrón que el catálogo de categorías de productos).
- **Diálogos**: Se implementó `CreateExpenseCategoryDialog` para gestionar la creación y edición de categorías de gastos con validaciones y confirmaciones.
- **Rutas y Menú**: Se registró la ruta `expense-categories` en `app_router.dart` y se añadió un botón de acceso directo en `expenses_menu_screen.dart`.
- **Autocompletado de Categorías en Gastos Operativos**: Se modificó `CreateExpenseDialog` de gastos operativos para utilizar `CustomAutocompleteTextfield<ExpenseCategoryInDb>` en el campo de categorías, permitiendo a los usuarios buscar y seleccionar categorías mediante autocompletado interactivo.
- **Carga Concurrente de Datos**: Se modificó `ReadExpenseCubit` (`getAll`) para cargar concurrentemente tanto los gastos como las categorías mediante `Future.wait`, asegurando que la lista de categorías esté lista al instante para el autocompletado.
- **Reestructuración y Diseño Adaptativo (Web vs. Móvil)**: Se dividió el archivo del diálogo de gastos operativos en `create_expense_dialog.dart` (controlador principal) y `form_section.dart` (parte conteniendo `_FormContent`), emulando la estructura de `product_list/dialogs`. El diálogo ahora es adaptativo utilizando `context.isMobile()`: muestra un `AlertDialog` emergente en Web/Escritorio y conserva la pantalla completa con Scaffold en dispositivos móviles.
- **Estado de Pago y Fecha de Vencimiento en Gastos**: Se agregaron los campos `status` y `expirationDate` al DTO `UpdateExpense`. En el formulario del diálogo de gastos operativos, se añadió un selector Switch "¿Pagado?" que al desactivarse (estado `open`) despliega un `DatePickerButton` adicional para seleccionar la fecha de vencimiento (`expirationDate`).
- **Resaltado de Filas en Lista Web de Gastos**: Se adaptó el listado web de gastos operativos en `_ExpensesRows` (`operative_expenses_screen.dart`) para evaluar `state.newItems` y `state.updatedItems`, resaltando visualmente los gastos agregados (en amarillo) o modificados (en azul) al igual que en la vista móvil y la lista de clientes.
- **Filtro por Estado en Gastos Operativos**: Se integró un selector dropdown (`DropdownButtonFormField`) en la vista Web (al lado del buscador) y en la vista Móvil (debajo del buscador) para filtrar los gastos operativos por su estado: **Todos**, **Pendiente** (`open`) y **Pagado** (`paid`). Este dropdown actualiza el objeto `queryParams` del cubit y refresca los resultados desde el backend.
- **Búsqueda por Palabra Clave en Repositorio de Gastos**: Se corrigió un bug en `ExpensesRepository.getAllExpenses` que no almacenaba el listado en la variable local `_expenses`. Ahora la búsqueda local por palabras clave (`searchByKeyword`) funciona correctamente en tiempo real sin arrojar listas vacías.
- **Flujo de Crédito en Gastos Operativos**: Se reemplazó el Switch "¿Pagado?" en el formulario de creación/edición de gastos por el Switch "¿Crédito?". Si es de crédito (`isCredit = true`), se despliega la opción de fecha de vencimiento (`expirationDate`) y el gasto se guarda con estado `open` (pendiente). Si no es crédito, se registra como de contado (`status = paid`) y sin vencimiento.
- **Acciones Rápidas y Pago Directo**: Se reemplazó el icono del lápiz de edición en el listado de gastos (tanto en Web como en Móvil) por un menú de 3 puntos (`PopupMenuButton`). Este menú permite:
  - **Editar**: Abre el formulario correspondiente.
  - **Marcar como Pagado** (solo disponible si el gasto tiene estado `open`): Pide confirmación al usuario y actualiza directamente el estado en el backend a `paid` (estableciendo la fecha de vencimiento en `null`), refrescando la interfaz local al instante.
- **Eliminación y Marcado Visual en Rojo Suave**: Se añadió la opción **Eliminar** en el menú de 3 puntos (`PopupMenuButton`) de la lista de gastos operativos. Al eliminar un gasto, se solicita confirmación deslizante (`slideToConfirmActionDialog`), se realiza el borrado en el backend y visualmente la fila del gasto no se elimina de la pantalla, sino que se resalta con un fondo rojo suave (`Colors.red.shade200`) y se oculta su menú de acciones rápidas para evitar interacciones adicionales.
- **Sincronización Reactiva de Cubits vía UI (Estándar)**: Se documentó formalmente en `agents.md` la recomendación de envolver los listados en un `BlocListener<WriteCubit, WriteState>` para capturar la creación, edición o eliminación de entidades y actualizar reactivamente el `ReadCubit`. Se refinó este patrón en la pantalla de gastos operativos moviendo el `BlocListener` "hasta arriba" en `_BaseScaffold` (`operative_expenses_screen.dart`), cubriendo de forma limpia y centralizada tanto la vista Web como la Móvil, y eliminándolo de las tablas y listas individuales.
- **Modularización de Widgets en Gastos Operativos**: Se crearon los widgets públicos `ExpensesTable`, `ExpensesRows` y `StatusBadge` en `lib/src/modules/expenses/operative_expenses/widgets/operative_expenses_widgets.dart` y se eliminaron las implementaciones privadas redundantes dentro de `operative_expenses_screen.dart`, actualizando sus llamadas y mejorando la legibilidad.
- **Patrón de Carga Condicional para Evitar Parpadeos en Read Cubits**: Se documentó formalmente en `agents.md` la práctica de evaluar si el estado actual es `ReadSuccess` antes de emitir un `ReadLoading()` en `getAll()`. Si ya hay datos exitosos, se emite un estado de transición como `ReadSearching` conservando las listas en memoria. Esto permite mostrar un indicador de carga superior sutil en la UI en lugar de borrar toda la pantalla y mostrar un spinner principal, mejorando radicalmente la experiencia de usuario.
- **Módulo de Gastos de Proveedores (Supplier Expenses)**: Se creó el módulo de gastos por proveedor en `lib/src/modules/expenses/supplier_expenses/` replicando la arquitectura modular de Gastos Operativos. Se adaptaron los componentes de listado Web y Móvil para mostrar `supplierName` en lugar de la categoría, y se integró el diálogo selector `showSupplierSelectionDialog` en el formulario para asociar los gastos al proveedor correspondiente. Se configuró para iniciar con crédito activo por defecto y calcular automáticamente la fecha de vencimiento sumando los días de crédito del proveedor (`supplier.creditDays`) a la fecha del documento, recalculando interactivamente en tiempo real si se cambia la fecha o el estado del crédito. Además, se integró el widget reutilizable `SupplierSelector` como filtro interactivo superior en Web y Móvil a través del query param `supplierId`, logrando simplificar los listados de vuelta a `StatelessWidget`. Se mantiene la misma lógica reactiva con `WriteExpenseCubit` y `ReadExpenseCubit`.
- **Selector de Proveedores (Junio 2026)**: Se implementó `supplier_selection_dialog.dart` en `lib/widgets/dialogs/selectors/`, diseñado para realizar búsquedas de proveedores usando la palabra clave de búsqueda de `SuppliersRepository` y ofreciendo una interfaz limpia y similar al diálogo de selección de clientes.
- **Módulo de Reporte de Gastos (Expenses Reports - Junio 2026)**: Se creó el módulo de reportes de gastos en `lib/src/modules/expenses/expenses_reports/` con un diseño adaptativo Web y Móvil. Integra un selector de fechas de inicio y fin (BOM UTF-8 para Excel), segmented button para alternar entre vista detallada (tabla con tipo de gasto, número, concepto, fecha y monto) y consolidada (gastos agrupados y sumados por categoría para operativos y por proveedor para proveedores, subtotalizados y con gran total general), y soporte para exportación en formato CSV y PDF (A4) compartiendo el `ReadExpenseCubit` global sin repeticiones de red innecesarias.
- **Límite de Tiempo para Editar y Eliminar Gastos (Junio 2026)**: Se implementó una validación en los listados de gastos operativos y de proveedores (tanto en Web como en Móvil) para ocultar las opciones "Editar" y "Eliminar" del menú si el gasto supera las 4 horas de haber sido creado (`createdAt`), garantizando consistencia en las políticas de auditoría del sistema.
- **Rango de Fechas por Defecto en Reporte de Gastos (Junio 2026)**: Se configuró el reporte de gastos para que, de forma inicial y al limpiar filtros, use la fecha actual filtrando desde `startOfDay()` hasta `endOfDay()`, aprovechando las extensiones del objeto `DateTime`.
- Se implementó un widget dropdown reusable de categorías de gastos (`ExpenseCategoryDropdown`) en `lib/widgets/dropdown/expense_category_dropdown.dart` que filtra las categorías activas (`isActive && !isDeleted`) y ordenadas alfabéticamente.
- Se integró `ExpenseCategoryDropdown` en los listados Web (`operative_expenses_widgets.dart`) y Móvil (`operative_expenses_mobile.dart`) como filtro por categoría, y se reemplazó el autocomplete de categorías (`CustomAutocompleteTextfield`) en el formulario de creación/edición de gastos operativos (`form_section.dart`), simplificando la interfaz del usuario.
- Se corrigió una excepción de claves duplicadas (`Duplicate keys found`) en los listados de filtros de gastos Web y Móvil (tanto operativos como de proveedores). La colisión ocurría cuando múltiples filtros evaluaban a `ValueKey(null)` al estar vacíos. Se solucionó asignando prefijos de string únicos a los `ValueKey` correspondientes (ej. `"status_..."`, `"category_..."`).
- Se actualizó la restricción temporal de auditoría en todos los listados de gastos (operativos y proveedores, Web y Móvil) para limitar tanto la edición como la eliminación únicamente a las primeras 4 horas tras la creación del documento. Además, se oculta el botón del menú contextual completo si no hay acciones válidas que realizar para mejorar la experiencia de usuario.

## Refactorización de HomeScreen para Responsive (Junio 2026)
- Se refactorizó la vista del Home en `lib/src/modules/home/view/home_screen.dart` utilizando el patrón de partes para separar la UI de Web y Mobile.
- Se implementó la vista Web en `lib/src/modules/home/view/web/home_web.dart` manteniendo el diseño original de `Wrap` alineado para pantallas de más de 600px.
- Se implementó la vista Móvil en `lib/src/modules/home/view/mobile/home_mobile.dart` empleando una estructura de `ListView` y un widget de tarjetas personalizado premium (`HomeMobileOptionCard`) con icono grande a la izquierda (contenedor de 64x64, tamaño de icono 36px, sin color explícito para heredar el color por defecto oscuro de la versión Web), título del módulo a la derecha e indicador de flecha en el extremo.
- Se centralizó el listado de opciones de menú mediante la clase `HomeOption` y el método `getHomeOptions(context)` en `home_screen.dart` para evitar la duplicación de rutas y lógica entre Web y Mobile.

## Guía de Estilo Onion Fullstack (Junio 2026)
- Se creó la guía de estilo unificada `ONION_FULLSTACK_STYLE_GUIDE.md` en la raíz del monorepo.
- Se consolidaron los flujos de capas, transaccionalidad atómica con sesiones de MongoDB y manejo de excepciones desacoplado para el Backend.
- Se especificaron los dos patrones de sincronización de datos de Flutter: el enfoque estándar coordinado por UI y el enfoque avanzado desacoplado con `ReactiveRepository`.
- Se documentó el uso de la herramienta `onion` CLI, detallando todos sus comandos de generación para FastAPI y Flutter y los pasos de ajuste manual post-generación.

## Corrección de Reordenamiento en Accesos Directos (Junio 2026)
- Se corrigió un parpadeo visual molesto al arrastrar y soltar elementos para reordenar la lista en la pantalla de Accesos Directos (`ShortcutsMenuScreen`).
- El problema inicial se debía a que `buildWhen` en el `BlocBuilder` de la lista de accesos directos comparaba los conjuntos desordenados de rutas (`prev.routes.toSet() != curr.routes.toSet()`), lo que provocaba que evaluara a `false` al reordenar los mismos elementos, bloqueando la reconstrucción del árbol de widgets. Se solucionó utilizando `listEquals` de `package:flutter/foundation.dart` en `buildWhen`.
- El parpadeo remanente ocurría por el comportamiento asíncrono de `ShortcutsCubit.updateOrder` (y métodos similares). Dado que se realizaba un `await` a la persistencia de Hive antes de emitir el estado (`emit`), había una desincronización temporal (de unos milisegundos) donde la UI se reconstruía con los datos viejos y luego saltaba a los nuevos. Se resolvió emitiendo el estado modificado inmediatamente de forma síncrona en el Cubit, delegando el guardado en Hive en segundo plano sin retrasar el flujo de la UI.

## Corrección de Advertencias de Importación tras Migración a Paquete (Junio 2026)
- Se desarrolló e implementó un script de automatización en Python (`fix_imports.py`) para refactorizar recursivamente todos los archivos `.dart` en la carpeta `lib/` de `kardex_app_front`.
- El script consolidó todas las importaciones privadas en una única importación pública autorizada: `package:kardex_business/kardex_business.dart`, afectando exitosamente a 387 archivos y eliminando las advertencias del linter en la aplicación principal sin romper la compilación.

## Refactorización de Eventos de Teclado en Buscador Comercial (Julio 2026)
- Se revisó y optimizó la gestión de eventos de teclado `Focus.onKeyEvent` en [SearchProductCommercialDialog](file:///c:/Users/sytru/Developer/Projects/kardex_app/kardex_app_front/lib/widgets/dialogs/search_products/commercial/search_product_commercial_dialog.dart). Se antepuso la validación `if (products.isEmpty) return KeyEventResult.ignored;` a la evaluación de las teclas de flecha arriba y abajo para prevenir excepciones de división por cero (`cursorPosition % products.length`), y se agregó el reinicio explícito `cursorPosition = 0` al ejecutar búsquedas en `SearchFieldDebounced` para evitar índices fuera de rango.

## Botón de Salida y Diálogo con Temporizador en Login (Julio 2026)
- Se hizo visible el botón de salida del negocio (icono de cerrar `Icons.close` en color `Colors.white70` en lugar de `Colors.transparent`) en el `AppBar` de `login_screen.dart`.
- Se eliminó el flujo anterior que requería pulsar 5 veces de forma invisible más una pulsación larga (`secretCounter`) para poder salir del negocio.
- Se implementó un diálogo modal privado `_ExitBusinessDialog` (`StatefulWidget`) que se abre al pulsar directamente el botón de salida.
- El diálogo inicia una cuenta regresiva interactiva de 5 segundos utilizando un `Timer.periodic`. Muestra un indicador circular de progreso rojo con el mensaje "Espera X segundos..." y mantiene deshabilitado el botón "Aceptar".
- Al llegar a 0 segundos, el diálogo cambia a un estado verde de confirmación ("Ya puedes confirmar la salida.") y habilita el botón "Aceptar" para ejecutar `authCubit.exitFromBusiness()` y redirigir a la pantalla de activación.

## Módulo Buscador de Cotizaciones/Órdenes (Agosto 2026)
- Se implementó el nuevo módulo **Buscador de Cotizaciones/Órdenes** en `lib/src/modules/commercial/quotation_order_search/`, replicando la estructura de `daily_client_invoices` y `devolutions` (screen raíz con `BlocProvider`, `cubit/` y `web/sections/`).
- El módulo lista y filtra documentos mediante `OrdersRepository.getPaginatedOrders` + `OrderQueryParams`. Usa un `SegmentedButton` para alternar entre **Cotizaciones** (`status: draft`) y **Órdenes** (`neStatus: draft`), con filtros de rango de fechas (`DatePickerListTile`), cliente (`showClientSelectionDialog`), usuario (`showActiveUserSelectionDialog`, solo si no es vendedor) y reseteo con "Limpiar Filtros".
- La tabla usa `BasicTableListView` con columnas Fecha/Hora, Documento+Cliente, Estado y Total, paginación infinita vía `NotificationListener<ScrollNotification>` (patrón `daily_client_invoices`) y un `_BottomAppBar` con el monto total formateado (`NumberFormatter.convertToMoneyLike`).
- Al tocar una fila se reutiliza el detalle existente: `showProformaInvoiceCreatorDialog` (cotizaciones) o `showOrderInvoiceCreatorDialog` (órdenes), recargando la lista al volver.
- Se creó el template PDF `orders_by_user_template.dart` (`lib/src/tools/exports/pdf/templates/`) implementando `PdfTemplate` con `BasicPdfTableListView`, y se integró un botón "Exportar" en el header que exporta con `PdfExportTool.export`.
- Registro completo: constante `quotationOrderSearch` en `route_names.dart`, `GoRoute` en `app_router.dart` bajo `/commercial`, entrada en `commercial_menu_screen.dart` con `RolePermissionGate([CommercialSubModules.orders])` y entrada en `shortcut_registry.dart`.
- Requiere el cambio de backend (mínimo) en `orders_collection.py::fetch_paginated_orders` para que aplique el filtro `startDate`/`endDate` sobre `createdAt`. Análisis estático (`flutter analyze`) sin errores.

## Cancelación de Cotizaciones como "cancelled" (Agosto 2026)
- Se cambió el flujo de cancelación de cotizaciones/proformas (draft) en `current_proforma/web/invoice_creator/invoice_creator_screen.dart`: el botón "Cancelar" ahora llama `writeCubit.updateOrder(order.id, UpdateOrder(status: OrderStatus.cancelled))` en vez de `writeCubit.deleteOrderDraft(order.id)`.
- El backend ya soportaba esto sin cambios: `PATCH /orders/{id}` (`update_order_draft_by_id`) acepta `status` y solo aplica a órdenes `draft`, dejando el registro con status `cancelled` en vez de borrarlo físicamente.
- Se ajustó el `BlocListener` de `_RootScaffold` para detectar `state.order.status == OrderStatus.cancelled` tras `WriteOrderSuccess`, mostrar "Cotización cancelada con éxito", remover el draft del caché de `ReadProformaCubit` y cerrar la pantalla.
- Beneficio: las cotizaciones canceladas permanecen en la base y ahora aparecen en el módulo "Buscador de Cotizaciones/Órdenes" (que ya trae todos los estados) con su chip rojo "Cancelado".
- Verificación: `flutter analyze` sin errores.

## Módulo de Importaciones CSV (Noviembre 2026)
- Se creó el módulo `lib/src/modules/imports/` con una pantalla de carga masiva accesible desde `Configuraciones → Importaciones CSV` (`/settings/imports`).
- Se agregó la capa de datos en `packages/kardex_business`: `ImportsDataSource`, `ImportsRepository`, `ImportResult` e `ImportType`, registrados en `provider_container.dart`.
- La pantalla incluye cuatro tarjetas (inventario inicial, inventario, clientes y proveedores), descarga de plantillas CSV con BOM UTF-8, selección de archivo con `file_picker`, confirmación, overlay de carga y diálogos de resultado/error.
- Se añadieron plantillas con encabezados alineados al parser del backend y se reutilizó `CsvExportTool` con el nuevo método `saveCsvContent`.
- Se integró la ruta en `app_router.dart`, `route_names.dart`, `shortcut_registry.dart`, `settings_screen.dart` y el submenú de Configuraciones en `home_modules_registry.dart`.
- Se documentó el módulo en `wiki/modules/imports.md` y se enlazó desde `modules_index.md` y `project_index.md`.
- Verificación: `flutter analyze` sin errores en la app y en `packages/kardex_business`.

## Moneda Global Configurable (Noviembre 2026)
- Se agregó el campo `currency` a `app_settings` en frontend y backend, con valores ISO `NIO`, `USD`, `HNL`, `GTQ`, `CRC`, `COP`, `MXN` y `EUR`, y `NIO` como valor por defecto retrocompatible.
- Se creó el enum `AppCurrency` en `packages/kardex_business`, con código ISO, nombre visible y símbolo (`C$`, `US$`, `L`, `Q`, `₡`, `COL$`, `MX$`, `€`).
- `AppSettingsCubit` expone `currency` y registra un resolver en `NumberFormatter` al construirse; así todas las pantallas, PDFs, CSV y tickets que usan `NumberFormatter` adoptan la moneda automáticamente.
- Se agregó la sección "Moneda del Sistema" en `AppSettingsScreen` con selector, vista previa y guardado mediante `UpdateAppSetting`.
- Se reemplazaron los símbolos `C$` quemados en formularios de producto/precio, pagos, clientes, gráficas del panel admin y las cuatro impresoras térmicas. El contador de efectivo conserva sus denominaciones físicas NIO/USD.
- Verificación: `flutter analyze` y `dart analyze` sin errores; el backend pasó `ruff check` y `ty check`.

## Moneda Secundaria Informativa (Noviembre 2026)
- Se agregaron `secondaryCurrency` (por defecto `USD`) y `exchangeRate` (por defecto `0.0`) a `app_settings` en frontend y backend. La tasa representa `1 moneda secundaria = X moneda principal` y es solo informativa.
- La tile "Moneda y tasa de cambio" quedó como primer elemento de `AppSettingsScreen`; muestra la moneda principal, la secundaria y la tasa actual.
- Al tocar la tile se abre `showCurrencySettingsDialog`, que permite elegir ambas monedas, validar que sean distintas, capturar una tasa positiva de hasta 4 decimales y previsualizar equivalencias.
- El diálogo guarda únicamente `currency`, `secondaryCurrency` y `exchangeRate` mediante PATCH parcial; el botón inferior conserva el resto de configuraciones.
- `AppSettingsCubit` expone `secondaryCurrency`, `exchangeRate` y `hasExchangeRate`. No se realizan conversiones de montos ni cambios en precios, tickets, reportes o contador de efectivo.

## Total de Facturas en Moneda Secundaria (Noviembre 2026)
- Se agregó `showInvoiceTotalInSecondaryCurrency` (`false` por defecto) a `app_settings` en frontend y backend.
- El switch "Mostrar total de facturas en moneda secundaria (USD)" quedó debajo de la tile de moneda y se guarda con el botón inferior.
- `NumberFormatter` ahora expone `SecondaryCurrencyConfig`, un resolver secundario y `convertInvoiceTotalToSecondaryMoney`, registrado/limpiado por `AppSettingsCubit`.
- El equivalente se muestra después del total final en `InvoiceViewerContent` (facturas normales, a crédito y devoluciones), en el ticket térmico de `invoice_printer.dart` y en el PDF A4 de `single_invoice_template.dart`.
- La línea usa el formato `Total(USD): US$27.31` y solo aparece si la moneda secundaria es distinta a la principal y la tasa es mayor que cero.
- No se modifica el total, pagos, cuentas por cobrar ni inventario. En facturas a crédito solo se muestra el total facturado, no el saldo restante.

## Historial de Abonos en Imagen (Noviembre 2026)
- Se agregó la exportación a PNG del historial de abonos desde el diálogo "Ver Recibos" de Facturas por Cobrar de Cliente.
- Se creó `showInvoiceReceiptsHistoryImageDialog` en `invoice_receipts_history_image_dialog.dart`, con captura mediante `RepaintBoundary` a 2.5x, previsualización con zoom y compartición con `SharePlus`.
- La imagen incluye membrete de la sucursal, datos del cliente y de la factura, resumen (total factura, total abonos y saldo restante) y tabla de recibos con fecha/hora, método y monto aplicado.
- `InvoiceReceiptsHistoryModal` ahora conserva los recibos cargados y muestra el botón "Compartir Imagen", deshabilitado mientras carga o cuando no hay recibos.
- Verificación: `flutter analyze` finalizó sin errores ni advertencias.

## Escalas de Unidades con Fracciones Comerciales (Noviembre 2026)
- Se documentó en `wiki/modules/unit_scales.md` el modelo de micro-escalas: la unidad base es la fracción comercial mínima, no la unidad física mínima.
- Se agregó `UnitScaleType` (`weight`, `volume`, `length`, `pack`, `fractionPack`, `custom`) a `BaseUnitScale`, `CreateUnitScale`, `UpdateUnitScale` y `UnitScaleInDb`.
- Las escalas por defecto viven en el backend (`create_default_unit_scales.py`); el frontend ya no mantiene presets estándar duplicados.
- `fractionPack`: si el empaque tiene N unidades y N%4==0 usa cuarto de empaque; si N%2==0 usa media parte; si es impar no aplica.
- `pack`: base `Unidad`, permite venta por unidad; sus precios de caja se redondean contra N.
- Se reactivó `SHOW_UNIT_SCALES=true` y se agregó el generador de empaques en el editor de escalas.
- Se corrigió C7: el preset del editor de unidades extra devuelve y actualiza la unidad base del producto.
- `QuantityField` ahora deriva el paso de los botones/teclas como `1 / conversionFactor` (una unidad base).
- Se creó el reporte de revisión independiente en `Hallazgos/reporte-cambios-unidades-facturacion-inventario.md`.
- Verificación: `flutter analyze` sin issues y 26 pruebas aprobadas.

## Decisiones P0 de Unidades, Notas de Crédito y Devoluciones (Noviembre 2026)
- Se cerró el alcance **P0 = C3 + C7**. Las **bonificaciones** quedan diferidas por decisión de negocio (la app aún no las muestra/explota visualmente) y las **devoluciones directas** quedan deprecadas, reemplazadas por notas de crédito.
- **C3:** solo notas de crédito; líneas identificadas por `invoiceItemIndex`; tope acumulado por línea/factura; devolución parcial permitida; rechazo de cantidades no múltiplas del `conversionFactor`; `floor` en cantidad y dinero; el backend recalcula `amount`; `idempotencyKey`; sin lock por factura (riesgo residual aceptado).
- **C7:** la unidad libre guarda el texto visible completo; `validator` desde el controlador; sincronización al guardar; el placeholder `Unidad Base` no se persiste; confirmación única.
- **P1** (`QuantityField`, display, búsqueda rápida y transferencias) quedó implementado en la fase posterior (ver entrada siguiente); la revalidación de stock al cobrar no se cambió. **P2** (semillas, PATCH null, precio 0, etiquetas, N=2/4, `showButtons`) queda pendiente.
- **Producción:** la maneja el usuario; no se agrega migración ni guard de producción.
- Sesión de solo documentación: no se modificó código ni tests.

## P1 de Unidades: QuantityField, Display, Búsqueda Rápida y Transferencias (Noviembre 2026)
- **P1-A1 `QuantityField`:** regla global de múltiplos derivada de `1/conversionFactor`, error inline, operación en base entera (factor 30: 30 clics llegan a `1`), `readOnly` ignora botones/teclas, precisión dinámica (`0.25`, `0.0025`) y captura por teclado en los flujos de producción.
- **P1-A2 Display:** `UnitDisplayFormatter` usa la unidad superior solo si la cantidad es entera; si no, muestra la unidad estándar (ej. `1.5 Quintal → 150 Libra`). Metadata `selectedUnitName`, `standardUnitName`, `standardUnitFactor` en `SaleItem`; `standardUnitName`/`standardUnitFactor` en `EntryItem`, `ExitItem` y `AdjustExitItem`. Aplicado a visores, impresoras, PDFs y stock.
- **P1-A3 Búsqueda rápida:** no inserta ítems con cantidad base `0`; stock `0` con `restrictStock` activo no inserta; sin `restrictStock` permite cantidad positiva y el backend decide.
- **P1-A4 Transferencias:** borradores `v3` con metadata; `v2` reconvierte cantidad con el factor guardado y costo `averageCost × factor`; `v1` o base cambiada infiere `defaultUnitIndex`, marca `needsUnitReview` y permite continuar con advertencia.
- **Stock:** la política no cambió; el frontend mantiene sus bloqueos y el backend decide con `LET_NEGATIVE`/LITE. Solo se corrigió la búsqueda rápida con base `0`.
- **Verificación:** `flutter analyze` limpio, `flutter test` **83/83**, `ruff`/`ty` OK, `pytest` **14/14** y `git diff --check` OK.
- **Limitaciones residuales:** las tablas/list views de inventario y transferencia guardan cantidad display `int` y no admiten fracciones en unidad estándar; con `defaultUnitIndex = 0` la regla considera “superiores” a todas las unidades extra; no se ejecutó hot reload ni prueba manual de UI.
- **Commit:** no se realizó.

## Ajustes de Unidades, Etiquetas y Costos (Noviembre 2026)
- **Nombres:** las fracciones base pasan de `Cuarto de ...`/`Media ...` a `1/4 ...`/`1/2 ...` en semillas y presets: `1/4 Libra`, `1/4 Litro`, `1/4 Metro`, `1/4 Caja xN`, `1/2 Caja xN`, `1/4 Docena`, `1/2 Docena`.
- **Etiquetas:** `UnitDisplayer`, filas de entradas/transferencias, selector de unidad, visores e historiales dejan de mostrar el factor crudo (`(400)`, `(x4)`); queda el nombre de la unidad y el resaltado azul.
- **Equivalencia:** `QuantityField` muestra equivalencia en la unidad estándar solo para unidades superiores (`1 Quintal → = 100 Libra`, `1 Arroba → = 25 Libra`); en la unidad estándar no muestra equivalencia.
- **Costos:** nuevo widget `UnitCostComparison` con la fila base primero (negrita/fondo suave) y la unidad seleccionada en azul. Aplicado en `product_price_editor_dialog.dart`, `inventory_unit_picker.dart`, `commercial_product_dialog.dart`, `commercial_product_modal.dart` y `product_in_branch_info_dialog.dart`. En las tablas compactas de entradas/transferencias el costo base se etiqueta `Base: ...` con mayor contraste.
- **Sin cambios de cálculo:** cantidades, costos y dinero siguen en `int`; solo cambia la presentación.
- **Mobile:** el selector “Calcular para la unidad” usa `isExpanded`/ellipsis y se apila verticalmente cuando el ancho es menor a `500`; `TitleTextField` usa `Wrap` para que los títulos largos (“Por 1/2 Caja x30 (15 u)…”) no desborden. `QuantityField` ya no repite la unidad en el título ni como sufijo; la unidad se muestra en el selector, fila o detalle.
- **Verificación:** `flutter analyze` limpio; `flutter test` **91/91**; hot reload en app Windows sin errores de runtime; sin commit.

## Logo Corporativo en App Settings (Noviembre 2026)
- **Objetivo:** agregar una imagen corporativa global (`companyLogoUrl`) en `app_settings`, editable desde Configuración del Sistema y usada solo como elemento estético en el home y el selector de sucursales.
- **Backend:** `BaseAppSetting` y `UpdateAppSetting` aceptan `companyLogoUrl: str | None`; no requiere migración y el PATCH parcial existente refresca `AppSettingsTool`.
- **Frontend:** `AppSettingModel`/`UpdateAppSetting` y `AppSettingsCubit` exponen el logo; `AppSettingsScreen` permite subir/cambiar/quitar JPG o PNG con `ImageUploader` y guarda la URL de inmediato. Nuevo widget `CompanyLogo` con caché persistente y fallback.
- **Home / Admin:** el AppBar del home muestra el logo (o el nombre de la empresa como fallback) y el del Panel Administrativo lo muestra junto al título.
- **Multibranch:** rediseño completo con hero corporativo, tarjetas de Panel Administrativo/Sucursales, listado de sucursales con imagen, badges Comercio/Almacén y acceso directo, chip de usuario y cierre de sesión.
- **Verificación:** `flutter analyze` limpio, `dart analyze` del paquete limpio, test de serialización aprobado; `ruff check` y `ty check` OK en el servidor.
- **Sin commit.**

## Rediseño del Panel Administrativo y Tile Reutilizable (Noviembre 2026)
- **Nuevo componente:** `AppActionTile` en `lib/widgets/design_system/app_action_tile.dart`, exportado desde `design_system.dart`. Fondo blanco, borde `borderLight`, icono tintado, subtítulo, hover sutil y chevron animado.
- **Panel:** fondo `surfaceLight`, hero de bienvenida con avatar y sucursal activa, tarjetas de “Ventas de ayer” y “Últimos 7 días”, y gráfica de tendencia suavizada con puntos y área teal.
- **Accesos:** los seis `ListTile` con `Divider` se reemplazaron por `AppActionTile` en una grilla de dos columnas en pantallas anchas y una columna en móvil.
- **Navegación:** “Ir a sucursal” conserva `BranchSelectionDialog` con la sucursal actual resaltada.
- **Verificación:** `flutter analyze` sin issues y `flutter test` 93/93.

## Gastos en Reporte Financiero por Rango (Noviembre 2026)
- **Backend:** `TotalsResult.expenses` opcional; agregado por `date`, `branchId`, `isDeleted=False`, `isActive=True` y opcional `createdBy.id`; `paid` por `status == "paid"` y `pending = total - paid`; incluye cancelados; índice `(branchId, date)`.
- **Frontend:** `ExpenseTotals`/`ExpenseTypeTotal` en `kardex_business`; `TotalsResult.expenses` nullable y tolerante a backend viejo, tipos desconocidos y `byType` ausente; tarjeta `BranchExpensesTotalsCard` en desktop/tablet/móvil, oculta si el backend no envía el campo.
- **Verificación:** `ruff`/`ty` OK; `flutter analyze` limpio; test `totals_result_expenses_test.dart` 4/4.
- **Sin commit.**

## Productos no inventariables y servicios: sucursal inmutable (Noviembre 2026)
- **Modelo:** `UpdateProduct` solo serializa `branchId` cuando la pantalla lo provee (conversion Articulo -> Servicio/No inventariable); el backend descarta cualquier cambio de sucursal en el resto de actualizaciones y el producto conserva la sucursal donde fue creado.
- **Formulario:** `form_section.dart` envia `branchId` al crear o al convertir un articulo; al editar un servicio/no inventariable no lo envia. Se actualizo la confirmacion Articulo -> Servicio (requiere existencias y comprometido en 0 en todas las sucursales) y se agrego la confirmacion Servicio/No inventariable -> Articulo (pasa al catalogo global y reinicia costos de referencia).
- **Tests:** `test/product_type_test.dart` valida que `UpdateProduct` solo serializa `branchId` cuando se provee y que `CreateProduct` lo conserva (6 pruebas).
- **Verificacion:** `flutter analyze` limpio; `flutter test` 260/260. Sin commit.

## Anulación de Facturas y Recibos Fuera de Turno (Noviembre 2026)
- **Objetivo:** nueva opción global en `AppSettings` para permitir solicitar y aprobar la anulación de facturas y recibos pertenecientes a turnos ya cerrados.
- **Dominio:** `allowCancellationsOutsideShift` (`false` por defecto) en `AppSettingModel`/`UpdateAppSetting`; getter homónimo en `AppSettingsCubit`.
- **UI:** switch "Permitir Anular Facturas y Recibos Fuera de Turno" en `app_settings_screen.dart`, después de las opciones de solicitudes de anulación; se incluye en el guardado y en la detección de cambios pendientes.
- **Backend:** `BaseAppSetting`/`UpdateAppSetting` exponen la bandera; `validate_invoice_cancellable` y `validate_receipt_cancellable` omiten solo el bloqueo por turno cerrado cuando está activa. Las demás validaciones se mantienen.
- **Tests:** `invoice_cancellation_requests_test.dart` cubre el default `false`, la lectura desde JSON y la serialización del PATCH; el backend agrega pruebas de validación con turno cerrado y bandera activa.
- **Verificación:** `flutter analyze --no-pub` sin issues; `dart analyze packages/kardex_business` sin issues; tests de anulación/AppSettings 14/14. La suite completa mantiene 1 fallo preexistente en `devolutions_selection_test.dart`, no relacionado con este cambio.
- **Sin commit.**

## Correcciones de Auditoría — Anulación Fuera de Turno (Noviembre 2026)
- **C1 (aprobado):** la ruta `/settings` y sus subrutas ahora exigen sesión (`/login` si no hay) y `Modules.settings` (`/home` si no tiene permiso); el backend restringe las escrituras de AppSettings con `require_settings_access` y deja público solo `GET /app-settings/current` para el arranque.
- **M2 (aprobado):** `_saveSettings` construye un PATCH parcial con solo los campos modificados respecto de la configuración cargada, evitando que dos sesiones se sobrescriban mutuamente.
- **M4/B1 (aprobado):** tests backend de creación/aprobación con turno cerrado y bandera activa, y casos negativos con devoluciones activas/facturas anuladas; se restauró la aserción de `useReceiptCancellations` y se agregó un widget test del switch que verifica sincronización, guardado y PATCH parcial.
- **B3 (aprobado):** el subtítulo del switch y las wikis advierten que los arqueos cerrados conservan sus totales, pero los reportes vivos cambian y el reembolso de efectivo no se registra automáticamente.
- **Verificación:** `flutter analyze --no-pub` sin issues; `dart analyze packages/kardex_business` sin issues; tests relevantes y widget test del switch aprobados; suites completas con los fallos preexistentes ya documentados.
- **Sin commit.**
- **Deuda pendiente por decisión del usuario:** N1 (redirect en `AuthInitial/AuthLoading` al refrescar/deep-link), N3 (widget test desde `true` + campos numéricos/otros switches), N4 (test de creación de recibo con turno cerrado), N5 (tests de integración de rutas/redirect) y N6 (semántica Admin/root). N2 quedó corregido en la wiki del servidor.

## Redondeo hacia Arriba en Facturas (Noviembre 2026)
- **Objetivo:** nueva opción global `roundUpInvoiceTotals` (`false` por defecto) para que subtotales de línea y total de factura queden en unidades enteras.
- **Cálculo:** `InvoiceRounding` redondea el subtotal de cada línea hacia arriba y los descuentos hacia abajo, manteniendo `subtotal − descuentos = total`. No se agrega línea de redondeo.
- **Dominio y UI:** `AppSettingModel`/`UpdateAppSetting` y `AppSettingsCubit` exponen la bandera; `AppSettingsScreen` agrega el switch “Redondear a la Alta en Facturas” y lo incluye en el PATCH parcial.
- **Facturación:** `CommercialProductResult` aplica la regla por línea; `sale_terminal`, `anon_invoices` y `client_invoices` redondean el descuento global; `CreateInvoice.ensureCostAndTotal(applyRounding)` cuadra el total enviado. Órdenes y cotizaciones no se redondean.
- **Conversiones:** `current_orders` y `current_proforma` usan `projectedInvoiceTotal` para el diálogo de pago y el total mostrado; `confirm_order_invoice_modal` también muestra el total proyectado.
- **Tests:** `invoice_rounding_test.dart` cubre helpers, `ensureCostAndTotal`, `projectedInvoiceTotal` y serialización; el widget test de AppSettings cubre el nuevo switch y el PATCH parcial.
- **Correcciones de auditoría aprobadas (C1/M1/M2):** la facturación anónima móvil redondea el descuento global antes de abrir el diálogo de pago; `ensureCostAndTotal` recalcula el descuento de línea sobre el subtotal redondeado; y `process_anon_invoice` normaliza después de resolver `priceUnitFactor`.
- **Deuda pendiente (B1/B2/B3 y cobertura adicional):** documentada en `../deuda_tecnica_pendiente.md`.
- **Verificación:** `flutter analyze --no-pub` sin issues; `dart analyze packages/kardex_business` sin issues; tests nuevos y suites relevantes aprobados.
- **Sin commit.**

## Cobro de Abonos con Método, Moneda y Cambio (Noviembre 2026)
- **Objetivo:** que los abonos registren el método de pago, la moneda, el monto recibido y el cambio, igual que la facturación, y que el recibo los refleje.
- **Abonar/Liquidar:** `partial_payment_modal.dart` y `receipt_creator_screen.dart` ahora usan `showPaymentConfirmationDialog` para capturar Efectivo/Tarjeta/Transferencia, moneda primaria/secundaria, monto recibido, cambio y referencia; se envía `paymentMethod`, `bankReference` y `paymentDetail` al `CreateReceipt`. Se eliminó el slider duplicado: el diálogo de cobro es la confirmación.
- **Notas por monto:** `receipt_allocation.dart` distribuye las notas `CreditNoteType.monto` no vinculadas entre las facturas con saldo, deduplica por `id` y prioriza `invoiceId` sobre `invoiceDocNumber`. El mediador también deduplica notas y devoluciones por `id`, `isInSelected`/`removeFromSelected` comparan por `id`, y el modal deduplica los totales de notas y devoluciones por factura. El total de notas por monto se muestra en la barra inferior, bloquea el abono si supera la capacidad y permite abonos solo con notas.
- **Turno:** se conserva el `ShiftGuard` previo al modal y se agregó una segunda validación justo antes de crear el recibo, para no enviar `shiftId` nulo si el turno se cierra mientras se captura el pago.
- **Abono rápido:** `fast_payment_modal.dart` permite sobrepago en efectivo primario, aplica el saldo y calcula el cambio; tarjeta/transferencia siguen limitadas al saldo y exigen referencia.
- **Recibo:** los comprobantes muestran `Recibido` y `Cambio`; el PDF rotula `Total Cobrado` (antes `Total Recibido`). Las facturas conservan `Pagó con`.
- **UI:** el diálogo de cobro usa `SingleChildScrollView` y teclado decimal; `CustomSlider` escala la etiqueta; el modal rápido usa scroll; la barra inferior de Abonar usa `Wrap` y los títulos largos usan ellipsis para pantallas de 360 px.
- **Tests:** `fast_payment_modal_test.dart`, `payment_confirmation_dialog_test.dart` (incluye 360×640), `partial_payment_modal_test.dart` (incluye 360×640 con notas), `receipt_allocation_test.dart` (incluye efectivo + nota y listas duplicadas), `receipt_builder_test.dart`, `pending_invoice_mediator_test.dart` (incluye recarga con el mismo `id`) y `payment_detail_test.dart`.
- **Verificación:** `flutter analyze --no-pub` sin issues; `dart analyze packages/kardex_business` sin issues; suite frontend **402 passed** con el fallo preexistente de `devolutions_selection_test.dart`; backend **188 passed** con la nueva validación de pagos (incluye moneda secundaria deshabilitada) y sin regresiones.
- **Sin commit.** La sincronización `main` → `lite` queda pendiente para el lote final por decisión del usuario.

## Precios Preferenciales de Cliente Opcionales (Noviembre 2026)
- **Objetivo:** permitir que el nivel de precio del cliente (`1..4`) se aplique al vender solo cuando el ajuste global `useClientPreferredPrices` esté activo; el cliente decide con la bandera `usePreferredPrice`.
- **Dominio:** `AppSettingModel`/`UpdateAppSetting` exponen `useClientPreferredPrices` (`true` por defecto, sin migración). `BaseClient` usa `usePreferredPrice = true` y nivel `1` por defecto; `CreateClient` nace en `false` + nivel `1`; `ClientInDb` y los documentos persistidos/legacy sin el campo se leen como `true` + su nivel (o `1` si falta). `UpdateClient` expone `bool? usePreferredPrice` e `int? defaultPriceLevel` y conserva `false` al serializar.
- **Policy:** `ClientPricePreferencePolicy` (`core/policies/clients/`) pura, con `client: ClientInDb?` y `enabled: bool`; `preferredPriceLevel` devuelve `1..4` solo si la bandera global está activa, existe cliente, `client.usePreferredPrice` es `true` y el nivel es válido. `AppSettingsPolicy.clientPricePreferenceFor(client)` la construye.
- **UI:** `ClientPriceLevelDropdown` compartido entre los diálogos del catálogo y de finanzas; “Sin Preferencia” guarda `false` + `1`, “Precio N” guarda `true` + `N`. Los formularios envían siempre ambos campos, normalizan `true` + nivel inválido a `false` + `1` y solo muestran el selector con el ajuste global activo. `AppSettingsScreen` agrega el switch “Precios Preferenciales para Clientes”.
- **Ventas:** `SaleTerminalViewController` aplica el nivel al seleccionar cliente y `ClientInvoiceViewController` mantiene `selectedPriceLevel`, reprecia los ítems y lo conserva para productos nuevos cuando no hay preferencia; con `usePreferredPrice = false` o bandera global apagada no se toca el carrito. La preferencia solo se resuelve cuando `AppSettingsCubit.currentSettings` está cargado; mientras no lo esté, no se reprecia. La tabla web y la pantalla móvil de facturación usan `selectedPriceLevel` en lugar de leer `defaultPriceLevel` directamente.
- **Tests:** `client_price_preference_policy_test.dart` (tabla completa con `usePreferredPrice`, defaults de modelo y `UpdateClient`), ampliación de `app_settings_policy_test.dart`, `client_preferred_price_controller_test.dart` (terminal y facturación con cubit falso de AppSettings, incluido el caso “settings sin cargar”) y widget test del nuevo switch.
- **Verificación:** `dart format` sobre archivos tocados; `flutter analyze` sin issues; `dart analyze packages/kardex_business` sin issues; `flutter test` completo **493 passed**; backend `ruff`/`ty` OK y `pytest` **473 passed**; hot restart de la app Windows con DTD sin errores de runtime.
- **Sin commit.** La sincronización `main` → `lite` queda pendiente para el lote final por decisión del usuario.

## Movimientos de Caja sin Turnos (Noviembre 2026)
- **Objetivo:** permitir entradas/salidas de caja cuando `useShifts = false`, sin turno, ancladas a sucursal + creador, y conservar el flujo con turnos.
- **Modelo/query:** `BaseShiftCashMovement` y `CreateShiftCashMovement` usan `String? shiftId`; `toJson` omite el campo nulo y `fromJson` preserva `null`. `ShiftCashMovementQueryParams` agrega `createdBy`.
- **Lectura:** `ReadShiftCashMovementsCubit` acepta `shiftId`, `branchId`, `createdBy`, `startDate` y `endDate`, consulta con esos filtros y descarta eventos del repositorio que no coincidan.
- **Creación:** `showCreateCashMovementDialog` acepta `shift` opcional + `branchId`; sin turno oculta el efectivo esperado y ajusta textos. `showCashMovementsListDialog` opera en modo turno o standalone; agrega `showStandaloneCashMovements(context)` y `canDelete` por creador/root/Admin.
- **POS/Home/Comercio:** el botón de movimientos del POS ya no depende de `ShiftsGateFilter`; con turnos apagados abre standalone. Nuevo `CashMovementsGateFilter` expone "Movimientos de Caja" en el Home y en el menú Comercial.
- **Turnos apagados:** `ShiftViewerDialog` oculta "Nuevo Movimiento" salvo que el turno esté abierto y `useShifts = true`.
- **Impresión/etiquetas:** el ticket omite la fila "Turno" sin `shiftDocNumber` ni `shiftId`; se retiró "(Turnos)" de las tarjetas de flujo de caja y del PDF de arqueo.
- **Tests:** `cash_movement_and_arqueo_test.dart` (serialización/deserialización sin turno y PDF sin fila de turno), `shift_cubit_test.dart` y `gate_test.dart` con `CashMovementsGateFilter`; **21 passed**. `flutter analyze` sin issues.
- **Sincronización `main` → `lite`:** sincronizado el 2026-11-28 con el merge de `main` (`45288e51`). En `lite` quedaron replicadas la exposición en su `home_modules_registry.dart` y el menú Comercial; el botón del POS usa el mismo gate y no requirió cambios lite-only.
- **Sin commit.**

### Corrección de auditoría (2026-11-28)
- **Standalone real:** `ShiftCashMovementQueryParams` agrega `standaloneOnly` y `ReadShiftCashMovementsCubit` lo activa cuando no hay `shiftId`; filtra tanto la carga como los eventos para aceptar únicamente movimientos con `shiftId` nulo o vacío.
- **Policy Object:** nuevo `CashMovementPolicy` (`packages/kardex_business/lib/src/core/policies/cash_movements/`) exportado en `core.dart`. `deletionDecision` recibe `authUserId`, `authUserRole`, `createdById`, `shiftId` e `isShiftOpen` y refleja la regla del backend.
- **Anulación por movimiento:** `cash_movements_list_dialog.dart` decide con la policy según `movement.shiftId` (turno abierto/misma sucursal vs. creador/root/Admin), y los textos de confirmación ya no asumen “sin turno”.
- **Admin/root:** `showStandaloneCashMovements` omite el filtro `createdBy` para `Admin`/`root`, por lo que ven y pueden anular movimientos ajenos de la sucursal; el resto se limita a los propios.
- **Settings cargados:** `CashMovementsGateFilter`, `ShiftCashMovementsIconButton` y `openShiftCashMovementsModal` deniegan/omiten la acción mientras `currentSettings == null`; ya no asumen `useShifts=false` por defecto.
- **Caminos cerrados:** `ShiftManagementDialog` oculta “Movimientos de Efectivo” con turnos apagados y `ShiftViewerDialog` usa `BlocBuilder` para que “Nuevo Movimiento” reaccione a los settings.
- **Menores:** normalización de `shiftId` vacío en el modelo Dart, subtítulo del switch de turnos actualizado, comentarios del printer corregidos y `CashMovementsGateFilter` catalogado en `wiki/sistema_gates.md`. El Home móvil/tablet solo renderiza categorías de módulo (`getHomeOptions`), no submodules; por eso la entrada standalone vive en el menú Comercial de esas plataformas.
- **Tests:** cubit standalone (carga y eventos), policy de anulación, gate sin settings, normalización de `shiftId` vacío y reporte backend con/sin turno. Dirigidos: **27 passed** en frontend y **58 passed** en backend; `flutter analyze`, `dart analyze packages/kardex_business`, `ruff check` y `ty check` sin issues.
- **Sin commit.**

### Ajuste de requisito: lista por usuario (2026-11-28)
- **Se eliminó `standaloneOnly`** de `ShiftCashMovementQueryParams` y del cubit. Con `shiftId == null` la lista ya no filtra por turno: acepta movimientos con y sin `shiftId`; con `shiftId` definido sigue filtrando por ese turno. Se conservan los filtros por `branchId`, `createdBy`, `startDate`, `endDate` y el filtrado de eventos.
- **Renombres de lista:** `showStandaloneCashMovements` pasó a `showUserCashMovements`; comentarios y textos hablan de “Movimientos de Caja” o “por usuario”, no de modo standalone. La creación sin turno conserva el lenguaje “sin turno”.
- **Indicador visual:** cada movimiento muestra `CON TURNO` o `SIN TURNO`; la anulación sigue decidiéndose por `movement.shiftId`, con las mismas reglas y textos.
- **Se mantienen:** Admin/root ven todos los usuarios, el resto solo el suyo; gate/icono esperan settings cargados; confirmaciones, toast e impresión usan `movement.shiftId`.
- **Tests:** se reemplazó el test que exigía excluir movimientos con turno por uno que confirma que, sin `shiftId` y con `createdBy`, se aceptan movimientos con y sin turno; se conserva el test de filtro por turno y el de anulación por `movement.shiftId`. Dirigidos: **28 passed**; `flutter analyze` y `dart analyze packages/kardex_business` sin issues.
- **Sin commit.**

### Corrección final: turno real y reactividad del icono (2026-11-28)
- **Resolución de turnos en la lista:** `_CashMovementsListDialogState` resuelve cada `shiftId` con `ShiftsRepository.getShiftById`, cachea en `Map<String, ShiftInDb>` y evita fetches repetidos con `_requestedShiftIds`. La resolución se dispara con `BlocListener` cuando el cubit emite `ReadShiftCashMovementsLoaded`, no en cada build.
- **Anulación:** se usa el estado real del turno resuelto (`open`). En la lista por usuario no se exige que el turno sea de la sucursal actual, igual que el backend; en el diálogo de un turno concreto se conserva la restricción de sucursal. Mientras el turno no esté resuelto, “Anular” no se muestra.
- **Impresión:** el `shiftDocNumber` se toma del turno resuelto cuando la lista no se abrió desde un turno concreto, evitando imprimir el UUID.
- **Icono del POS:** todo el build queda dentro de `BlocBuilder<AppSettingsCubit>`; se suscribe incluso en estado inicial, oculta el botón sin settings, y con turnos activos encadena `AuthCubit` + `ShiftCubit` para reaccionar al cambio de sucursal. Se mantienen las guardas `getIt.isRegistered`.
- **Tests:** nuevos casos del icono para carga inicial de settings y cambio de sucursal; **30 passed**. `flutter analyze` y `dart analyze packages/kardex_business` sin issues.
- **Nota de vigencia:** las menciones históricas a “standalone”/“standaloneOnly” quedan obsoletas. El comportamiento actual es filtro por usuario/sucursal/fechas; solo se filtra por `shiftId` cuando la lista se abre desde un turno concreto.
- **Sin commit.**

## Arqueo de Usuarios (Noviembre 2026)
- **Objetivo:** nueva pantalla “Arqueo de Usuarios”, separada de “Arqueo y Resultados por Usuario”, para consultar el efectivo neto de varios usuarios en un solo día.
- **Modelo:** `TotalsResult` agrega `devolutionTotal`, `devolutionCount`, `creditNoteTotal` y `creditNoteCount` con defaults `0`, parseo tolerante y serialización.
- **Policy:** `UserCashArqueoPolicy` (`packages/kardex_business/lib/src/core/policies/cash_arqueo/`) calcula `UserCashArqueoSummary.netCash = facturas contado + abonos contado + entradas - salidas - devoluciones confirmadas`. Las notas de crédito de monto se mantienen en el summary como dato informativo y **no restan** del efectivo. Ignora movimientos eliminados, ventas a crédito y abonos que no sean efectivo; exportada en `core.dart`.
- **Cubit:** `ReadUsersArqueoCubit` mantiene `selectedUsers`, `date` y `branchId`; lanza un `TotalsQueryParams` por usuario en paralelo con `Future.wait`, captura errores por usuario y expone `setUsers`, `setDate`, `clearSelection` y `retryUser`. Estado inicial/loading/loaded (entradas con summary o error)/error global. Un guard `_isLoading` bloquea cargas y acciones concurrentes, y el filtro deshabilita sus controles mientras carga.
- **Selector:** `ReadActiveUsersCubit.loadActiveUsers({branchId})` filtra por sucursal. `MultiUserSelectionDialog` permite búsqueda por nombre/rol, checkboxes, “Seleccionar todos”, “Limpiar” y “Aplicar (N)”; recibe `lockedUser` para que un vendedor solo vea y aplique su propio usuario. También recibe `currentUser`: la lista fusiona selección inicial + activos de la sucursal + usuario autenticado, deduplica por id y muestra al usuario actual primero. Así un Admin puede seleccionarse aunque su documento no tenga la sucursal activa en `branches`.
- **Bug Admin/selector (2026-11-28):** se corrigió que un Admin no pudiera seleccionarse a sí mismo cuando `/users/active?branchId=...` no lo devolvía por no pertenecer a esa sucursal. La fusión se aplica también a “Seleccionar todos” y “Aplicar”, y conserva selecciones iniciales fuera de la lista activa.
- **Búsqueda global (2026-11-28):** `MultiUserSelectionDialog` ahora carga `/users/active` sin `branchId`, igual que el selector individual de usuarios; la búsqueda por nombre/rol es local sobre todos los usuarios activos no internos. Se eliminó el parámetro `branchId` del diálogo. Los usuarios de otras sucursales y los Admins no asignados a la sucursal actual aparecen; el root interno sigue excluido, salvo por el merge del usuario autenticado.
- **Ubicación del selector (2026-11-28):** `multi_user_selection_dialog.dart` se movió de `lib/src/modules/commercial/users_arqueo/dialogs/` a `lib/widgets/dialogs/selectors/`, junto a los demás selectores, y se exporta desde `widgets.dart` para reutilizarlo en otros módulos.
- **UI:** `UsersArqueoScreen` con filtro de fecha única, botón “Usuarios (N)”, refresco y estado vacío “Selecciona uno o más usuarios para ver su arqueo”. `UserCashArqueoCard` muestra avatar/rol, “Dinero en Efectivo” expandible, entradas/salidas y el desglose de facturas, abonos, movimientos, devoluciones y notas informativas; tarjeta de error con reintento por usuario.
- **Rutas/menús:** `RouteNames.usersArqueo = 'users-arqueo'`, ruta bajo `/commercial`, tarjeta en Home y opción en el menú Comercial con el mismo gate `CommercialSubModules.createInvoice`; también se registró en `ShortcutRegistry`. No se agregó a Finanzas.
- **Tests:** `user_cash_arqueo_policy_test.dart` (fórmula, notas informativas, cero y exclusiones), `users_arqueo_cubit_test.dart` (dos usuarios, selección vacía, error parcial, reintento, limpieza, bloqueo de cargas concurrentes y controles deshabilitados), `user_cash_arqueo_card_test.dart` (expansión, nota informativa sin signo negativo, tarjeta de error y ancho de 360 px) y `multi_user_selection_dialog_test.dart` (búsqueda, selección múltiple y aplicar). **15 passed** en arqueo; **30 passed** incluyendo `cash_movement_and_arqueo_test.dart`; `flutter analyze --no-pub` sin issues.
- **Sincronización `main` → `lite`:** sincronizado el 2026-11-28 con el merge de `main` (`45288e51`). `TotalsResult`, policy y selector son compartidos; en `lite` quedaron replicadas la ruta `users-arqueo` y la exposición en su `home_modules_registry.dart` y menú Comercial.
- **Sin commit.**

### Ajustes de precisión (2026-11-28)
- **Carrera bloqueada:** `ReadUsersArqueoCubit` expone `isBusy`, retorna sin operar en `loadReports`, `setUsers`, `setDate`, `clearSelection` y `retryUser` mientras hay una operación en curso, y libera el flag en `finally`. El reintento también activa `isBusy`; `UsersArqueoFilterBar` deshabilita “Usuarios”, “Limpiar selección”, el selector de fecha y el refresco mientras `isBusy` es true o el estado es `ReadUsersArqueoLoading`, y se rehabilita con el emit final del reintento.
- **Movimientos de Caja del día:** `showUserCashMovements` consulta hoy de 00:00:00.000 a 23:59:59.999 mediante `todayCashMovementRange()`; `resolveCashMovementDateRange()` completa fechas faltantes y no aplica rango en modo turno. El encabezado sin turno muestra el chip “Hoy” solo si el rango coincide con el día actual; con un rango personalizado muestra `dd/MM/yy` o `dd/MM/yy - dd/MM/yy`.
- **Notas de crédito informativas:** `UserCashArqueoPolicy.netCash` ya no resta notas; la tarjeta muestra “Notas de crédito (informativo)” sin signo negativo. Se conservan monto y cantidad en el summary.
- **Reporte autenticado:** `reports_router` exige `auth_middleware`; sin restricción de rol ni de `userId`.
- **AppBar:** `UsersArqueoScreen` usa el `AppBar` estándar del tema global (azul oscuro) en lugar de forzar fondo blanco, para mantener congruencia con los demás módulos.
- **Header/filtros:** `UsersArqueoFilterBar` se alineó al patrón de **Ventas por Producto** y **Ventas por Factura**: `Card` + `Padding(8)`, `DatePickerListTile`, selector de usuarios con `OutlinedButton` estilo `UserDropdownSelector`, `PrimaryMenuButton` “Filtrar” y `SecondaryMenuButton` “Limpiar”. El cuerpo usa el padding estándar de 4 px. “Limpiar” resetea fecha a hoy y limpia la selección mediante `clearFilters()`.
- **Verificación:** frontend **34 passed** en los archivos indicados con `flutter analyze --no-pub` sin issues. Backend sin cambios en este ajuste.
- **Sin commit.**

### Total consolidado e impresión por usuario (2026-11-28)
- **Policy:** `UserCashArqueoPolicy.aggregate(...)` suma todos los campos de una colección de summaries (montos, conteos y notas informativas) y devuelve ceros con la lista vacía.
- **Estado:** `ReadUsersArqueoLoaded` expone `successfulEntries`, `successCount`, `errorCount` y `totalSummary` (este último `null` sin usuarios exitosos).
- **Total consolidado:** `UsersCashArqueoTotalCard` se inserta como primer ítem de la lista, muestra “Total de N usuarios”, neto, entradas, salidas, “N con error” cuando aplica y el mismo desglose expandible de las tarjetas individuales. No incluye impresión.
- **Impresión por usuario:** `UserCashArqueoCard` agrega `onPrintTicket`/`onPrintPdf`, un menú `Icons.print_rounded` con “Ticket térmico” y “PDF A4”, spinner local mientras imprime y toast de error. Solo se ofrece con `summary` y `result` disponibles.
- **PDF/ticket:** `UserCashArqueoPdfTemplate` genera A4 con encabezado de sucursal, KPIs, resumen de caja física, movimientos no eliminados y firmas. `user_cash_arqueo_printer.dart` expone `printUserCashArqueoPdf`, `printUserCashArqueoTicket` y `generateUserCashArqueoTicketPdf` (ticket 58/80 mm), con nombre `arqueo_usuario_<usuario>_<yyyyMMdd>.pdf`.
- **Pantalla:** obtiene sucursal y fecha del cubit; sin sucursal muestra toast y no imprime. Pasa callbacks solo a tarjetas con datos completos y conserva los `ValueKey` por usuario.
- **Tests:** policy con agregación y vacío, getters del estado, menú de impresión, tarjeta consolidada (incluido 360 px), PDF A4 y tickets 80/58 mm. **43 passed** en los siete archivos indicados; `flutter analyze --no-pub` sin issues.
- **Sin commit.**

### Correcciones B3 + B1 (2026-11-28)
- **PDF Unicode:** `PdfTheme.newDocumentWithUnicodeBaseFont()` carga Noto Sans con caché estática y crea el documento con `base`, `bold` y `fontFallback` en la misma fuente. `UserCashArqueoPdfTemplate` lo usa; `PdfTheme.newDocument()` queda intacto para las demás plantillas.
- **Conteo del consolidado:** `ReadUsersArqueoLoaded` agrega `loadingCount`. `UsersCashArqueoTotalCard` pluraliza (“Total de 1 usuario” / “Total de N usuarios”), muestra “N con error”, “N recalculando” y usa `Wrap` + `Flexible` para no desbordar a 360 px.
- **Tests:** PDF A4 con usuario y sucursal acentuados (“Ana Muñoz”, “Sucursal Núñez”), getters con success/error/loading y tarjeta consolidada en singular, plural y estados mixtos. **29 passed** en los cinco archivos indicados; `flutter analyze --no-pub` sin issues.
- **Sin commit.**

### Total consolidado imprimible (2026-11-28)
- **Color sólido:** el encabezado de `UsersCashArqueoTotalCard` usa `AppThemeTokens.info` al 8 % sin degradado y expone `Key('users_cash_arqueo_total_header')` para tests.
- **Menú reutilizable:** nuevo `UserCashArqueoPrintMenu` con spinner, menú deshabilitado, opciones “Ticket térmico”/“PDF A4” y toast de error. Lo comparten la tarjeta individual y la consolidada.
- **Modelo de impresión:** `UserCashArqueoPrintEntry` (`user` + `summary`) vive en `tools` y evita dependencias del cubit. La pantalla mapea `successfulEntries`.
- **Consolidado A4:** `UsersCashArqueoPdfTemplate` incluye encabezado, KPIs, resumen consolidado, tabla por usuario (facturas, abonos, entradas, salidas, devoluciones, efectivo), firmas y footer; usa Noto base.
- **Consolidado térmico:** `printUsersCashArqueoTicket` / `generateUsersCashArqueoTicketPdf` generan 58/80 mm con resumen, una entrada por usuario y firmas. `printUsersCashArqueoPdf` usa `Printing.layoutPdf`; nombre `arqueo_usuarios_<yyyyMMdd>.pdf`.
- **Pantalla:** pasa `onPrintTotalTicket`/`onPrintTotalPdf` solo con `totalSummary` y sucursal disponibles; sin sucursal no se ofrece impresión.
- **Tests:** encabezado sin gradiente, menú del total, 360 px, PDF consolidado con 2 usuarios acentuados y ticket consolidado. **34 passed** en los seis archivos indicados; `flutter analyze --no-pub` sin issues.
- **Sin commit.**

### Arqueo de Usuarios con composite (2026-11-28)
- **Modelo:** `UsersCashArqueoComposite` y `UserCashArqueoSummaryComposite` en `domain/models/composite/`, con `toSummary()` hacia `UserCashArqueoSummary`; exportados en `models.dart`.
- **Data layer:** `CompositeDataSource.getUsersCashArqueo(...)` llama `GET /composite/users-cash-arqueo` con `branchId`, fechas y `userIds` unidos por coma. `CompositeRepository` parsea el modelo.
- **Cubit:** `ReadUsersArqueoCubit` usa `CompositeRepository` y hace **una sola llamada** para N usuarios. Mapea cada `userId` a su `UserInDb`; los ausentes quedan en ceros. `UsersArqueoEntry.success` ya no requiere `TotalsResult` (`result` null). `retryUser` recarga el composite completo. Se mantienen `isBusy`, `setUsers`, `setDate`, `clearSelection` y `clearFilters`.
- **Impresión bajo demanda:** la pantalla conserva `ReportsRepository`; si `entry.result` es null, consulta `GET /reports/total-results-by-date-range` solo para ese usuario y fechas antes de imprimir. `canPrint` depende únicamente de `entry.summary != null`. La impresión del total sigue usando los summaries del composite.
- **Tests:** fake `CompositeRepository` con una sola llamada, usuario sin fila en ceros, error global, reintento, concurrencia y controles deshabilitados. **53 passed** en los ocho archivos indicados; `flutter analyze --no-pub` sin issues.
- **Sin commit.**

### Corrección A1 — resumen de impresión individual (2026-11-28)
- **Snapshot:** tras resolver el `TotalsResult` bajo demanda, `_printTicket`/`_printPdf` recalculan `snapshotSummary` con `UserCashArqueoPolicy.summarize(result)` mediante el helper puro `buildUserCashArqueoPrintSummary`. El ticket/PDF individual usan ese snapshot, no el summary del composite.
- **Guard:** la impresión individual sigue disponible con `entry.summary != null`; la impresión del total sigue usando los summaries del composite.
- **Sucursal de impresión:** `_resolveResult` recibe el `branchId` capturado de la sucursal mostrada en la pantalla, en lugar de leer `AuthCubit.currentBranchId` al momento de imprimir.
- **Tests:** nuevo caso en `user_cash_arqueo_policy_test.dart` con un summary composite distinto al `TotalsResult` para verificar que el snapshot se recalcula. **36 passed** en los seis archivos indicados; `flutter analyze --no-pub` sin issues.
- **Sin commit.**


### Módulo Entradas por Compra (2026-12-01)
- **Dominio:** `PurchaseEntrySettings`/`UpdatePurchaseEntrySettings`, `AppSettingsPolicy.purchaseEntries`, policies puras `PurchaseEntryPricingPolicy` y `PurchaseEntryFeaturePolicy`, modelos/DTOs, query params, DataSource, repositorio reactivo y DI/barrels.
- **UI:** gate `PurchaseEntriesGateFilter`, switch maestro y sub-switches con presets Farmacia/Estándar, diálogo/modal de producto, formulario web/mobile y listado/detalle con acciones solo en `pending`.
- **Rutas/menús:** una sola entrada "Entradas por Compra" en Inventario, Home y atajos; `TransactionSubType.purchase` con label "Compra" y visor de detalle.
- **Historial por producto:** `EntryHistoryInDb.source` con default `"entry"` y badge "Compra" cuando `source == "purchase"`.
- **7.2 conservador:** "Entrada de Inventario" se mantiene con advertencia visible en el menú y en la pantalla; no se elimina ni renombra.
- **Onion CLI:** se generaron los esqueletos con `onion dart purchase_entry` y `onion flutter-module purchase_entry`; se consolidaron en `lib/src/modules/inventory/purchase_entries/` (`cubit/`, `form/`, `list/`, `detail/`, `dialogs/`, `models/`, `web/`, `mobile/`, `widgets/`) y se eliminaron los stubs duplicados.
- **Verificación:** `dart analyze packages/kardex_business`, `flutter analyze --no-pub` y tests de dominio/UI sin issues.
- **Sin commit en `main` original; trabajo en worktree `purchase-entries-front`, rama `feat/purchase-entries`.** La sincronización a `lite` queda pendiente.

### Segundo nombre de producto `name2` y etiqueta configurable (2026-12-06)
- **Modelos:** `BaseProduct.name2` (default `""`), `CreateProduct`/`ProductInDb`/`ProductInDbInBranch` con `super.name2` y `copyWith`, y `UpdateProduct.name2` opcional. `ProductInDbInBranch.copyWith` acepta `name2`.
- **Ajustes globales:** `AppSettingModel.useProductName2` (default `false`) y `productName2Label` (default "Nombre 2", max. 16). Helper estatico `normalizeProductName2Label` (trim, fallback y recorte). `UpdateAppSetting` envia solo lo modificado y normaliza el label.
- **Policy:** `AppSettingsPolicy.showProductName2Field` y `productName2Label` normalizado.
- **Settings UI:** switch "Mostrar campo de segundo nombre en productos" con `_useProductName2` sincronizado, incluido en cambios sin guardar y en el PATCH parcial; `ListTile` "Nombre del campo" visible solo al activarlo.
- **Dialogo:** nuevo `product_name2_label_settings_dialog.dart` (maxLength 16, Restaurar/Cancelar/Guardar, guardado inmediato via `UpdateAppSetting`), modelado en `tax_id_label_settings_dialog.dart`.
- **Formularios:** campo condicionado por policy despues de Marca en `create_product_dialog` y `create_product_with_data_dialog`, con key `product_name2` y escritura de `creationMap['name2']`.
- **Alcance:** la etiqueta es solo visual; no se indexa ni se guarda en el producto (vive en AppSettings). `name2` sí se indexa y persiste en `Products` y en el snapshot operativo de ventas en espera y borradores locales; no llega a documentos finales (facturas, entradas, salidas, traslados emitidos, PDFs, listados ni impresiones).
- **Verificacion:** `flutter analyze` sin issues. Tests nuevos en `test/product_name2_test.dart`, no ejecutados por indicacion.
- **Sin commit.** Cambios locales en la rama `main`.

### Movimiento de caja "Saldo Inicial" (2026-12-06)
- **Objetivo:** reconocer un movimiento de caja de entrada con motivo "Saldo Inicial" y mostrarlo separado de las entradas regulares en todos los arqueos, sin alterar los totales de efectivo.
- **Policy:** `CashMovementPolicy` agrega `openingBalanceReason`, `normalizeReason`, `isOpeningBalance` (solo entradas, motivo normalizado) y helpers puros `openingBalanceMovements`, `regularMovements`, `openingBalanceTotal` y `openingBalanceCount` que ignoran `isDeleted`.
- **Modelos:** `BaseShift`, `ShiftInDb` y `ShiftPreview` agregan `initialBalanceTotal`/`initialBalanceCount` (default 0, JSON). `ShiftArqueoTotals` y `UserCashArqueoSummaryComposite` los parsean; `UserCashArqueoSummary` los incorpora en `summarize` y `aggregate` con `regularCashInMovementsTotal = cashInMovementsTotal - initialBalanceTotal`.
- **Compatibilidad:** `cashInTotal`, `cashInMovementsTotal` y `netCash` siguen siendo inclusivos. `expectedCashBreakdown` agrega `initialBalanceTotal` y `regularCashInTotal` sin cambiar `cashInTotal` ni `expectedCash`.
- **Captura:** el diálogo de creación muestra el chip "Saldo Inicial" solo con `useShifts == false`; con turnos activos nunca aparece. El movimiento se guarda como entrada normal con ese motivo.
- **Arqueos:** resumen, consolidado, ticket, PDF y visor de turno muestran "Saldo inicial" y "Entradas de caja" regulares; las pestañas/listas de movimientos separan el bloque "Saldo Inicial" del resto. Los turnos antiguos recalculan el saldo inicial desde la lista de movimientos cuando está disponible.
- **Diario y usuarios:** `daily_cash_flow_*`, tarjetas de movimientos, diálogo de movimientos, tarjetas de arqueo por usuario, reconciliación y sus impresiones/PDF usan la policy; la tabla consolidada de usuarios agrega la columna "Saldo inicial".
- **Pruebas:** normalización (exacto, mayúsculas, espacios extra, salida y otro motivo), exclusión de eliminados, `summarize` con saldo inicial, `regularCashInMovementsTotal`, `netCash` inclusivo, agregación multi-usuario y `expectedCashBreakdown`. `flutter analyze` sin issues; suite con una falla preexistente ajena en `quotation_order_search_test.dart`.
- **Revisión:** se corrigió el hallazgo crítico F-01 en `UserCashReconciliationCard` (el chip "Mov. netos" duplicaba el saldo inicial porque usaba el total inclusivo). Ahora usa `regularCashInTotal` y se agregó un test de regresión en `test/cash_reconciliation_test.dart`.
- **Sin commit.**