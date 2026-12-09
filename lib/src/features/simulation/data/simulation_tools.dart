import 'dart:convert';

import '../../../core/dio_lens_version.dart';
import '../../export/domain/entities/dio_lens_export_file.dart';
import '../../../core/enums/export_format.dart';
import '../../settings/domain/entities/dio_lens_settings.dart';
import '../../share/domain/entities/dio_lens_share_content.dart';
import '../domain/entities/dio_lens_file_pick.dart';
import '../domain/entities/dio_lens_simulation_rule.dart';
import 'simulation_transfer.dart';

/// What the app gives the simulation screens: its file picker, export and
/// share handlers, and which values exports mask.
class SimulationTools {
  /// Creates the tools; everything is optional.
  const SimulationTools({
    this.pickFile,
    this.maxFileBytes = defaultMaxFileBytes,
    this.onExport,
    this.onShare,
    this.redactHeader,
    this.redactQuery,
    this.redactVariable,
    this.settings,
  });

  /// The current settings: header suggestions, and what is masked on
  /// screen.
  final DioLensSettings Function()? settings;

  /// The default of [maxFileBytes]: 5 MB.
  static const int defaultMaxFileBytes = 5 * 1024 * 1024;

  /// The app's file picker; null hides file fields, File bodies and
  /// importing from a file.
  final DioLensFilePicker? pickFile;

  /// Size limit of one file held by a rule.
  final int maxFileBytes;

  /// Saves an export through the app; null hides Save file.
  final Future<void> Function(DioLensExportFile file)? onExport;

  /// Shares text through the app; null hides Share.
  final DioLensShareCallback? onShare;

  /// Whether exports mask a header's values.
  final bool Function(String header)? redactHeader;

  /// Whether exports mask a query parameter's values.
  final bool Function(String param)? redactQuery;

  /// Whether exports mask a GraphQL variable's values.
  final bool Function(String variable)? redactVariable;

  /// How many values exporting [rules] would mask.
  int redactedCount(List<DioLensSimulationRule> rules) =>
      SimulationTransfer.redactedCount(
        rules,
        redactHeader: redactHeader ?? (_) => false,
        redactQuery: redactQuery ?? (_) => false,
        redactVariable: redactVariable,
      );

  /// [rules] as an export file.
  DioLensExportFile export(
    List<DioLensSimulationRule> rules, {
    bool includeFiles = true,
    DateTime? now,
  }) {
    final at = now ?? DateTime.now();
    final text = SimulationTransfer.encode(
      rules,
      exportedAt: at,
      includeFiles: includeFiles,
      redactHeader: redactHeader,
      redactQuery: redactQuery,
      redactVariable: redactVariable,
      dioLensVersion: dioLensVersion,
    );
    return DioLensExportFile(
      format: DioLensExportFormat.json,
      fileName: SimulationTransfer.fileName(at),
      bytes: utf8.encode(text),
      requestCount: 0,
      createdAt: at,
      kind: DioLensExportKind.simulations,
      ruleCount: rules.length,
    );
  }
}
