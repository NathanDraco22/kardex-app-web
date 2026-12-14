import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/widgets/dialogs/fiscal/honduras_sar_client_fiscal_section.dart';
import 'package:kardex_business/kardex_business.dart';

void main() {
  group('H-06 — Bloqueo de moneda en Honduras SAR', () {
    test('bloquea moneda a HNL cuando Honduras SAR está activo', () {
      const fiscalPolicy = FiscalPolicy(
        FiscalSettings(
          enabled: true,
          country: FiscalCountry.hn,
          regime: FiscalRegime.hondurasSar,
        ),
      );
      final appPolicy = AppSettingsPolicy(
        AppSettingModel.defaults.copyWith(fiscal: fiscalPolicy.settings),
      );

      expect(fiscalPolicy.lockedCurrencyCode, 'HNL');
      expect(fiscalPolicy.allowsCurrencyChange, isFalse);
      expect(appPolicy.lockedCurrencyCode, 'HNL');
      expect(appPolicy.allowsCurrencyChange, isFalse);
    });

    test('permite cambiar moneda cuando fiscal está desactivado', () {
      const fiscalPolicy = FiscalPolicy(FiscalSettings.defaults);
      final appPolicy = AppSettingsPolicy(
        AppSettingModel.defaults.copyWith(fiscal: FiscalSettings.defaults),
      );

      expect(fiscalPolicy.lockedCurrencyCode, isNull);
      expect(fiscalPolicy.allowsCurrencyChange, isTrue);
      expect(appPolicy.lockedCurrencyCode, isNull);
      expect(appPolicy.allowsCurrencyChange, isTrue);
    });
  });

  group('H-09 — HondurasSarClientFiscalSection', () {
    testWidgets('prellena desde initialFiscalProps y emite cambios limpios', (
      tester,
    ) async {
      Map<String, dynamic>? latestProps;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: HondurasSarClientFiscalSection(
                initialFiscalProps: const {
                  'buyerType': 'taxpayer',
                  'buyerIdType': 'rtn',
                  'buyerIdNumber': '08019000123456',
                },
                onChanged: (props) => latestProps = props,
              ),
            ),
          ),
        ),
      );

      expect(find.text('08019000123456'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('sar_buyer_id_number_field')),
        '08019000999999',
      );
      await tester.pump();

      expect(latestProps, isNotNull);
      expect(latestProps!['buyerType'], 'taxpayer');
      expect(latestProps!['buyerIdType'], HondurasBuyerIdType.rtn.apiValue);
      expect(latestProps!['buyerIdNumber'], '08019000999999');
      expect(latestProps!.containsKey('exemptPurchaseOrderNumber'), isFalse);
    });

    testWidgets('hace fallback a initialCardId cuando fiscalProps está vacío', (
      tester,
    ) async {
      Map<String, dynamic>? latestProps;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: HondurasSarClientFiscalSection(
                initialFiscalProps: const {},
                initialCardId: '0801199012345',
                onChanged: (props) => latestProps = props,
              ),
            ),
          ),
        ),
      );

      expect(find.text('0801199012345'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('sar_buyer_type_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exonerado').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('sar_exempt_order_field')),
        'OCE-2026-001',
      );
      await tester.pump();

      expect(latestProps, isNotNull);
      expect(latestProps!['buyerType'], 'exonerated');
      expect(latestProps!['buyerIdNumber'], '0801199012345');
      expect(latestProps!['exemptPurchaseOrderNumber'], 'OCE-2026-001');
    });
  });
}
