import 'dart:convert';
import 'dart:typed_data';

import '../../../../core/enums/export_format.dart';

/// What an export holds.
enum DioLensExportKind {
  /// Captured requests (HAR or Dio Lens JSON).
  requests,

  /// API simulation rules.
  simulations,
}

/// An export of captured requests or simulation rules, built in memory and handed to the app's
/// `onExport` callback. Dio Lens never writes it anywhere: save, share or
/// upload it as the app sees fit.
class DioLensExportFile {
  /// Creates an export file.
  const DioLensExportFile({
    required this.format,
    required this.fileName,
    required this.bytes,
    required this.requestCount,
    required this.createdAt,
    this.kind = DioLensExportKind.requests,
    this.ruleCount = 0,
  });

  /// Format of the content.
  final DioLensExportFormat format;

  /// Suggested file name, e.g. `dio_lens_20261025_165401.har`.
  final String fileName;

  /// UTF-8 encoded content.
  final Uint8List bytes;

  /// Number of requests in the file.
  final int requestCount;

  /// When the export was built.
  final DateTime createdAt;

  /// Requests or simulation rules.
  final DioLensExportKind kind;

  /// Number of simulation rules in the file.
  final int ruleCount;

  /// MIME type of the content.
  String get mimeType => format.mimeType;

  /// The content as text.
  String get text => utf8.decode(bytes);
}
