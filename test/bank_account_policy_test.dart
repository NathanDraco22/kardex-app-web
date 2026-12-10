import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_business/kardex_business.dart';

void main() {
  group('centralAmericaBanks & icon mapping', () {
    test('mapea exactamente los 25 íconos a los códigos esperados', () {
      const expectedIconByBankCode = <String, String>{
        'GT_LAFISE': 'assets/images/banks/lafise.png',
        'GT_CUSCATLAN': 'assets/images/banks/cuscatlan.png',
        'GT_ATLANTIDA': 'assets/images/banks/atlantida.png',
        'SV_GYT': 'assets/images/banks/gt_continental.png',
        'HN_INDUSTRIAL': 'assets/images/banks/bi.png',
        'NI_PROMERICA': 'assets/images/banks/promerica.png',
        'CR_GYT': 'assets/images/banks/gt_continental.png',
        'PA_INDUSTRIAL': 'assets/images/banks/bi.png',
        'PA_PROMERICA': 'assets/images/banks/promerica.png',
        'PA_ATLANTIDA': 'assets/images/banks/atlantida.png',
        'PA_DAVIVIENDA': 'assets/images/banks/davivienda.png',
        'PA_GYT': 'assets/images/banks/gt_continental.png',
        'HN_ATLANTIDA': 'assets/images/banks/atlantida.png',
        'SV_ATLANTIDA': 'assets/images/banks/atlantida.png',
        'NI_ATLANTIDA': 'assets/images/banks/atlantida.png',
        'NI_AVANZ': 'assets/images/banks/avanz.png',
        'HN_BAC': 'assets/images/banks/bac.png',
        'SV_BAC': 'assets/images/banks/bac.png',
        'GT_BAC': 'assets/images/banks/bac.png',
        'NI_BAC': 'assets/images/banks/bac.png',
        'CR_BAC': 'assets/images/banks/bac.png',
        'PA_BAC': 'assets/images/banks/bac.png',
        'GT_BAM': 'assets/images/banks/bam.png',
        'SV_AGRICOLA': 'assets/images/banks/banco_agricola.png',
        'SV_AZUL': 'assets/images/banks/banco_azul.png',
        'HN_OCCIDENTE': 'assets/images/banks/banco_de_occidente.png',
        'CR_GENERAL': 'assets/images/banks/banco_general.png',
        'PA_GENERAL': 'assets/images/banks/banco_general.png',
        'SV_HIPOTECARIO': 'assets/images/banks/banco_hipotecario.png',
        'HN_POPULAR': 'assets/images/banks/banco_popular.png',
        'CR_POPULAR': 'assets/images/banks/banco_popular.png',
        'PA_BANISTMO': 'assets/images/banks/banistmo.png',
        'HN_BANPAIS': 'assets/images/banks/banpais.png',
        'NI_BANPRO': 'assets/images/banks/banpro.png',
        'HN_BANRURAL': 'assets/images/banks/banrural.png',
        'GT_BANRURAL': 'assets/images/banks/banrural.png',
        'HN_BANTRAB': 'assets/images/banks/bantrab.png',
        'GT_BANTRAB': 'assets/images/banks/bantrab.png',
        'CR_BCR': 'assets/images/banks/bcr_costa_rica.png',
        'NI_BDF': 'assets/images/banks/bdf.png',
        'GT_INDUSTRIAL': 'assets/images/banks/bi.png',
        'SV_INDUSTRIAL': 'assets/images/banks/bi.png',
        'CR_BNCR': 'assets/images/banks/bn_costa_rica.png',
        'HN_CUSCATLAN': 'assets/images/banks/cuscatlan.png',
        'SV_CUSCATLAN': 'assets/images/banks/cuscatlan.png',
        'HN_DAVIVIENDA': 'assets/images/banks/davivienda.png',
        'SV_DAVIVIENDA': 'assets/images/banks/davivienda.png',
        'CR_DAVIVIENDA': 'assets/images/banks/davivienda.png',
        'HN_FICOHSA': 'assets/images/banks/ficohsa.png',
        'GT_FICOHSA': 'assets/images/banks/ficohsa.png',
        'NI_FICOHSA': 'assets/images/banks/ficohsa.png',
        'PA_FICOHSA': 'assets/images/banks/ficohsa.png',
        'GT_GYT': 'assets/images/banks/gt_continental.png',
        'HN_LAFISE': 'assets/images/banks/lafise.png',
        'NI_LAFISE': 'assets/images/banks/lafise.png',
        'CR_LAFISE': 'assets/images/banks/lafise.png',
        'PA_LAFISE': 'assets/images/banks/lafise.png',
        'HN_PROMERICA': 'assets/images/banks/promerica.png',
        'SV_PROMERICA': 'assets/images/banks/promerica.png',
        'GT_PROMERICA': 'assets/images/banks/promerica.png',
        'CR_PROMERICA': 'assets/images/banks/promerica.png',
      };

      for (final bank in centralAmericaBanks) {
        expect(
          bank.iconAsset,
          expectedIconByBankCode[bank.code],
          reason: 'Mismatch de iconAsset para ${bank.code}',
        );
      }

      // Verifica que exactamente 25 archivos de íconos distintos estén mapeados.
      final distinctIcons = centralAmericaBanks
          .map((b) => b.iconAsset)
          .whereType<String>()
          .toSet();
      expect(distinctIcons.length, 25);
    });

    test('OTHER tiene iconAsset null y findBankByCode es insensible a mayúsculas', () {
      final other = findBankByCode('other');
      expect(other, isNotNull);
      expect(other!.code, 'OTHER');
      expect(other.iconAsset, isNull);

      final bacHn = findBankByCode('hn_bac');
      expect(bacHn, isNotNull);
      expect(bacHn!.countryCode, 'HN');
      expect(bacHn.iconAsset, 'assets/images/banks/bac.png');

      expect(findBankByCode('UNKNOWN_BANK'), isNull);
    });

    test('banksByCountry filtra por país y respeta includeOther', () {
      final hnBanks = banksByCountry('HN');
      expect(hnBanks, isNotEmpty);
      expect(hnBanks.every((b) => b.countryCode == 'HN'), isTrue);
      expect(hnBanks.any((b) => b.code == 'OTHER'), isFalse);

      final hnWithOther = banksByCountry('hn', includeOther: true);
      expect(hnWithOther.last.code, 'OTHER');
      expect(hnWithOther.length, hnBanks.length + 1);
    });

    test('presetBanksByCountry cubre los 6 países con iconAsset válido en disco', () {
      for (final countryCode in const ['GT', 'SV', 'HN', 'NI', 'CR', 'PA']) {
        final preset = presetBanksByCountry(countryCode.toLowerCase());
        expect(preset, isNotEmpty, reason: 'Preset vacío para $countryCode');
        for (final bank in preset) {
          expect(bank.countryCode, countryCode);
          expect(
            bank.iconAsset,
            isNotNull,
            reason: 'Falta iconAsset para ${bank.code} en preset $countryCode',
          );
          expect(
            File(bank.iconAsset!).existsSync(),
            isTrue,
            reason: 'No existe el archivo ${bank.iconAsset} para ${bank.code}',
          );
        }
      }
      expect(presetBanksByCountry('XX'), isEmpty);
    });
  });

  group('BankAccountPolicy', () {
    test('requiresBankAccount aplica solo cuando useBankAccounts=true y método es transfer/card', () {
      expect(
        BankAccountPolicy.requiresBankAccount(
          useBankAccounts: true,
          paymentMethod: 'transfer',
        ),
        isTrue,
      );
      expect(
        BankAccountPolicy.requiresBankAccount(
          useBankAccounts: true,
          paymentMethod: 'Tarjeta',
        ),
        isTrue,
      );
      expect(
        BankAccountPolicy.requiresBankAccount(
          useBankAccounts: true,
          paymentMethod: 'cash',
        ),
        isFalse,
      );
      expect(
        BankAccountPolicy.requiresBankAccount(
          useBankAccounts: false,
          paymentMethod: 'transfer',
        ),
        isFalse,
      );
    });

    test('validates field constraints according to shared contract and allows empty holderName', () {
      expect(
        BankAccountPolicy.validateBankAccountFields(
          bankCode: '  hn_bac  ',
          bankName: 'BAC Credomatic Honduras',
          countryCode: 'HN',
          accountName: 'BAC Ventas POS',
          holderName: '',
          accountNumber: '',
        ),
        isEmpty,
      );

      expect(
        BankAccountPolicy.validateBankAccountFields(
          bankCode: 'HN_BAC',
          bankName: 'BAC Credomatic Honduras',
          countryCode: 'HN',
          accountName: List.filled(24, 'a').join(),
          holderName: List.filled(64, 'b').join(),
          accountNumber: List.filled(32, '1').join(),
        ),
        isEmpty,
      );

      expect(
        BankAccountPolicy.validateBankAccountFields(
          bankCode: '',
          bankName: '',
          countryCode: '123456789',
          accountName: List.filled(25, 'a').join(),
          holderName: List.filled(65, 'b').join(),
          accountNumber: List.filled(33, '1').join(),
        ),
        hasLength(6),
      );
    });

    test('normaliza bankCode en helpers de BankAccountPolicy', () {
      expect(BankAccountPolicy.normalizeBankCode('  hn_bac  '), 'HN_BAC');
      expect(
        BankAccountPolicy.resolveIconAsset('  sv_gyt '),
        'assets/images/banks/gt_continental.png',
      );
      expect(
        BankAccountPolicy.resolveBankName(bankCode: '  gt_lafise '),
        'Banco LAFISE Guatemala',
      );
      expect(
        BankAccountPolicy.resolveCountryCode(bankCode: '  pa_industrial '),
        'PA',
      );
    });

    test('maskAccountNumber, resolveBankName y buildSnapshot funcionan correctamente', () {
      expect(BankAccountPolicy.maskAccountNumber(''), '');
      expect(BankAccountPolicy.maskAccountNumber('1234'), '1234');
      expect(BankAccountPolicy.maskAccountNumber('901234567'), '****4567');

      expect(
        BankAccountPolicy.resolveBankName(
          bankCode: 'OTHER',
          customBankName: '  Cooperativa Sagrada Familia  ',
        ),
        'Cooperativa Sagrada Familia',
      );
      expect(
        BankAccountPolicy.resolveBankName(bankCode: 'SV_AGRICOLA'),
        'Banco Agrícola',
      );

      const account = BankAccountModel(
        id: 'ba_1',
        bankCode: 'HN_BAC',
        bankName: 'BAC Credomatic Honduras',
        countryCode: 'HN',
        accountName: 'BAC Ventas POS',
        holderName: 'Inversiones Neptuno S.A.',
        accountNumber: '901234567',
        createdAt: 1700000000,
      );

      expect(
        BankAccountPolicy.formatAccountLabel(account),
        'BAC Credomatic — BAC Ventas POS',
      );

      final snapshot = BankAccountPolicy.buildSnapshot(account);
      expect(snapshot.id, 'ba_1');
      expect(snapshot.bankCode, 'HN_BAC');
      expect(snapshot.bankName, 'BAC Credomatic Honduras');
      expect(snapshot.accountName, 'BAC Ventas POS');
      expect(snapshot.holderName, 'Inversiones Neptuno S.A.');
      expect(snapshot.accountNumber, '901234567');
    });
  });

  group('BankAccountModel & AppSettings integration', () {
    test('BankAccountModel.fromJson / toJson roundtrip con defaults', () {
      final model = BankAccountModel.fromJson({
        'id': 'acc_1',
        'bankCode': 'SV_AGRICOLA',
        'bankName': 'Banco Agrícola',
        'accountName': 'Cuenta Principal',
        'holderName': 'Comercial SV',
        'createdAt': 1733660000,
      });

      expect(model.id, 'acc_1');
      expect(model.countryCode, '');
      expect(model.accountNumber, '');
      expect(model.isActive, isTrue);
      expect(model.isDeleted, isFalse);
      expect(model.updatedAt, isNull);

      final json = model.toJson();
      expect(json['id'], 'acc_1');
      expect(json['bankCode'], 'SV_AGRICOLA');
      expect(json['bankName'], 'Banco Agrícola');
      expect(json['countryCode'], '');
      expect(json['accountName'], 'Cuenta Principal');
      expect(json['holderName'], 'Comercial SV');
      expect(json['accountNumber'], '');
      expect(json['isActive'], isTrue);
      expect(json['isDeleted'], isFalse);
      expect(json['createdAt'], 1733660000);
      expect(json['updatedAt'], isNull);
    });

    test('UpdateBankAccount.toJson omite campos nulos', () {
      const update = UpdateBankAccount(accountName: 'Nuevo Alias', isActive: false);
      expect(update.toJson(), {
        'accountName': 'Nuevo Alias',
        'isActive': false,
      });
    });

    test('BankAccountSnapshot.fromJson / toJson usa accountNumber vacío por defecto', () {
      final snapshot = BankAccountSnapshot.fromJson({
        'id': 'acc_2',
        'bankCode': 'OTHER',
        'bankName': 'Cooperativa Local',
        'accountName': 'Caja Chica',
        'holderName': 'Mi Negocio',
      });
      expect(snapshot.accountNumber, '');
      expect(snapshot.toJson()['accountNumber'], '');
    });

    test('AppSettingModel y AppSettingsPolicy exponen useBankAccounts (default false)', () {
      expect(AppSettingModel.defaults.useBankAccounts, isFalse);
      expect(const AppSettingsPolicy().useBankAccounts, isFalse);

      final parsed = AppSettingModel.fromJson({'useBankAccounts': true});
      expect(parsed.useBankAccounts, isTrue);
      expect(AppSettingsPolicy(parsed).useBankAccounts, isTrue);

      const patch = UpdateAppSetting(useBankAccounts: true);
      expect(patch.toJson(), {'useBankAccounts': true});
    });
  });
}
