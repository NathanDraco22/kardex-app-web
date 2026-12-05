import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/widgets/barcode_scanner/barcode_scanner_icon_button.dart';

void main() {
  group('isBarcodeScannerSupported', () {
    test('returns true on Android and iOS when not web', () {
      expect(
        isBarcodeScannerSupported(
          isWebOverride: false,
          platformOverride: TargetPlatform.android,
        ),
        isTrue,
      );
      expect(
        isBarcodeScannerSupported(
          isWebOverride: false,
          platformOverride: TargetPlatform.iOS,
        ),
        isTrue,
      );
    });

    test('returns false on web even if platform is Android or iOS', () {
      expect(
        isBarcodeScannerSupported(
          isWebOverride: true,
          platformOverride: TargetPlatform.android,
        ),
        isFalse,
      );
      expect(
        isBarcodeScannerSupported(
          isWebOverride: true,
          platformOverride: TargetPlatform.iOS,
        ),
        isFalse,
      );
    });

    test('returns false on desktop platforms', () {
      for (final platform in const [
        TargetPlatform.windows,
        TargetPlatform.macOS,
        TargetPlatform.linux,
        TargetPlatform.fuchsia,
      ]) {
        expect(
          isBarcodeScannerSupported(
            isWebOverride: false,
            platformOverride: platform,
          ),
          isFalse,
        );
      }
    });
  });

  group('BarcodeScannerIconButton', () {
    testWidgets('hides button on web', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BarcodeScannerIconButton(
              isWebOverride: true,
              platformOverride: TargetPlatform.android,
              onScanned: (_) {},
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.qr_code_scanner), findsNothing);
    });

    testWidgets('shows button on Android and invokes onScanned with trimmed code', (tester) async {
      String? scannedCode;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BarcodeScannerIconButton(
              isWebOverride: false,
              platformOverride: TargetPlatform.android,
              scannerLauncher: (_) async => '  7501055300075  ',
              onScanned: (code) => scannedCode = code,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);

      await tester.tap(find.byIcon(Icons.qr_code_scanner));
      await tester.pumpAndSettle();

      expect(scannedCode, '7501055300075');
    });
  });
}
