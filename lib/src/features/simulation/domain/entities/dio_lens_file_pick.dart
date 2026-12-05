import 'dart:async';

import 'package:flutter/foundation.dart';

/// Shows the app's own file picker for Dio Lens: form file fields, File
/// bodies and importing simulation rules. Return the chosen files; an empty
/// list means the user cancelled. Dio Lens accepts whatever comes back, so
/// [DioLensFilePickRequest] is only a hint.
typedef DioLensFilePicker = FutureOr<List<DioLensPickedFile>> Function(
  DioLensFilePickRequest request,
);

/// What Dio Lens asks the app's file picker for. Hints only: the app decides.
@immutable
class DioLensFilePickRequest {
  /// Creates a request.
  const DioLensFilePickRequest({
    this.fieldKey,
    this.contentTypes = const [],
    this.maxBytes,
    this.allowMultiple = false,
  });

  /// The form field the files are for, e.g. `photos[]`; null for a File body
  /// or an import.
  final String? fieldKey;

  /// Wanted MIME types, e.g. `application/json`; empty accepts anything.
  final List<String> contentTypes;

  /// The size limit of one file; larger files are refused.
  final int? maxBytes;

  /// Whether several files can be used (multipart file fields).
  final bool allowMultiple;
}

/// One file returned by the app's file picker.
@immutable
class DioLensPickedFile {
  /// Creates a file; [contentType] is guessed from [name] when null.
  const DioLensPickedFile({
    required this.name,
    required this.bytes,
    this.contentType,
  });

  /// File name, e.g. `avatar.png`.
  final String name;

  /// The content.
  final Uint8List bytes;

  /// MIME type; null guesses it from [name].
  final String? contentType;
}
