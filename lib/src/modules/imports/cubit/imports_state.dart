import 'dart:typed_data';

import 'package:kardex_business/kardex_business.dart';

sealed class ImportsState {
  const ImportsState();
}

class ImportsInitial extends ImportsState {
  const ImportsInitial();
}

class ImportsLoading extends ImportsState {
  const ImportsLoading(this.type);

  final ImportType type;
}

class ImportsSuccess extends ImportsState {
  const ImportsSuccess({
    required this.type,
    required this.result,
  });

  final ImportType type;
  final ImportResult result;
}

class ImportsError extends ImportsState {
  const ImportsError({
    required this.type,
    required this.message,
  });

  final ImportType type;
  final String message;
}

class ImportsExportLoading extends ImportsState {
  const ImportsExportLoading();
}

class ImportsExportSuccess extends ImportsState {
  const ImportsExportSuccess({
    required this.bytes,
    required this.fileName,
  });

  final Uint8List bytes;
  final String fileName;
}

class ImportsExportError extends ImportsState {
  const ImportsExportError({
    required this.message,
  });

  final String message;
}
