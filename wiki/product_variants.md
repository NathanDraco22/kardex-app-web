# Variantes de Producto (`kardex_app_front`, rama `main`)

Documentación de la arquitectura y UI de **variantes de producto** en el frontend Flutter. Su contraparte en el backend está en `kardex-server/wiki/modules/product_variants.md`.

---

## 1. Dominio y Políticas (`packages/kardex_business`)

- **`ProductVariantPolicy`** (`packages/kardex_business/lib/src/core/policies/products/product_variant_policy.dart`):
  - Límites: `maxAxes = 2`, `maxAxisNameLength = 32`, `maxVariantsPerRequest = 100`, `maxChildrenPerParent = 200`.
  - Normalización de ejes, validación de hijos (`validateVariantChild`), clave canónica (`combinationKey`), detección de duplicados (`validateNoDuplicateCombinations`), generación determinista de nombre (`buildVariantName`) y código (`buildVariantCode`), cálculo de stock total (`computeParentTotalStock`) y rango de precios (`computeParentPriceRange`).
- **Modelos y endpoints (`ProductsRepository`):**
  - `useProductVariants` (`bool`, default `false`) y `variantAttributes` (`List<VariantAttributeDefinition>`) en `AppSettingModel` / `AppSettingsPolicy`.
  - `isVariantParent`, `parentId`, `variantAxes`, `variantAttributes`, `children` en `ProductModel` / `ProductInDbInBranch`.
  - `ProductQueryParams`: `onlyRootProducts`, `excludeVariantParents`, `parentId`, `includeChildren`.
  - Métodos en `ProductsRepository`: `createProductWithVariants`, `getProductVariants`, `addVariantsToParent`, `bulkUpdateVariantPrices`, `getProductInBranchByExactCode`.

---

## 2. Configuración (`AppSettings`)

- **`lib/src/modules/settings/view/app_settings/app_settings_screen.dart`:**
  - `SwitchListTile` **"Variantes de producto"** (`useProductVariants`).
  - Acceso **"Configurar atributos sugeridos"** cuando el flag está activo.
- **`lib/src/modules/settings/view/app_settings/widgets/variant_attributes_editor_dialog.dart`:**
  - CRUD de `VariantAttributeDefinition` (nombre 1..32 caracteres, valores sin duplicados case-insensitive).
  - Barra de **presets rápidos** basada en `kBuiltInVariantPresets` (`Tallas`, `Calzado`, `Colores`, `Sabores`, `Tamaño`).

---

## 3. Catálogo de Productos (Creación y Gestión)

- **Presets compartidos:** `lib/widgets/variants/variant_presets.dart` (`kBuiltInVariantPresets`: Ropa Talla × Color, Tallas, Calzado, Colores, Sabores, Tamaño).
- **Creación (`create_product_dialog.dart` + `form_section.dart` + `variant_builder_section.dart`):**
  - Cuando `useProductVariants == true` y `productType == ProductType.item`, el diálogo de creación muestra el toggle **"Este producto tiene variantes"**.
  - Al activarlo, muestra una **tarjeta resumen compacta** con ejes, conteo de variantes y precio base, y el botón **"Configurar variantes" / "Editar variantes"** que abre `showVariantBuilderDialog(...)` en un diálogo amplio aparte (preservando `initialResult`).
  - `VariantBuilderSection` incluye:
    - Presets rápidos en 1 clic y constructor de 1–2 ejes con autocompletado desde `AppSettings.variantAttributes`.
    - Checkbox **"Código distinto por variante"** (apagado por defecto; oculta la columna Código y deja que el servidor autogenere códigos).
    - Checkbox **"Usar el mismo costo y precio para todas las variantes"** (encendido por defecto; aplica costo inicial y precio 1 globales a todas las combinaciones).
    - Navegación por teclado entre celdas (`Tab` / `Enter` / `ArrowUp` / `ArrowDown`).
- **Gestión en producto padre (`manage_product_variants_dialog.dart`):**
  - Disponible desde el chip **"Variantes"** en la tabla web (`products_table.dart`) y vista móvil (`product_list_screen_mobile.dart`) para cualquier producto con `isVariantParent == true`.
  - Permite listar variantes (`getProductVariants`), **Agregar variantes** (`addVariantsToParent`, validando límites 100/200) y **Actualizar precios en lote** (`bulkUpdateVariantPrices`, `salePrice1..6` para todas o seleccionadas).
  - Refresca `ReadProductCubit` al cerrar si hubo cambios.

---

## 4. Operación Diaria (Ventas, Compras, Entradas y Salidas)

- **Matriz de cantidades (`VariantQuantityMatrixDialog`):** `lib/widgets/variants/variant_quantity_matrix_dialog.dart` (+ `VariantMatrixGrid`, `VariantListTable`, `VariantMobileList`, `VariantCellInput` con celdas de 44 px, sombreado ámbar `Colors.amber.shade200` y diálogo al 94% de altura).
- **Matriz de entradas con costo (`VariantEntryMatrixDialog`):** `lib/widgets/variants/variant_entry_matrix_dialog.dart`:
  - Checkbox **"Usar el mismo costo para todas las variantes"** (encendido por defecto) precargado con `lastCost`/`averageCost`, o costo individual por fila al desmarcarlo.
  - Navegación con `Enter`/`Tab` y `ArrowUp`/`ArrowDown`.
- **Flujos integrados:**
  - **Terminal de Ventas (`sale_terminal`):** `ReadTerminalProductCubit` envía `onlyRootProducts: true, includeChildren: true` cuando `useProductVariants == true`. Los padres muestran badge de variantes y stock agregado en `TerminalProductTile`; al tocarlos abre `VariantQuantityMatrixDialog` y agrega cada variante como ítem individual del carrito.
  - **Facturación y proformas:** `anon_invoices`, `client_invoices`, `current_proforma` y `SearchProductCommercialDialog`.
  - **Entradas por compra (`purchase_entries`):** `addPurchaseEntryProductAction` filtra `onlyRootProducts` y abre `VariantEntryMatrixDialog`.
  - **Entradas de inventario (`inventory_entry`):** `addInventoryEntryProductAction` (web y mobile) filtra `onlyRootProducts`, abre `VariantEntryMatrixDialog` y auto-agrega las filas a `ProductTableController`.
  - **Salidas de inventario (`inventory_exit`):** `addInventoryExitProductAction` (web y mobile) filtra `onlyRootProducts`, abre `VariantQuantityMatrixDialog(restrictStock: true)` y auto-agrega las filas a `ProductTableController`.

---

## 5. Pruebas

- `test/product_variants_business_test.dart`
- `test/app_settings_variants_test.dart`
- `test/create_product_variants_builder_test.dart`
- `test/manage_product_variants_dialog_test.dart`
- `test/variant_quantity_matrix_dialog_test.dart`
- `test/variant_entry_matrix_dialog_test.dart`
- `test/purchase_entry_variants_test.dart`
- `test/read_terminal_product_cubit_test.dart`
