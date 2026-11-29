import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;

abstract class PdfTemplate {
  Future<pw.Document> buildDocument();
}

class PdfTheme {
  static pw.Font? _fallback;
  static pw.Font? _unicodeBase;

  static Future<pw.Document> newDocument() async {
    _fallback ??= pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
    );

    return pw.Document(
      theme: pw.ThemeData.withFont(fontFallback: [_fallback!]),
    );
  }

  /// Documento con Noto Sans como fuente base, negrita y fallback.
  ///
  /// Evita los avisos de Helvetica sin soporte Unicode en los PDF que
  /// incluyen acentos o ñ. La fuente se cachea entre documentos.
  static Future<pw.Document> newDocumentWithUnicodeBaseFont() async {
    _unicodeBase ??= pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
    );
    final font = _unicodeBase!;

    return pw.Document(
      theme: pw.ThemeData.withFont(
        base: font,
        bold: font,
        fontFallback: [font],
      ),
    );
  }
}
