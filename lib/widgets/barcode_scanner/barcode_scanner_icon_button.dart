import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/widgets/barcode_scanner/barcode_scanner_dialog.dart';

/// Indica si el escáner con cámara debe mostrarse en la plataforma actual.
/// Solo se habilita en Android e iOS (oculto en Web y escritorio).
bool isBarcodeScannerSupported({
  bool? isWebOverride,
  TargetPlatform? platformOverride,
}) {
  final isWeb = isWebOverride ?? kIsWeb;
  if (isWeb) return false;
  final platform = platformOverride ?? defaultTargetPlatform;
  return platform == TargetPlatform.android || platform == TargetPlatform.iOS;
}

/// Botón de ícono para escanear un código de barras/QR con cámara.
/// Se oculta automáticamente en Web y escritorio.
class BarcodeScannerIconButton extends StatelessWidget {
  const BarcodeScannerIconButton({
    super.key,
    required this.onScanned,
    this.tooltip = 'Escanear código de barras',
    this.iconSize = 20,
    this.padding,
    this.constraints,
    this.scannerLauncher,
    this.isWebOverride,
    this.platformOverride,
  });

  final ValueChanged<String> onScanned;
  final String tooltip;
  final double iconSize;
  final EdgeInsetsGeometry? padding;
  final BoxConstraints? constraints;
  final Future<String?> Function(BuildContext context)? scannerLauncher;
  final bool? isWebOverride;
  final TargetPlatform? platformOverride;

  @override
  Widget build(BuildContext context) {
    if (!isBarcodeScannerSupported(
      isWebOverride: isWebOverride,
      platformOverride: platformOverride,
    )) {
      return const SizedBox.shrink();
    }

    return ExcludeFocus(
      child: IconButton(
        tooltip: tooltip,
        padding: padding,
        constraints: constraints,
        icon: Icon(Icons.qr_code_scanner, size: iconSize),
        onPressed: () async {
          final launcher = scannerLauncher ?? showBarcodeScannerDialog;
          final code = await launcher(context);
          if (code != null && code.trim().isNotEmpty) {
            onScanned(code.trim());
          }
        },
      ),
    );
  }
}
