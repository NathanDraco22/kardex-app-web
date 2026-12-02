import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/tools/printers/paper_settings.dart';
import 'package:kardex_app_front/src/tools/printers/print_manager.dart';
import 'package:kardex_business/kardex_business.dart';

void main() {
  group('useCashDrawerButton en AppSettings y Policy', () {
    test('por defecto es false en AppSettingModel y fromJson', () {
      const defaults = AppSettingModel.defaults;
      expect(defaults.useCashDrawerButton, isFalse);
      expect(const AppSettingsPolicy(defaults).useCashDrawerButton, isFalse);

      final fromEmptyJson = AppSettingModel.fromJson(const {});
      expect(fromEmptyJson.useCashDrawerButton, isFalse);
    });

    test('serializa y refleja el valor en AppSettingsPolicy', () {
      final enabled = AppSettingModel.fromJson(const {
        'useCashDrawerButton': true,
      });
      expect(enabled.useCashDrawerButton, isTrue);
      expect(AppSettingsPolicy(enabled).useCashDrawerButton, isTrue);

      final update = const UpdateAppSetting(useCashDrawerButton: true).toJson();
      expect(update, {'useCashDrawerButton': true});

      final emptyUpdate = const UpdateAppSetting().toJson();
      expect(emptyUpdate.containsKey('useCashDrawerButton'), isFalse);
    });
  });

  group('PrintManager.generateCashDrawerPdfBytes', () {
    test('genera bytes PDF válidos para 80mm y 58mm', () async {
      for (final size in [PaperSize.mm80, PaperSize.mm58]) {
        final bytes = await PrintManager.generateCashDrawerPdfBytes(
          paperSize: size,
        );
        expect(bytes, isNotEmpty);
        final header = ascii.decode(bytes.sublist(0, 5), allowInvalid: true);
        expect(header, '%PDF-');
      }
    });
  });
}
