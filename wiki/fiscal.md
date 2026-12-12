# Capa Fiscal (Fase 0) — Contratos, Políticas y Plantillas

Base arquitectónica transversal en `kardex_business` y `lib/` para soportar facturación fiscal multi-país (**Honduras SAR** y **El Salvador DTE**) manteniendo compatibilidad total con documentos y configuraciones legacy.

> [!NOTE]
> La capa de modelos, configuración y decisiones fiscales vive en `packages/kardex_business`, que es **Dart puro (sin dependencia de Flutter)**. Las factorías y plantillas concretas de PDF A4 y ticket térmico viven en `lib/src/tools/`.

---

## 1. Resumen de la arquitectura (Fase 0)

| Capa | Responsabilidad | Ubicación |
| :--- | :--- | :--- |
| **Modelos y contratos** | Enums fiscales, `FiscalTaxBreakdown`, `InvoiceFiscalData`, `FiscalSettings`, `fiscalProps` | `packages/kardex_business/lib/src/domain/models/` |
| **Políticas (`Policy Object`)** | `FiscalPolicy`, `FiscalInvoiceTemplatePolicy`, integración en `AppSettingsPolicy` | `packages/kardex_business/lib/src/core/policies/fiscal/` |
| **Plantillas PDF A4** | `InvoicePdfTemplateFactory`, `StandardInvoicePdfTemplate`, fachada `SingleInvoiceTemplate` | `lib/src/tools/exports/pdf/templates/invoices/` |
| **Plantillas Ticket térmico** | `InvoiceTicketTemplateFactory`, `generateStandardInvoiceTicketPdf`, fachada `invoice_printer.dart` | `lib/src/tools/printers/invoice_templates/` |
| **Pruebas Fase 0** | Retrocompatibilidad, políticas, round-trip JSON y factorías | `test/fiscal_phase0_test.dart` |

---

## 2. Modelos y contratos (`kardex_business`)

### 2.1 Enums fiscales (`fiscal_models.dart`)

Definidos en `packages/kardex_business/lib/src/domain/models/common/fiscal_models.dart`:

- `FiscalCountry`: `none('NONE')`, `hn('HN')`, `sv('SV')`.
- `FiscalRegime`: `none('none')`, `hondurasSar('hondurasSar')`, `elSalvadorDte('elSalvadorDte')`.
- `FiscalStatus`: `notApplicable('notApplicable')`, `issued('issued')`, `pendingContingency('pendingContingency')`, `rejected('rejected')`, `invalidated('invalidated')`.
- `ProductTaxCategory`: `taxed('taxed')`, `exempt('exempt')`, `nonSubject('nonSubject')`, `zeroRate('zeroRate')`. **No incluye `exonerated`** porque la exoneración corresponde a la línea de venta / cliente, no al catálogo del producto.
- `TaxCategory`: `taxed('taxed')`, `exempt('exempt')`, `exonerated('exonerated')`, `nonSubject('nonSubject')`, `zeroRate('zeroRate')` (usada en `SaleItem`).

```dart
/// Categoría tributaria de un producto en el catálogo.
enum ProductTaxCategory {
  taxed('taxed'),
  exempt('exempt'),
  nonSubject('nonSubject'),
  zeroRate('zeroRate');

  const ProductTaxCategory(this.apiValue);

  final String apiValue;

  static ProductTaxCategory tryFromApi(String? value) {
    if (value == null) return ProductTaxCategory.taxed;
    for (final item in ProductTaxCategory.values) {
      if (item.apiValue == value) return item;
    }
    return ProductTaxCategory.taxed;
  }
}
```

> `ProductTaxCategory.tryFromApi` hace fallback seguro a `ProductTaxCategory.taxed` ante valores nulos, desconocidos o `'exonerated'`.

### 2.2 Configuración fiscal (`FiscalSettings` y `UpdateFiscalSettings`)

Definidos en `packages/kardex_business/lib/src/domain/models/app_setting/fiscal_settings.dart` e integrados en `AppSettingModel.fiscal`:

```dart
class FiscalSettings {
  static const FiscalSettings defaults = FiscalSettings();

  final bool enabled;
  final FiscalCountry country;
  final FiscalRegime regime;
  final bool pricesIncludeTax;
  final Map<String, dynamic> props;

  const FiscalSettings({
    this.enabled = false,
    this.country = FiscalCountry.none,
    this.regime = FiscalRegime.none,
    this.pricesIncludeTax = true,
    this.props = const {},
  });
```

`UpdateFiscalSettings` serializa únicamente los campos no nulos para actualizaciones parciales (`PATCH`). Si `AppSettingModel.fromJson` recibe un JSON legacy sin la clave `fiscal`, asume `FiscalSettings.defaults` (`enabled: false`, `country: FiscalCountry.none`, `regime: FiscalRegime.none`, `pricesIncludeTax: true`).

### 2.3 Metadatos de factura (`InvoiceFiscalData`) y desglose de impuestos

Definidos en `packages/kardex_business/lib/src/domain/models/common/fiscal_models.dart`:

- `FiscalTaxLine`: `rate`, `baseAmount`, `taxAmount` (montos en centavos).
- `FiscalTaxBreakdown`: `taxLines`, `exemptAmount`, `exoneratedAmount`, `nonSubjectAmount`, `zeroRateAmount`, `totalTax`, `withheldTax`, `perceivedTax`.
- `InvoiceFiscalData`: adjunto opcionalmente en `BaseInvoice.fiscalData` / `InvoiceInDb.fiscalData` (`null` en facturas legacy y omitido en `toJson()` cuando es `null`).

```dart
/// Metadatos fiscales adjuntos a una factura.
class InvoiceFiscalData {
  final String country;
  final String regime;
  final String documentType;
  final FiscalStatus fiscalStatus;
  final String fiscalNumber;
  final String? currencyCode;
  final double? exchangeRateAtIssue;
  final FiscalTaxBreakdown taxBreakdown;
  final Map<String, dynamic> props;

  const InvoiceFiscalData({
    this.country = 'NONE',
    this.regime = 'none',
    this.documentType = '',
    this.fiscalStatus = FiscalStatus.notApplicable,
    this.fiscalNumber = '',
    this.currencyCode,
    this.exchangeRateAtIssue,
    this.taxBreakdown = FiscalTaxBreakdown.empty,
    this.props = const {},
  });
```

### 2.4 Extensión `fiscalProps` y campos tributarios en modelos existentes

Para mantener retrocompatibilidad sin romper payloads existentes, los modelos base incorporan `fiscalProps` (`Map<String, dynamic> = const {}`), que **se omite en `toJson()` cuando está vacío**:

| Modelo | Archivo (`packages/kardex_business/lib/src/domain/models/`) | Campos añadidos |
| :--- | :--- | :--- |
| `BaseProduct` / `ProductInDb` / `UpdateProduct` | `product/product_model.dart` | `taxCategory` (`ProductTaxCategory`), `customTaxRate` (`double?`), `fiscalProps` |
| `SaleItem` | `common/sale_item_model.dart` | `taxCategory` (`TaxCategory`), `taxRate` (`double`), `fiscalProps` |
| `BaseClient` / `ClientInDb` / `UpdateClient` | `client/client_model.dart` | `fiscalProps` |
| `ClientInfo` | `common/client_info.dart` | `fiscalProps` |
| `BaseInvoice` / `InvoiceInDb` | `invoice/invoice_model.dart` | `fiscalData` (`InvoiceFiscalData?`) |

---

## 3. Políticas (`FiscalPolicy` y `FiscalInvoiceTemplatePolicy`)

Ubicación: `packages/kardex_business/lib/src/core/policies/fiscal/fiscal_policy.dart`.

### 3.1 `FiscalPolicy` y bloqueo de `roundUpInvoiceTotals`

```dart
class FiscalPolicy {
  final FiscalSettings settings;

  const FiscalPolicy([this.settings = FiscalSettings.defaults]);

  bool get isFiscalEnabled =>
      settings.enabled && settings.regime != FiscalRegime.none;

  FiscalCountry get country => settings.country;

  FiscalRegime get regime => settings.regime;

  bool get pricesIncludeTax => settings.pricesIncludeTax;

  bool get allowsRoundUpInvoiceTotals => !isFiscalEnabled;
}
```

`AppSettingsPolicy` (`packages/kardex_business/lib/src/core/policies/app_settings/app_settings_policy.dart`) expone `fiscal`, `fiscalPolicy` y `useFiscal` (`fiscalPolicy.isFiscalEnabled`), y bloquea el redondeo de totales cuando el modo fiscal está activo:

```dart
  bool get roundUpInvoiceTotals =>
      useFiscal ? false : settings.roundUpInvoiceTotals;
```

Este bloqueo desactiva únicamente el **modo legado** de redondeo a unidades enteras. La normalización normal de `InvoiceTotalsPolicy` sigue ejecutándose en micro-centavos para que líneas y cabecera cuadren; el IVA se calcula después en la capa fiscal. Ver [`invoice_totals_policy.md`](./invoice_totals_policy.md).

### 3.2 `FiscalInvoiceTemplatePolicy` y regla histórica

```dart
class FiscalInvoiceTemplatePolicy {
  final FiscalPolicy fiscalPolicy;

  const FiscalInvoiceTemplatePolicy(this.fiscalPolicy);

  InvoiceTemplateDecision resolve(
    InvoiceFiscalData? invoiceFiscalData, {
    bool isPreview = false,
  }) {
    if (invoiceFiscalData != null) {
      final docRegime = FiscalRegime.tryFromApi(invoiceFiscalData.regime);
      if (docRegime != null && docRegime != FiscalRegime.none) {
        return _decisionForRegime(
          docRegime,
          documentType: invoiceFiscalData.documentType,
        );
      }
      return InvoiceTemplateDecision.standard;
    }

    if (!isPreview || !fiscalPolicy.isFiscalEnabled) {
      return InvoiceTemplateDecision.standard;
    }

    return _decisionForRegime(fiscalPolicy.regime);
  }
```

Reglas de resolución de `InvoiceTemplateDecision`:

1. **Facturas históricas (`invoiceFiscalData == null`)**: siempre usan `InvoiceTemplateKind.standard` cuando `isPreview == false`, incluso si el negocio tiene un régimen fiscal activo.
2. **Facturas emitidas con régimen (`invoiceFiscalData != null`)**: siempre respetan su `invoiceFiscalData.regime` original (por ejemplo, una factura emitida bajo `hondurasSar` reimpresa cuando el sistema opera en `elSalvadorDte` sigue usando `hondurasSar`).
3. **El Salvador DTE (`elSalvadorDte`)**: `documentType == '03'` resuelve `InvoiceTemplateKind.elSalvadorDteCcf`; cualquier otro tipo resuelve `InvoiceTemplateKind.elSalvadorDteFactura`. Ambos marcan `requiresQrCode: true` y `requiresJsonAttachment: true`.
4. **Honduras SAR (`hondurasSar`)**: resuelve `InvoiceTemplateKind.hondurasSar` con `requiresCaiBlock: true` y `requiresAmountInWords: true`.
5. **Vista previa (`isPreview: true`)**: si no hay `invoiceFiscalData` y `fiscalPolicy.isFiscalEnabled` es `true`, resuelve según `fiscalPolicy.regime`.

---

## 4. Estructura de templates de factura

### 4.1 PDF A4 (`lib/src/tools/exports/pdf/templates/`)

- `invoices/invoice_pdf_template_factory.dart`: `InvoicePdfTemplateFactory.create(...)` consulta `FiscalInvoiceTemplatePolicy` y selecciona el `PdfTemplate`. En Fase 0 retorna `StandardInvoicePdfTemplate` para todos los casos (con `// TODO(Fase 1)` y `// TODO(Fase 2)` para las plantillas específicas).
- `invoices/standard_invoice_pdf_template.dart`: `StandardInvoicePdfTemplate` (implementación estándar A4).
- `single_invoice_template.dart`: `SingleInvoiceTemplate` actúa como fachada compatible con los llamadores actuales, delegando `buildDocument()` en `InvoicePdfTemplateFactory.create(...)`.

### 4.2 Ticket térmico (`lib/src/tools/printers/`)

- `invoice_templates/invoice_ticket_template_factory.dart`: `InvoiceTicketTemplateFactory.generate(...)` consulta `FiscalInvoiceTemplatePolicy` y genera los bytes `Uint8List` del ticket. En Fase 0 delega en `generateStandardInvoiceTicketPdf` (con `// TODO(Fase 1)` y `// TODO(Fase 2)`).
- `invoice_templates/standard_invoice_ticket_template.dart`: contiene `generateStandardInvoiceTicketPdf`.
- `invoice_printer.dart`: actúa como fachada (`printInvoice`, `shareInvoice`, `generateTicketPdfFromInvoice`) delegando en `InvoiceTicketTemplateFactory.generate(...)`.

---

## 5. Sincronización `main` ↔ `lite`

> [!IMPORTANT]
> La Fase 0 se implementa en `main` y se sincronizará hacia `lite` al cierre de cada fase.

Consideración específica para `lite`:

- **`ProductInventoryEditorScreen`** (`lib/widgets/dialogs/product_inventory_editor_dialog.dart`, exclusivo de `lite`): cuando en fases posteriores se habilite la edición tributaria de productos en UI, deberá contemplar `taxCategory` y `customTaxRate` en su flujo de lectura y guardado para no perder ni sobrescribir la configuración tributaria del producto.

---

## 6. Pruebas y estado por fases

### 6.1 Pruebas unitarias (`test/fiscal_phase0_test.dart`)

Cubre:
- Defaults y deserialización legacy de `AppSettingModel.fromJson` sin `fiscal`.
- Retrocompatibilidad `fromJson` de `SaleItem`, `InvoiceInDb`, `ClientInfo`, `ClientInDb` y `ProductInDb` sin campos fiscales.
- Fallback seguro de `ProductTaxCategory.tryFromApi` (`'exonerated'`, `null`, desconocidos → `taxed`).
- `AppSettingsPolicy.useFiscal` y bloqueo de `roundUpInvoiceTotals` a `false`.
- `FiscalInvoiceTemplatePolicy.resolve` (regla histórica, reimpresión cross-régimen, `documentType == '03'` vs `'01'`, `isPreview`).
- `InvoicePdfTemplateFactory.create` y `InvoiceTicketTemplateFactory.generate`.
- Round-trip `toJson`/`fromJson` de `FiscalTaxBreakdown`, `InvoiceFiscalData`, `FiscalSettings`, `UpdateFiscalSettings` y omisión de `fiscalProps` vacío / `fiscalData` nulo.

### 6.2 Estado por fases

| Fase | Alcance | Estado |
| :--- | :--- | :--- |
| **Fase 0** | Contratos en `kardex_business`, `FiscalPolicy`, `FiscalInvoiceTemplatePolicy`, factorías PDF/ticket y pruebas base | **Completada** |
| **Fase 1A** | Régimen **Honduras SAR (Autoimpresor / CAI)** para Factura `01`: `HondurasSarModels`, `HondurasSarTaxPolicy`, `HondurasSarValidationPolicy`, `AmountToWordsEsHn`, `HondurasSarInvoicePdfTemplate`, `generateHondurasSarInvoiceTicketPdf`, `HondurasSarBuyerDialog`, `ProductFiscalFields`, `FiscalSettingsDialog` y `HondurasCaiAuthorizationsDialog`. Ver [documentación de Fase 1A](../../NUEVAS_FEATURES/facturacion_electronica/implementation_doc/01_fase1a_honduras_sar.md). | **Completada** (`37 passed`) |
| **Fase 1B** | Nota de Crédito (`06`) Honduras SAR para devoluciones y ajustes por monto: `BaseCreditNote.fiscalData`, captura editable de RTN del adquirente en `CreateCreditNoteDialog`, impresión PDF/Ticket desde `CreditNotesScreen`, `HondurasSarCreditNotePdfTemplate` y `generateHondurasSarCreditNoteTicketPdf`. Ver [documentación de Fase 1B](../../NUEVAS_FEATURES/facturacion_electronica/implementation_doc/02_fase1b_honduras_nc.md). | **Completada** (`44 passed`) |
| **Fase 2** | Régimen El Salvador DTE (`ElSalvadorDteInvoicePdfTemplate`, `generateElSalvadorDteInvoiceTicketPdf`, QR y JSON DTE) | Pendiente |
