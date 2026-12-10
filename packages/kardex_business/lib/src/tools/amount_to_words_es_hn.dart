/// Convierte montos en centavos a su representación textual en Lempiras (Honduras).
class AmountToWordsEsHn {
  AmountToWordsEsHn._();

  static const List<String> _units = [
    '',
    'UN',
    'DOS',
    'TRES',
    'CUATRO',
    'CINCO',
    'SEIS',
    'SIETE',
    'OCHO',
    'NUEVE',
  ];

  static const List<String> _teens = [
    'DIEZ',
    'ONCE',
    'DOCE',
    'TRECE',
    'CATORCE',
    'QUINCE',
    'DIECISEIS',
    'DIECISIETE',
    'DIECIOCHO',
    'DIECINUEVE',
  ];

  static const List<String> _twenties = [
    'VEINTE',
    'VEINTIUN',
    'VEINTIDOS',
    'VEINTITRES',
    'VEINTICUATRO',
    'VEINTICINCO',
    'VEINTISEIS',
    'VEINTISIETE',
    'VEINTIOCHO',
    'VEINTINUEVE',
  ];

  static const List<String> _tens = [
    '',
    '',
    'VEINTE',
    'TREINTA',
    'CUARENTA',
    'CINCUENTA',
    'SESENTA',
    'SETENTA',
    'OCHENTA',
    'NOVENTA',
  ];

  static const List<String> _hundreds = [
    '',
    'CIENTO',
    'DOSCIENTOS',
    'TRESCIENTOS',
    'CUATROCIENTOS',
    'QUINIENTOS',
    'SEISCIENTOS',
    'SETECIENTOS',
    'OCHOCIENTOS',
    'NOVECIENTOS',
  ];

  /// Convierte [cents] a texto en Lempiras, por ejemplo:
  /// - `0` → `"CERO LEMPIRAS CON 00/100"`
  /// - `100` → `"UN LEMPIRA CON 00/100"`
  /// - `125050` → `"MIL DOSCIENTOS CINCUENTA LEMPIRAS CON 50/100"`
  static String format(int cents) {
    final isNegative = cents < 0;
    final absCents = cents.abs();
    final integerPart = absCents ~/ 100;
    final centsPart = absCents % 100;
    final centsStr = centsPart.toString().padLeft(2, '0');

    final String body;
    if (integerPart == 0) {
      body = 'CERO LEMPIRAS CON $centsStr/100';
    } else if (integerPart == 1) {
      body = 'UN LEMPIRA CON $centsStr/100';
    } else {
      final words = _convertInteger(integerPart);
      final needsDe = integerPart >= 1000000 && integerPart % 1000000 == 0;
      final currency = needsDe ? 'DE LEMPIRAS' : 'LEMPIRAS';
      body = '$words $currency CON $centsStr/100';
    }

    return isNegative ? 'MENOS $body' : body;
  }

  static String _convertInteger(int n) {
    if (n == 0) return 'CERO';

    final parts = <String>[];
    final millions = n ~/ 1000000;
    final remainderAfterMillions = n % 1000000;

    if (millions > 0) {
      if (millions == 1) {
        parts.add('UN MILLON');
      } else {
        parts.add('${_convertBelowMillion(millions)} MILLONES');
      }
    }

    if (remainderAfterMillions > 0) {
      parts.add(_convertBelowMillion(remainderAfterMillions));
    }

    return parts.join(' ');
  }

  static String _convertBelowMillion(int n) {
    if (n == 0) return '';
    final thousands = n ~/ 1000;
    final rest = n % 1000;
    final parts = <String>[];

    if (thousands > 0) {
      if (thousands == 1) {
        parts.add('MIL');
      } else {
        parts.add('${_convertBelowThousand(thousands)} MIL');
      }
    }

    if (rest > 0) {
      parts.add(_convertBelowThousand(rest));
    }

    return parts.join(' ');
  }

  static String _convertBelowThousand(int n) {
    if (n == 0) return '';
    if (n == 100) return 'CIEN';

    final hundreds = n ~/ 100;
    final rest = n % 100;
    final parts = <String>[];

    if (hundreds > 0) {
      parts.add(_hundreds[hundreds]);
    }

    if (rest > 0) {
      if (rest < 10) {
        parts.add(_units[rest]);
      } else if (rest < 20) {
        parts.add(_teens[rest - 10]);
      } else if (rest < 30) {
        parts.add(_twenties[rest - 20]);
      } else {
        final ten = rest ~/ 10;
        final unit = rest % 10;
        if (unit == 0) {
          parts.add(_tens[ten]);
        } else {
          parts.add('${_tens[ten]} Y ${_units[unit]}');
        }
      }
    }

    return parts.join(' ');
  }
}
