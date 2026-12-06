import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

/// Abre un diálogo modal con la cámara para escanear un código de barras o QR.
/// Retorna el código leído (recortado) o `null` si el usuario cancela o no hay permiso.
Future<String?> showBarcodeScannerDialog(BuildContext context) async {
  if (!kIsWeb) {
    var status = await Permission.camera.status;
    if (!status.isGranted) {
      status = await Permission.camera.request();
    }
    if (!context.mounted) return null;

    if (!status.isGranted) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Permiso de cámara requerido'),
          content: Text(
            status.isPermanentlyDenied
                ? 'El permiso de cámara está denegado permanentemente. Habilítalo en los ajustes del sistema para escanear códigos.'
                : 'Se necesita acceso a la cámara para escanear códigos de barras.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cerrar'),
            ),
            if (status.isPermanentlyDenied)
              FilledButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  openAppSettings();
                },
                child: const Text('Abrir ajustes'),
              ),
          ],
        ),
      );
      return null;
    }
  }

  if (!context.mounted) return null;
  return showDialog<String?>(
    context: context,
    builder: (_) => const _BarcodeScannerDialog(),
  );
}

class _BarcodeScannerDialog extends StatefulWidget {
  const _BarcodeScannerDialog();

  @override
  State<_BarcodeScannerDialog> createState() => _BarcodeScannerDialogState();
}

class _BarcodeScannerDialogState extends State<_BarcodeScannerDialog>
    with SingleTickerProviderStateMixin {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  late final AnimationController _scanLineController;
  bool _hasScanned = false;
  bool _torchEnabled = false;
  String? _scannedCode;

  @override
  void initState() {
    super.initState();
    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _scanLineController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_hasScanned) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw != null && raw.isNotEmpty) {
        _hasScanned = true;
        _scanLineController.stop();
        if (mounted) {
          setState(() {
            _scannedCode = raw;
          });
        }
        await _controller.stop();
        await Future<void>.delayed(const Duration(milliseconds: 500));
        if (!mounted) return;
        Navigator.of(context).pop(raw);
        return;
      }
    }
  }

  Future<void> _toggleTorch() async {
    await _controller.toggleTorch();
    if (!mounted) return;
    setState(() {
      _torchEnabled = !_torchEnabled;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final dialogWidth = size.width < 460 ? size.width * 0.9 : 420.0;
    final previewHeight = size.height < 640 ? size.height * 0.45 : 340.0;

    return Dialog(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: dialogWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  const Icon(Icons.qr_code_scanner, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Escanear código',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: _torchEnabled ? 'Apagar linterna' : 'Encender linterna',
                    icon: Icon(
                      _torchEnabled ? Icons.flash_on : Icons.flash_off,
                    ),
                    onPressed: _toggleTorch,
                  ),
                  IconButton(
                    tooltip: 'Cambiar cámara',
                    icon: const Icon(Icons.cameraswitch_outlined),
                    onPressed: _controller.switchCamera,
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: previewHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MobileScanner(
                    controller: _controller,
                    onDetect: _onDetect,
                  ),
                  IgnorePointer(
                    child: Center(
                      child: _ScanFrameOverlay(
                        width: dialogWidth * 0.72,
                        height: 140,
                        animation: _scanLineController,
                        scannedCode: _scannedCode,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Text(
                'Apunta la cámara al código de barras o QR del producto.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanFrameOverlay extends StatelessWidget {
  const _ScanFrameOverlay({
    required this.width,
    required this.height,
    required this.animation,
    required this.scannedCode,
  });

  final double width;
  final double height;
  final Animation<double> animation;
  final String? scannedCode;

  @override
  Widget build(BuildContext context) {
    final isSuccess = scannedCode != null;
    const frameColor = Colors.green;
    const verticalInset = 10.0;
    final travelDistance = height - (verticalInset * 2) - 3;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isSuccess ? Colors.black.withValues(alpha: 0.65) : Colors.transparent,
        border: Border.all(
          color: frameColor,
          width: 2.5,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: isSuccess
          ? Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Colors.greenAccent,
                      size: 40,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      scannedCode!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : AnimatedBuilder(
              animation: animation,
              builder: (context, _) {
                final top = verticalInset + (animation.value * travelDistance);
                return Stack(
                  children: [
                    Positioned(
                      left: 10,
                      right: 10,
                      top: top,
                      child: Container(
                        height: 3,
                        decoration: BoxDecoration(
                          color: Colors.greenAccent.shade400,
                          borderRadius: BorderRadius.circular(2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.green.withValues(alpha: 0.7),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
