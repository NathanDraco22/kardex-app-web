import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_business/kardex_business.dart';

void main() {
  group('defaults conservadores', () {
    test('settings nulos producen el modulo apagado', () {
      final policy = PurchaseEntryFeaturePolicy();

      expect(policy.isEnabled, isFalse);
      expect(policy.allowsBonus, isFalse);
      expect(policy.allowsInvoiceDiscount, isFalse);
      expect(policy.allowsAdditionalDiscount, isFalse);
      expect(policy.allowsSalePriceUpdate, isTrue);
      expect(policy.appliesGlobalDiscountsToCost, isTrue);
      expect(
        policy.moduleDecision().reason,
        purchaseEntriesDisabledReason,
      );
    });

    test('PurchaseEntrySettings.defaults coincide con la policy nula', () {
      const settings = PurchaseEntrySettings.defaults;
      expect(settings.enabled, isFalse);
      expect(settings.useBonus, isFalse);
      expect(settings.useInvoiceDiscount, isFalse);
      expect(settings.useAdditionalDiscount, isFalse);
      expect(settings.useSalePriceUpdate, isTrue);
      expect(settings.applyGlobalDiscountsToCost, isTrue);
    });
  });

  group('moduleDecision', () {
    test('permite cuando enabled=true', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(enabled: true),
      );
      expect(policy.moduleDecision().allowed, isTrue);
      expect(policy.moduleDecision().reason, isNull);
    });

    test('rechaza con razon cuando enabled=false', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(),
      );
      final decision = policy.moduleDecision();
      expect(decision.allowed, isFalse);
      expect(decision.reason, purchaseEntriesDisabledReason);
    });
  });

  group('bonificacion', () {
    test('permite sin bonificacion aunque la bandera este apagada', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(enabled: true),
      );
      expect(policy.bonusDecision(requested: false).allowed, isTrue);
    });

    test('rechaza bonificacion cuando useBonus=false', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(enabled: true),
      );
      final decision = policy.bonusDecision(requested: true);
      expect(decision.allowed, isFalse);
      expect(decision.reason, purchaseEntryBonusNotAllowedReason);
    });

    test('permite bonificacion cuando useBonus=true', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(enabled: true, useBonus: true),
      );
      expect(policy.bonusDecision(requested: true).allowed, isTrue);
    });
  });

  group('descuento de factura', () {
    test('rechaza cuando useInvoiceDiscount=false', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(enabled: true),
      );
      final decision = policy.invoiceDiscountDecision(requested: true);
      expect(decision.allowed, isFalse);
      expect(decision.reason, purchaseEntryInvoiceDiscountNotAllowedReason);
    });

    test('permite cuando useInvoiceDiscount=true', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(enabled: true, useInvoiceDiscount: true),
      );
      expect(policy.invoiceDiscountDecision(requested: true).allowed, isTrue);
    });
  });

  group('descuento adicional', () {
    test('rechaza cuando useAdditionalDiscount=false', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(enabled: true),
      );
      final decision = policy.additionalDiscountDecision(requested: true);
      expect(decision.allowed, isFalse);
      expect(decision.reason, purchaseEntryAdditionalDiscountNotAllowedReason);
    });

    test('permite cuando useAdditionalDiscount=true', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(enabled: true, useAdditionalDiscount: true),
      );
      expect(policy.additionalDiscountDecision(requested: true).allowed, isTrue);
    });
  });

  group('actualizacion de precio de venta', () {
    test('permite por defecto', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(enabled: true),
      );
      expect(policy.salePriceUpdateDecision(requested: true).allowed, isTrue);
    });

    test('rechaza cuando useSalePriceUpdate=false', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(enabled: true, useSalePriceUpdate: false),
      );
      final decision = policy.salePriceUpdateDecision(requested: true);
      expect(decision.allowed, isFalse);
      expect(decision.reason, purchaseEntrySalePriceUpdateNotAllowedReason);
    });
  });

  group('validateLine', () {
    test('prioriza el modulo apagado', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(),
      );
      final decision = policy.validateLine(
        bonusQuantity: 5,
        updatedSalePrice: 12000,
      );
      expect(decision.allowed, isFalse);
      expect(decision.reason, purchaseEntriesDisabledReason);
    });

    test('rechaza bonificacion con modulo activo y bandera apagada', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(enabled: true),
      );
      final decision = policy.validateLine(bonusQuantity: 5);
      expect(decision.allowed, isFalse);
      expect(decision.reason, purchaseEntryBonusNotAllowedReason);
    });

    test('rechaza actualizacion de precio con bandera apagada', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(enabled: true, useSalePriceUpdate: false),
      );
      final decision = policy.validateLine(updatedSalePrice: 12000);
      expect(decision.allowed, isFalse);
      expect(decision.reason, purchaseEntrySalePriceUpdateNotAllowedReason);
    });

    test('precio 0 se trata como sin cambio', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(enabled: true, useSalePriceUpdate: false),
      );
      expect(policy.validateLine(updatedSalePrice: 0).allowed, isTrue);
      expect(policy.validateLine(updatedSalePrice: null).allowed, isTrue);
    });
  });

  group('validateHeader', () {
    test('rechaza descuento de factura no permitido', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(enabled: true),
      );
      final decision = policy.validateHeader(invoiceDiscountPercent: 10);
      expect(decision.allowed, isFalse);
      expect(decision.reason, purchaseEntryInvoiceDiscountNotAllowedReason);
    });

    test('rechaza descuento adicional no permitido', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(
          enabled: true,
          useInvoiceDiscount: true,
        ),
      );
      final decision = policy.validateHeader(additionalDiscountPercent: 5);
      expect(decision.allowed, isFalse);
      expect(decision.reason, purchaseEntryAdditionalDiscountNotAllowedReason);
    });

    test('permite cabecera sin descuentos con modulo activo', () {
      final policy = PurchaseEntryFeaturePolicy(
        const PurchaseEntrySettings(enabled: true),
      );
      expect(policy.validateHeader().allowed, isTrue);
    });
  });

  group('PurchaseEntrySettings - serializacion', () {
    test('fromJson sin purchaseEntries usa defaults', () {
      final model = AppSettingModel.fromJson({});
      expect(model.purchaseEntries, PurchaseEntrySettings.defaults);
    });

    test('fromJson parcial completa banderas faltantes con defaults', () {
      final model = AppSettingModel.fromJson({
        'purchaseEntries': {'enabled': true, 'useBonus': true},
      });
      expect(model.purchaseEntries.enabled, isTrue);
      expect(model.purchaseEntries.useBonus, isTrue);
      expect(model.purchaseEntries.useInvoiceDiscount, isFalse);
      expect(model.purchaseEntries.useSalePriceUpdate, isTrue);
      expect(model.purchaseEntries.applyGlobalDiscountsToCost, isTrue);
    });

    test('toJson serializa el objeto completo', () {
      const settings = PurchaseEntrySettings(
        enabled: true,
        useBonus: true,
        useInvoiceDiscount: true,
        useAdditionalDiscount: true,
        useSalePriceUpdate: false,
        applyGlobalDiscountsToCost: false,
      );
      final model = AppSettingModel(
        id: 'test',
        createdAt: 0,
        purchaseEntries: settings,
      );

      expect(model.toJson()['purchaseEntries'], settings.toJson());
    });

    test('copyWith actualiza purchaseEntries sin tocar otros campos', () {
      const model = AppSettingModel(id: 'test', createdAt: 0);
      const next = PurchaseEntrySettings(enabled: true, useBonus: true);
      final copy = model.copyWith(purchaseEntries: next);

      expect(copy.purchaseEntries, next);
      expect(copy.id, 'test');
      expect(copy.useExpirationDates, model.useExpirationDates);
    });

    test('UpdateAppSetting solo envia los campos no nulos', () {
      const update = UpdateAppSetting(
        purchaseEntries: UpdatePurchaseEntrySettings(useBonus: true),
      );

      expect(update.toJson(), {
        'purchaseEntries': {'useBonus': true},
      });
    });

    test('UpdatePurchaseEntrySettings vacio no se agrega al patch', () {
      const update = UpdateAppSetting(
        purchaseEntries: UpdatePurchaseEntrySettings(),
      );
      expect(update.toJson(), isEmpty);
    });

    test('presets de farmacia y estandar son consistentes', () {
      expect(PurchaseEntrySettings.pharmacyPreset.enabled, isTrue);
      expect(PurchaseEntrySettings.pharmacyPreset.useBonus, isTrue);
      expect(PurchaseEntrySettings.pharmacyPreset.useInvoiceDiscount, isTrue);
      expect(
        PurchaseEntrySettings.pharmacyPreset.useAdditionalDiscount,
        isTrue,
      );
      expect(
        PurchaseEntrySettings.pharmacyPreset.useSalePriceUpdate,
        isTrue,
      );
      expect(
        PurchaseEntrySettings.pharmacyPreset.applyGlobalDiscountsToCost,
        isTrue,
      );

      expect(PurchaseEntrySettings.standardPreset.enabled, isTrue);
      expect(PurchaseEntrySettings.standardPreset.useBonus, isFalse);
      expect(PurchaseEntrySettings.standardPreset.useInvoiceDiscount, isFalse);
      expect(
        PurchaseEntrySettings.standardPreset.useAdditionalDiscount,
        isFalse,
      );
      expect(
        PurchaseEntrySettings.standardPreset.useSalePriceUpdate,
        isTrue,
      );
      expect(
        PurchaseEntrySettings.standardPreset.applyGlobalDiscountsToCost,
        isFalse,
      );
    });
  });

  group('AppSettingsPolicy', () {
    test('lee purchaseEntries anidado y usePurchaseEntries', () {
      final policy = AppSettingsPolicy(
        AppSettingModel(
          id: 'test',
          createdAt: 0,
          purchaseEntries: const PurchaseEntrySettings(
            enabled: true,
            useBonus: true,
          ),
        ),
      );

      expect(policy.usePurchaseEntries, isTrue);
      expect(policy.purchaseEntries.enabled, isTrue);
      expect(policy.purchaseEntries.useBonus, isTrue);
    });

    test('por defecto el modulo esta apagado', () {
      const policy = AppSettingsPolicy();
      expect(policy.usePurchaseEntries, isFalse);
      expect(policy.purchaseEntries, PurchaseEntrySettings.defaults);
    });
  });
}
