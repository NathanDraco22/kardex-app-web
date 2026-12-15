import 'package:kardex_business/src/domain/models/app_setting/fiscal_settings.dart';
import 'package:kardex_business/src/domain/models/common/fiscal_models.dart';

/// Tipo de plantilla de factura a renderizar (A4 PDF o ticket térmico).
enum InvoiceTemplateKind {
  standard,
  hondurasSar,
  elSalvadorDteFactura,
  elSalvadorDteCcf,
}

/// Decisión inmutable sobre qué plantilla y requisitos visuales aplican a una factura.
class InvoiceTemplateDecision {
  final InvoiceTemplateKind kind;
  final FiscalRegime regime;
  final bool requiresCaiBlock;
  final bool requiresAmountInWords;
  final bool requiresQrCode;
  final bool requiresJsonAttachment;

  const InvoiceTemplateDecision({
    required this.kind,
    required this.regime,
    this.requiresCaiBlock = false,
    this.requiresAmountInWords = false,
    this.requiresQrCode = false,
    this.requiresJsonAttachment = false,
  });

  static const InvoiceTemplateDecision standard = InvoiceTemplateDecision(
    kind: InvoiceTemplateKind.standard,
    regime: FiscalRegime.none,
  );
}

/// Política de decisiones derivadas de la configuración fiscal global.
class FiscalPolicy {
  final FiscalSettings settings;

  const FiscalPolicy([this.settings = FiscalSettings.defaults]);

  bool get isFiscalEnabled =>
      settings.enabled && settings.regime != FiscalRegime.none;

  FiscalCountry get country => settings.country;

  FiscalRegime get regime => settings.regime;

  bool get pricesIncludeTax => settings.pricesIncludeTax;

  bool get allowsRoundUpInvoiceTotals => !isFiscalEnabled;

  bool get allowsMixedPayments => !isFiscalEnabled;

  bool get allowsDevolutions => !isFiscalEnabled;

  String? get lockedCurrencyCode =>
      (isFiscalEnabled && regime == FiscalRegime.hondurasSar) ? 'HNL' : null;

  bool get allowsCurrencyChange => lockedCurrencyCode == null;
}

/// Resuelve la plantilla de factura correspondiente según los metadatos fiscales
/// del documento o, en vista previa, según la configuración fiscal vigente.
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

  InvoiceTemplateDecision _decisionForRegime(
    FiscalRegime regime, {
    String documentType = '',
  }) {
    switch (regime) {
      case FiscalRegime.none:
        return InvoiceTemplateDecision.standard;
      case FiscalRegime.hondurasSar:
        return const InvoiceTemplateDecision(
          kind: InvoiceTemplateKind.hondurasSar,
          regime: FiscalRegime.hondurasSar,
          requiresCaiBlock: true,
          requiresAmountInWords: true,
        );
      case FiscalRegime.elSalvadorDte:
        if (documentType == '03') {
          return const InvoiceTemplateDecision(
            kind: InvoiceTemplateKind.elSalvadorDteCcf,
            regime: FiscalRegime.elSalvadorDte,
            requiresQrCode: true,
            requiresJsonAttachment: true,
          );
        }
        return const InvoiceTemplateDecision(
          kind: InvoiceTemplateKind.elSalvadorDteFactura,
          regime: FiscalRegime.elSalvadorDte,
          requiresQrCode: true,
          requiresJsonAttachment: true,
        );
    }
  }
}
