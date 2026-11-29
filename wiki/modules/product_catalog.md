# Documentación del Módulo: Catálogo de Productos (`product_catalog`)

El módulo **Catálogo de Productos** gestiona el catálogo maestro de artículos, su clasificación taxonómica (categorías), las unidades de medida, las escalas de conversión estandarizadas y las reglas de fijación de precios en `kardex_app_front`.

---

## 1. Arquitectura y Submódulos

Ubicación: `lib/src/modules/product_catalog/`:

```text
lib/src/modules/product_catalog/
├── view/product_catalog_menu_screen.dart # Menú del catálogo de productos
├── units_and_scales/                     # Pantalla combinada con pestañas
│   └── units_and_scales_screen.dart      # Unidades + Escalas de Medida
├── product_list/                         # Listado maestro de productos (Global)
│   ├── cubit/                            # ReadProductCubit, WriteProductCubit
│   ├── dialogs/                          # CreateProductDialog, FormSection
│   └── view/product_list_screen.dart     # Pantalla maestra de productos
├── product_category/                     # Categorías y familias de productos
│   ├── dialogs/                          # CreateCategoryDialog
│   └── view/product_category_screen.dart # Gestión de categorías
├── units/                                # Unidades de medida individuales
│   ├── cubit/                            # ReadUnitCubit, WriteUnitCubit
│   ├── dialog/                           # CreateUnitDialog
│   ├── panels/                           # UnitsPanel (UI reutilizable)
│   └── units_screen.dart                 # Gestión de unidades de medida
└── unit_scales/                          # Escalas y plantillas de conversión
    ├── cubit/                            # ReadUnitScalesCubit, WriteUnitScaleCubit
    ├── dialogs/                          # CreateUnitScaleDialog
    ├── panels/                           # UnitScalesPanel (UI reutilizable)
    └── unit_scales_screen.dart           # Pantalla de gestión de escalas
```

---

## 2. Detalle de Submódulos Clave

### 2.1. Listado Maestro de Productos (`product_list`)
- **Propósito:** Creación, edición, consulta y archivo de productos a nivel global (independiente de sucursal).
- **Vistas:**
  - `ProductListScreen`: Tabla interactiva con búsqueda por texto, código de barras, SKU y código alternativo (`altCode`).
- **Cubits:**
  - `ReadProductCubit`: Consulta de productos con paginación, filtros de categoría y búsqueda rápida. Solo carga productos y unidades; las categorías viven en su propio cubit global.
  - `WriteProductCubit`: Creación (`createProduct`) y actualización (`updateProduct`) de productos.
- **Diálogos Clave:**
  - `showCreateProductDialog`: Modal reutilizable para alta y edición de producto.
  - Campos soportados: Nombre, Código de barras, `altCode` (Código alternativo), Marca, Categoría, Unidad de medida base, Precio de venta sugerido y subida/selección de imagen.
  - La categoría se elige con `ProductCategorySelectorField` (`lib/widgets/dialogs/selectors/product_category_selector_field.dart`), que abre el selector modal y permite crear una categoría sin salir del formulario.
- **Factoría de Integración con Sucursales:**
  - Utiliza `productInBranchFromProduct` y la extensión `ProductInDbInBranchUpdateX` en `lib/src/tools/factories/product_in_branch_factory.dart` para reflejar cambios inmediatamente en inventarios de sucursal sin duplicar llamadas.

### 2.2. Categorías de Productos (`product_category`)
- **Propósito:** Estructuración jerárquica de productos para facilitar búsquedas, reportes agrupados y filtrado en el POS.
- **Vistas:** `ProductCategoryScreen` (llama `ensureLoaded()` al montar).
- **Cubits globales:** `ReadProductCategoryCubit` y `WriteProductCategoryCubit` viven en `lib/src/cubits/product_category_cubit/`, se registran en `getIt` y se exponen desde `GlobalCubitProvider` (no hay providers locales en la pantalla).
- **Repositorio reactivo:** `ProductCategoriesRepository` usa `ReactiveRepository<ProductCategoryInDb>` y ya no mantiene caché ni búsqueda local. `createProductCategory`, `updateProductCategoryById` y `deleteProductCategoryById` notifican `eventStream`; el read cubit mantiene la lista ordenada A-Z y emite `HighlightedProductCategory` para resaltar creados/actualizados en la tabla sin volver a consultar.
- **Selector modal:** `showProductCategorySelectionDialog` (`lib/widgets/dialogs/selectors/product_category_selection_dialog.dart`) filtra localmente por nombre, ofrece "Sin categoría" y el botón "Crear Categoría de Producto" (crea y selecciona automáticamente). Se usa desde `ProductCategorySelectorField` en los formularios de alta/edición de producto.
- **Acciones:**
  - Creación, actualización y eliminación de categorías.
  - Asignación de iconos o colores identificativos.

### 2.3. Unidades de Medida (`units`)
- **Propósito:** Control de unidades físicas (unidad, caja, fardo, kg, litro, metro) y definición de factores de conversión individuales.
- **Vistas:** `UnitsPanel` (UI reutilizable) y `UnitsScreen` (wrapper individual).
- **Cubits:** `ReadUnitCubit`, `WriteUnitCubit`.
- **Búsqueda y visualización:** `UnitsPanel` incluye buscador local, tarjetas con iconografía, estado vacío y skeleton loader.
- **Integración:**
  - Trabaja estrechamente con `UnitConversionTool` (`lib/src/tools/unit_conversion_tool.dart`) para calcular equivalencias al ingresar compras por caja y vender al por menor por unidad.

### 2.4. Escalas de Unidades de Medida (`unit_scales`)
- **Propósito:** Plantillas reutilizables de conversión para productos que se comercializan bajo diferentes unidades y múltiplos. El `scaleType` de la escala define la fracción mínima: `weight`/`volume`/`length` usan cuartos, `fractionPack` usa media/cuarto de empaque y `pack` usa la unidad. Evita reconfigurar manualmente las unidades extras y factores producto por producto.
- **Vistas:** `UnitScalesPanel` (UI reutilizable) y `UnitScalesScreen` (wrapper individual). Diseño responsivo con chips de equivalencias, badges de detalle y mayoreo.
- **Cubits:**
  - `ReadUnitScalesCubit`: Carga, filtrado local en tiempo real y refresco de escalas.
  - `WriteUnitScaleCubit`: Creación (`createNewUnitScale`), edición (`updateUnitScale`) y eliminación (`deleteUnitScale`).
- **Diálogo Interactivo:**
  - `showCreateOrEditUnitScaleDialog` (`CreateUnitScaleDialog`): Modal con validación de formularios, configuración de unidad base, adición dinámica de unidades adicionales (`ExtraUnit`) con factor entero multiplicador y selectores de unidad por defecto y mayorista sugeridas.
- **Sistema de Presets Automáticos:**
  - Las escalas por defecto viven en el backend (`create_default_unit_scales.py`) y se consumen vía `UnitScalePresetSelectorDialog`; el frontend no mantiene una lista estándar duplicada. Las escalas personalizadas creadas por el usuario también aparecen en el selector.
  - Integrado mediante el botón **"Usar Preset"** en los diálogos de alta de producto (`create_product_dialog.dart`, `create_product_with_data_dialog.dart`) y en el editor modal `extra_units_editor_dialog.dart` (C7: el preset debe actualizar también la unidad base).
  - El editor de escalas incluye `scaleType` y un generador para `fractionPack`/`pack` (“Caja x30” → media caja/caja).
- **Fijación de Precios y Costos Bidireccionales:**
  - `ProductPriceEditorScreen` / `product_price_editor_dialog.dart`: Sincronización instantánea entre el precio base (ej. 1/4 Libra) y el precio comercial (ej. Libra), preselección automática de la unidad preferida (`defaultUnitIndex`) y visualización dinámica de los costos (Promedio, Última Compra, Máximo y Sugerido) para la unidad seleccionada. La tabla de costos muestra primero la fila base y después la unidad seleccionada. La edición se apoya en componentes compartidos (`PriceLevelSyncController`, `PriceLevelsSection`, `PriceUnitSelector`, `SuggestedPriceCard`) reutilizados por el editor de inventario de la edición `lite`.
- **Documentación Completa:** Ver [Guía Maestra de Unidades de Medida y Conversiones](./unit_scales.md).

### 2.5. Pantalla Combinada de Unidades y Escalas (`units_and_scales`)
- **Propósito:** Centralizar la gestión de unidades y escalas en una sola entrada del menú, mejorando la experiencia de navegación.
- **Vista:** `UnitsAndScalesScreen` (`lib/src/modules/product_catalog/units_and_scales/units_and_scales_screen.dart`).
- **Pestañas:** `Unidades` (usa `UnitsPanel`) y `Escalas` (usa `UnitScalesPanel`).
- **Cubits:** Provee los cuatro cubits (`ReadUnitCubit`, `WriteUnitCubit`, `ReadUnitScalesCubit`, `WriteUnitScaleCubit`).
- **Ubicación en Lite:** La entrada de menú y la ruta viven dentro de **Inventario** (`/inventory/units-and-scales`); el catálogo de productos ya no muestra esta opción.
- **Compatibilidad:** Las rutas heredadas `units`, `unit-scales` y `/product-catalog/units-and-scales` redirigen a esta pantalla con la pestaña correspondiente.

---

### 2.6. Seguimiento de Vencimiento/Lote y UID

- **Flags de producto:** `trackExpirationAndBatchInInvoice` y `trackUniqueIdInSale` (ambos `false` por defecto) se editan en el alta/edición solo para productos **inventariables** (`ProductType.item`). Servicios y no inventariables no muestran los switches y, al convertirlos, se resetean a `false`.
- **Modo `some`:** habilita los switches por producto. **Modo `all`:** aplica a todos los productos inventariables, aunque no tengan el flag; no incluye servicios ni no inventariables.
- **Advertencia UID:** se muestra debajo del switch. El UID solo aplica a la **unidad base**; no se recomienda para productos por peso, volumen, caja o fracción. No hay bloqueo automático por escala: el administrador decide.
- **Relación con escalas:** un producto con unidades extra puede seguir usando UID si se captura por unidad base; la venta debe forzar `selectedUnitIndex == 0` y `conversionFactor == 1` cuando el UID tiene valor.
- **Alta en `lite`:** los switches también se muestran en “Nuevo Producto con Datos” (`lib/widgets/dialogs/create_product_with_data_dialog.dart`) para productos inventariables.
- **Documentación transversal:** ver [`commercial.md`](./commercial.md#28-seguimiento-de-vencimientolote-y-uid-transversal) y [`settings.md`](./settings.md).

## 3. Repositorios y Fuentes de Datos Involucrados

| Submódulo | DataSource | Repositorio |
| :--- | :--- | :--- |
| Productos | `ProductsDataSource` | `ProductsRepository` |
| Categorías | `ProductCategoriesDataSource` | `ProductCategoriesRepository` |
| Unidades | `UnitsDataSource` | `UnitsRepository` |
| Escalas de Unidades | `UnitScalesDataSource` | `UnitScalesRepository` |

> `ProductCategoriesRepository` es reactivo (`ReactiveRepository<ProductCategoryInDb>`): no guarda caché y expone `eventStream` para que los cubits de lectura se actualicen tras crear, actualizar o eliminar.

---

## 4. Rutas en `app_router.dart`

- `/product-catalog`: Menú principal del catálogo (`ProductCatalogMenuScreen`).
- `/product-catalog/product-list`: Listado global de productos (`ProductListScreen`).
- `/product-catalog/product-category`: Catálogo de categorías (`ProductCategoryScreen`).
- `/inventory/units-and-scales`: Pantalla combinada de unidades y escalas (`UnitsAndScalesScreen`). Acepta `?tab=units|scales`. En Lite es la ubicación principal.
- `/product-catalog/units-and-scales`: Ruta heredada; redirige a `/inventory/units-and-scales` conservando el parámetro `tab`.
- `/product-catalog/units`: Ruta heredada; redirige a `/inventory/units-and-scales?tab=units`.
- `/product-catalog/unit-scales`: Ruta heredada; redirige a `/inventory/units-and-scales?tab=scales`.
