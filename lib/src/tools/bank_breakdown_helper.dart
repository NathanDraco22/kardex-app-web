import 'package:kardex_business/kardex_business.dart';

/// Etiqueta usada cuando un pago por tarjeta o transferencia no incluye banco.
const String kUnspecifiedBankLabel = 'Sin especificar';

const List<String> _knownBanks = [
  'BAC',
  'LAFISE',
  'BANPRO',
  'FICOHSA',
  'BDF',
];

/// Entrada agregada de pagos agrupados por banco o cuenta bancaria.
class BankBreakdownEntry {
  final String bankName;
  final int count;
  final int totalCents;
  final String? bankAccountId;
  final String? bankCode;

  const BankBreakdownEntry({
    required this.bankName,
    required this.count,
    required this.totalCents,
    this.bankAccountId,
    this.bankCode,
  });
}

/// Extrae el nombre del banco desde [bankReference] (ej. `"BAC - 123456"` → `"BAC"`).
///
/// Para registros históricos sin banco (vacío o solo numérico como `"123456"`),
/// retorna [kUnspecifiedBankLabel].
String extractBankFromReference(String? bankReference) {
  final raw = bankReference?.trim() ?? '';
  if (raw.isEmpty) return kUnspecifiedBankLabel;

  final separatorIndex = raw.indexOf(' - ');
  if (separatorIndex > 0) {
    final prefix = raw.substring(0, separatorIndex).trim();
    if (prefix.isNotEmpty && RegExp(r'[A-Za-z]').hasMatch(prefix)) {
      return prefix.toUpperCase();
    }
  }

  final upper = raw.toUpperCase();
  if (_knownBanks.contains(upper)) {
    return upper;
  }

  return kUnspecifiedBankLabel;
}

/// Agrupa una colección de documentos por banco usando [bankReferenceOf] y [amountOf].
List<BankBreakdownEntry> groupPaymentsByBank<T>(
  Iterable<T> items, {
  required String? Function(T item) bankReferenceOf,
  required int Function(T item) amountOf,
}) {
  final counts = <String, int>{};
  final totals = <String, int>{};

  for (final item in items) {
    final bank = extractBankFromReference(bankReferenceOf(item));
    counts[bank] = (counts[bank] ?? 0) + 1;
    totals[bank] = (totals[bank] ?? 0) + amountOf(item);
  }

  final entries = counts.keys
      .map(
        (bank) => BankBreakdownEntry(
          bankName: bank,
          count: counts[bank]!,
          totalCents: totals[bank]!,
        ),
      )
      .toList();

  entries.sort((a, b) {
    if (a.bankName == kUnspecifiedBankLabel && b.bankName != kUnspecifiedBankLabel) {
      return 1;
    }
    if (b.bankName == kUnspecifiedBankLabel && a.bankName != kUnspecifiedBankLabel) {
      return -1;
    }
    final byAmount = b.totalCents.compareTo(a.totalCents);
    if (byAmount != 0) return byAmount;
    return a.bankName.compareTo(b.bankName);
  });

  return entries;
}

/// Helper conveniente para agrupar facturas y recibos de `TotalsResult` por banco.
class _BankDocAmount {
  final String? bankReference;
  final int amount;

  const _BankDocAmount(this.bankReference, this.amount);
}

List<BankBreakdownEntry> groupReferencesByBank(
  Iterable<({String? bankReference, int amount})> docs,
) {
  return groupPaymentsByBank(
    docs.map((d) => _BankDocAmount(d.bankReference, d.amount)),
    bankReferenceOf: (d) => d.bankReference,
    amountOf: (d) => d.amount,
  );
}

String _formatSnapshotLabel(BankAccountSnapshot snapshot) {
  final shortName = BankAccountPolicy.resolveShortBankName(
    bankCode: snapshot.bankCode,
    fallbackBankName: snapshot.bankName,
  ).trim();
  final accountName = snapshot.accountName.trim();
  final baseName = shortName.isNotEmpty ? shortName : snapshot.bankName.trim();
  if (accountName.isEmpty ||
      accountName.toLowerCase() == baseName.toLowerCase()) {
    return baseName.isNotEmpty ? baseName : kUnspecifiedBankLabel;
  }
  if (baseName.isEmpty) return accountName;
  return '$baseName — $accountName';
}

/// Agrupa pagos usando `bankAccountSnapshot` cuando [useBankAccounts] es `true`
/// y el snapshot existe; de lo contrario hace fallback a `bankReference`.
List<BankBreakdownEntry> groupBankPayments(
  Iterable<({
    BankAccountSnapshot? bankAccountSnapshot,
    String? bankReference,
    int amount,
  })> docs, {
  required bool useBankAccounts,
}) {
  if (!useBankAccounts) {
    return groupReferencesByBank(
      docs.map((d) => (bankReference: d.bankReference, amount: d.amount)),
    );
  }

  final grouped = <String, BankBreakdownEntry>{};
  for (final doc in docs) {
    final snapshot = doc.bankAccountSnapshot;
    if (snapshot != null) {
      final key = 'acc:${snapshot.id}';
      final label = _formatSnapshotLabel(snapshot);
      final existing = grouped[key];
      if (existing == null) {
        grouped[key] = BankBreakdownEntry(
          bankName: label,
          count: 1,
          totalCents: doc.amount,
          bankAccountId: snapshot.id,
          bankCode: snapshot.bankCode,
        );
      } else {
        grouped[key] = BankBreakdownEntry(
          bankName: existing.bankName,
          count: existing.count + 1,
          totalCents: existing.totalCents + doc.amount,
          bankAccountId: existing.bankAccountId,
          bankCode: existing.bankCode,
        );
      }
    } else {
      final bank = extractBankFromReference(doc.bankReference);
      final key = 'ref:$bank';
      final existing = grouped[key];
      if (existing == null) {
        grouped[key] = BankBreakdownEntry(
          bankName: bank,
          count: 1,
          totalCents: doc.amount,
        );
      } else {
        grouped[key] = BankBreakdownEntry(
          bankName: existing.bankName,
          count: existing.count + 1,
          totalCents: existing.totalCents + doc.amount,
        );
      }
    }
  }

  final entries = grouped.values.toList();
  entries.sort((a, b) {
    if (a.bankName == kUnspecifiedBankLabel &&
        b.bankName != kUnspecifiedBankLabel) {
      return 1;
    }
    if (b.bankName == kUnspecifiedBankLabel &&
        a.bankName != kUnspecifiedBankLabel) {
      return -1;
    }
    final byAmount = b.totalCents.compareTo(a.totalCents);
    if (byAmount != 0) return byAmount;
    return a.bankName.compareTo(b.bankName);
  });
  return entries;
}

/// Convierte los ítems serializados del backend (`BankBreakdownItemModel`) a [BankBreakdownEntry].
List<BankBreakdownEntry> entriesFromBankBreakdownItems(
  Iterable<BankBreakdownItemModel> items,
) {
  return items
      .map(
        (item) => BankBreakdownEntry(
          bankName: item.label,
          count: item.count,
          totalCents: item.total,
          bankAccountId: item.bankAccountId,
          bankCode: item.bankCode,
        ),
      )
      .toList(growable: false);
}
