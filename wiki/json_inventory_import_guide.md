# Guía de Importación y Exportación de Inventario Completo (JSON)

Este documento describe el formato JSON (`schemaVersion: 1`) utilizado para **importar** y **exportar** inventario completo por sucursal en Kardex App, incluyendo productos simples, productos padre con variantes, imágenes (URL), unidades adicionales y precios 1..6.

---

## 1. Reglas clave del formato

1. **Precios y costos en centavos (`int`):** todos los montos (`cost`, `prices.salePrice`, `salePrice2..salePrice6`) son enteros en centavos.
   - Ejemplo: `1500` = `15.00`, `2599` = `25.99`.
2. **Siempre crea productos nuevos:** la importación JSON crea registros nuevos en la sucursal activa (no actualiza productos existentes). Si necesitas un respaldo editable, usa **Exportar Inventario (JSON)**.
3. **Productos simples vs. productos padre con variantes:**
   - **Simple (`isVariantParent: false`):** define `stock`, `cost` y `prices` directamente en el producto. `variantAxes` y `variants` deben ir vacíos (`[]`).
   - **Padre con variantes (`isVariantParent: true`):** solo puede ser `productType: "item"`. Define `variantAxes` (1 o 2 ejes, ej. `["Talla", "Color"]`) y la lista `variants` (entre 1 y 200 hijos). Cada variante define su propio `variantAttributes`, `stock`, `cost`, `prices` y `image` opcional (si se omite, hereda la imagen del padre).
4. **Imágenes:** se guardan como URLs en el campo `image` (cadena vacía `""` si no tiene imagen).

---

## 2. Campos del documento raíz

| Campo | Tipo | Obligatorio | Descripción |
| :--- | :--- | :---: | :--- |
| `schemaVersion` | `int` | Sí | Debe ser `1`. |
| `exportedAt` | `int` | No | Timestamp Unix en milisegundos (`0` por defecto). |
| `branchId` | `string` | No | Sucursal de origen (informativo al exportar; al importar se usa la sucursal activa). |
| `products` | `array` | Sí | Lista no vacía de productos (`JsonInventoryProduct`). |

---

## 3. Campos de cada producto (`products[]`)

| Campo | Tipo | Default | Descripción |
| :--- | :--- | :--- | :--- |
| `name` | `string` | *(obligatorio)* | Nombre del producto (no vacío). |
| `name2` | `string` | `""` | Nombre alternativo / descripción corta. |
| `code` | `string` | `""` | Código principal (si se omite en importación, el sistema puede autogenerarlo). |
| `altCode` | `string` | `""` | Código alternativo. |
| `brandName` | `string` | `""` | Marca. |
| `categoryName` | `string` | `""` | Categoría. |
| `unitName` | `string` | `"Unidad"` | Nombre de unidad base. |
| `productType` | `string` | `"item"` | `"item"`, `"service"` o `"nonInventory"`. |
| `image` | `string` | `""` | URL de la imagen. |
| `tags` | `string[]` | `[]` | Etiquetas de búsqueda. |
| `hasIva` | `bool` | `true` | Si grava impuesto. |
| `customTaxRate` | `float \| null` | `null` | Tasa personalizada (`0..100`) o `null`. |
| `isActive` | `bool` | `true` | Si el producto está activo. |
| `extraUnits` | `array` | `[]` | Lista de unidades adicionales (`{unitName, conversionFactor, unitIndex, isActive}`). |
| `defaultUnitIndex` | `int` | `0` | Índice de unidad por defecto. |
| `wholesaleUnitIndex` | `int` | `0` | Índice de unidad mayoreo. |
| `priceUnitFactor` | `int` | `1` | Factor de precio por unidad (`>= 1`). |
| `showBasicUnit` | `bool` | `true` | Mostrar unidad básica. |
| `isVariantParent` | `bool` | `false` | `true` para producto padre con variantes. |
| `variantAxes` | `string[]` | `[]` | 1 o 2 nombres de eje (ej. `["Talla", "Color"]`). |
| `variants` | `array` | `[]` | Lista de variantes hijas (`JsonInventoryVariant`). |
| `stock` | `int` | `0` | Stock inicial en la sucursal (solo simples). |
| `cost` | `int` | `0` | Costo unitario en centavos (solo simples). |
| `prices` | `object` | `{}` | `{salePrice, salePrice2, salePrice3, salePrice4, salePrice5, salePrice6}` en centavos. |

---

## 4. Campos de cada variante (`products[].variants[]`)

| Campo | Tipo | Default | Descripción |
| :--- | :--- | :--- | :--- |
| `variantAttributes` | `object` | *(obligatorio)* | Mapa exacto de los ejes del padre (ej. `{"Talla": "S", "Color": "Negro"}`). |
| `code` | `string` | `""` | Código de la variante (si va vacío se autogenera). |
| `altCode` | `string` | `""` | Código alternativo. |
| `image` | `string` | `""` | URL propia; si va vacío hereda `image` del padre. |
| `isActive` | `bool` | `true` | Si la variante está activa. |
| `stock` | `int` | `0` | Stock inicial en la sucursal. |
| `cost` | `int` | `0` | Costo unitario en centavos. |
| `prices` | `object` | `{}` | `{salePrice, salePrice2..salePrice6}` en centavos. |

---

## 5. JSON de muestra completo

```json
{
  "schemaVersion": 1,
  "exportedAt": 1735689600000,
  "branchId": "",
  "products": [
    {
      "name": "Gorra Clásica",
      "name2": "Gorra deportiva de algodón",
      "code": "GOR-001",
      "altCode": "",
      "brandName": "KardexWear",
      "categoryName": "Accesorios",
      "unitName": "Unidad",
      "productType": "item",
      "image": "https://ejemplo.com/gorra.jpg",
      "tags": ["accesorios", "gorra"],
      "hasIva": true,
      "isActive": true,
      "isVariantParent": false,
      "extraUnits": [],
      "stock": 25,
      "cost": 1500,
      "prices": {
        "salePrice": 2500,
        "salePrice2": 2300,
        "salePrice3": 0,
        "salePrice4": 0,
        "salePrice5": 0,
        "salePrice6": 0
      }
    },
    {
      "name": "Camiseta Básica",
      "name2": "Camiseta de algodón",
      "code": "CAM-001",
      "altCode": "",
      "brandName": "KardexWear",
      "categoryName": "Ropa",
      "unitName": "Unidad",
      "productType": "item",
      "image": "https://ejemplo.com/camiseta.jpg",
      "tags": ["ropa", "camiseta"],
      "hasIva": true,
      "isActive": true,
      "isVariantParent": true,
      "variantAxes": ["Talla", "Color"],
      "extraUnits": [],
      "variants": [
        {
          "code": "CAM-001-S-NEG",
          "altCode": "",
          "variantAttributes": { "Talla": "S", "Color": "Negro" },
          "image": "",
          "isActive": true,
          "stock": 10,
          "cost": 2000,
          "prices": {
            "salePrice": 3500,
            "salePrice2": 3200,
            "salePrice3": 0,
            "salePrice4": 0,
            "salePrice5": 0,
            "salePrice6": 0
          }
        },
        {
          "code": "CAM-001-M-BLA",
          "altCode": "",
          "variantAttributes": { "Talla": "M", "Color": "Blanco" },
          "image": "https://ejemplo.com/camiseta-blanca.jpg",
          "isActive": true,
          "stock": 15,
          "cost": 2000,
          "prices": {
            "salePrice": 3500,
            "salePrice2": 3200,
            "salePrice3": 0,
            "salePrice4": 0,
            "salePrice5": 0,
            "salePrice6": 0
          }
        }
      ]
    }
  ]
}
```
