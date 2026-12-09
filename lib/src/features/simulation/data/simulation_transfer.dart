import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../domain/entities/dio_lens_simulation_rule.dart';

/// What to do with an imported rule whose id already exists.
enum DioLensImportConflict {
  /// The import replaces the existing rule.
  replace,

  /// Both are kept: the import gets a new id and " (imported)" on its name.
  keepBoth,

  /// The existing rule is kept and the import skipped.
  skip,
}

/// What an import did.
@immutable
class DioLensImportResult {
  /// Creates a result.
  const DioLensImportResult({
    this.added = 0,
    this.replaced = 0,
    this.skipped = 0,
    this.invalid = const [],
    this.ids = const [],
  });

  /// Rules added as new.
  final int added;

  /// Existing rules replaced.
  final int replaced;

  /// Rules left out: unchecked, the same as an existing rule, or skipped on
  /// a conflict.
  final int skipped;

  /// Why each invalid rule could not be imported, e.g. `Status 799 is
  /// outside 100–599`.
  final List<String> invalid;

  /// Ids of the rules added or replaced.
  final List<String> ids;

  /// Rules added or replaced.
  int get imported => added + replaced;
}

/// How an imported rule relates to the existing ones.
enum SimulationImportKind {
  /// No rule with its id.
  added,

  /// Replaces the rule with the same id.
  replaces,

  /// Identical to the rule with the same id.
  same,

  /// Can't be imported; see [SimulationImportRow.reason].
  invalid,
}

/// One rule of an import preview.
@immutable
class SimulationImportRow {
  /// Creates a row.
  const SimulationImportRow({
    required this.rule,
    required this.kind,
    this.reason = '',
    this.existingName = '',
  });

  /// The rule as it would be imported.
  final DioLensSimulationRule rule;

  /// New, replaces, same or invalid.
  final SimulationImportKind kind;

  /// Why the rule is invalid.
  final String reason;

  /// Name of the rule it replaces or matches.
  final String existingName;

  /// Whether it is checked by default: new rules and replacements.
  bool get checkedByDefault =>
      kind == SimulationImportKind.added ||
      kind == SimulationImportKind.replaces;
}

/// A parsed import, before anything changes.
@immutable
class SimulationImportPreview {
  /// Creates a preview.
  const SimulationImportPreview({required this.rows, required this.hosts});

  /// One row per rule in the document.
  final List<SimulationImportRow> rows;

  /// Every host the valid rules match or redirect to, for "Replace host".
  final List<String> hosts;
}

/// Reads and writes the simulation rules document:
/// `{"format": 1, "kind": "dio_lens.simulations", "rules": [...]}`.
abstract final class SimulationTransfer {
  /// The document's `kind`.
  static const String kind = 'dio_lens.simulations';

  /// The format version written, and the newest one read.
  static const int format = 1;

  /// Documents larger than this are refused.
  static const int maxDocumentBytes = 20 * 1024 * 1024;

  /// `dio_lens_simulations_20261126_104200.json`.
  static String fileName(DateTime at) {
    String two(int n) => n.toString().padLeft(2, '0');
    return 'dio_lens_simulations_${at.year}${two(at.month)}${two(at.day)}_'
        '${two(at.hour)}${two(at.minute)}${two(at.second)}.json';
  }

  /// The JSON of one rule in an export: without hit counts, timestamps or
  /// the source request; header, query and GraphQL variable values masked
  /// where [redactHeader], [redactQuery] or [redactVariable] say so; file
  /// contents only with [includeFiles].
  static Map<String, dynamic> ruleJson(
    DioLensSimulationRule rule, {
    bool includeFiles = true,
    bool Function(String header)? redactHeader,
    bool Function(String param)? redactQuery,
    bool Function(String variable)? redactVariable,
  }) {
    DioLensHeaderEdit mask(DioLensHeaderEdit e, bool Function(String)? test) =>
        test != null &&
            e.op != DioLensHeaderOp.remove &&
            e.value.isNotEmpty &&
            test(e.name.trim())
        ? e.copyWith(value: DioLensSimulationRule.redactedValue)
        : e;
    rule = rule.trimmed;
    final masked = rule.copyWith(
      responseHeaders: [
        for (final e in rule.responseHeaders) mask(e, redactHeader),
      ],
      request: rule.request.copyWith(
        headers: [for (final e in rule.request.headers) mask(e, redactHeader)],
        query: [for (final e in rule.request.query) mask(e, redactQuery)],
        variables: [
          for (final e in rule.request.variables) mask(e, redactVariable),
        ],
      ),
    );
    final json = masked.toJson(withBytes: includeFiles)
      ..remove('hits')
      ..remove('last_fired_at')
      ..remove('created_at')
      ..remove('source_request_id');
    (json['limit'] as Map<String, dynamic>).remove('remaining');
    return json;
  }

  /// How many values an export would mask.
  static int redactedCount(
    List<DioLensSimulationRule> rules, {
    required bool Function(String header) redactHeader,
    required bool Function(String param) redactQuery,
    bool Function(String variable)? redactVariable,
  }) {
    var n = 0;
    bool counts(DioLensHeaderEdit e) =>
        e.op != DioLensHeaderOp.remove &&
        e.value.isNotEmpty &&
        e.value != DioLensSimulationRule.redactedValue;
    for (final r in rules) {
      for (final e in [...r.responseHeaders, ...r.request.headers]) {
        if (counts(e) && redactHeader(e.name)) n++;
      }
      for (final e in r.request.query) {
        if (counts(e) && redactQuery(e.name)) n++;
      }
      if (redactVariable != null) {
        for (final e in r.request.variables) {
          if (counts(e) && redactVariable(e.name.trim())) n++;
        }
      }
    }
    return n;
  }

  /// The export document, 2-space indented.
  static String encode(
    List<DioLensSimulationRule> rules, {
    required DateTime exportedAt,
    bool includeFiles = true,
    bool Function(String header)? redactHeader,
    bool Function(String param)? redactQuery,
    bool Function(String variable)? redactVariable,
    String? dioLensVersion,
  }) => const JsonEncoder.withIndent('  ').convert({
    'format': format,
    'kind': kind,
    'exportedAt': exportedAt.toUtc().toIso8601String(),
    'dioLensVersion': ?dioLensVersion,
    'rules': [
      for (final r in rules)
        ruleJson(
          r,
          includeFiles: includeFiles,
          redactHeader: redactHeader,
          redactQuery: redactQuery,
          redactVariable: redactVariable,
        ),
    ],
  });

  /// Reads [text]; throws a [FormatException] whose message is shown as is
  /// when it is not an importable document.
  static List<Map<String, dynamic>> decode(String text) {
    if (text.trim().isEmpty) {
      throw const FormatException('Paste the exported JSON');
    }
    if (utf8.encode(text).length > maxDocumentBytes) {
      throw const FormatException('The file is larger than 20 MB');
    }
    final Object? data;
    try {
      data = jsonDecode(text);
    } on FormatException catch (e) {
      final where = e.offset == null ? '' : ' at ${_position(text, e.offset!)}';
      throw FormatException('Invalid JSON$where');
    }
    if (data is! Map || data['kind'] != kind || data['rules'] is! List) {
      throw const FormatException('Not a Dio Lens simulations file');
    }
    final version = (data['format'] as num?)?.toInt() ?? 1;
    if (version > format) {
      throw FormatException(
        'Made by a newer Dio Lens (format $version); update to import it',
      );
    }
    return [
      for (final r in data['rules'] as List)
        if (r is Map) r.cast<String, dynamic>(),
    ];
  }

  static String _position(String text, int offset) {
    final before = text.substring(0, offset.clamp(0, text.length));
    final lines = before.split('\n');
    return 'line ${lines.length}, column ${lines.last.length + 1}';
  }

  /// A preview of importing [raw] next to [existing]; files larger than
  /// [maxFileBytes] are dropped and marked missing.
  static SimulationImportPreview preview(
    List<Map<String, dynamic>> raw, {
    required List<DioLensSimulationRule> existing,
    int? maxFileBytes,
  }) {
    final rows = <SimulationImportRow>[];
    final hosts = <String>[];
    for (final json in raw) {
      var rule = DioLensSimulationRule.fromJson(json);
      if (maxFileBytes != null) rule = _dropLargeFiles(rule, maxFileBytes);
      final reason = _invalidReason(json, rule);
      if (reason != null) {
        rows.add(
          SimulationImportRow(
            rule: rule,
            kind: SimulationImportKind.invalid,
            reason: reason,
          ),
        );
        continue;
      }
      DioLensSimulationRule? match;
      for (final r in existing) {
        if (r.id == rule.id) match = r;
      }
      final kind = match == null
          ? SimulationImportKind.added
          : _comparable(match) == _comparable(rule)
          ? SimulationImportKind.same
          : SimulationImportKind.replaces;
      rows.add(
        SimulationImportRow(
          rule: rule,
          kind: kind,
          existingName: match?.name ?? '',
        ),
      );
      for (final h in [rule.match.host, rule.request.redirectHost]) {
        if (h.isNotEmpty && !hosts.contains(h)) hosts.add(h);
      }
    }
    return SimulationImportPreview(rows: rows, hosts: hosts);
  }

  static String? _invalidReason(
    Map<String, dynamic> json,
    DioLensSimulationRule rule,
  ) {
    if (rule.id.isEmpty) return 'No id';
    if (rule.match.host.isEmpty) return 'No host to match';
    final behavior = json['behavior'];
    if (!DioLensSimulationBehavior.values.any((b) => b.name == behavior)) {
      return 'Unknown behavior "$behavior"';
    }
    final status = rule.statusCode;
    if (rule.behavior != DioLensSimulationBehavior.networkFailure &&
        status != null &&
        (status < 100 || status > 599)) {
      return 'Status $status is outside 100–599';
    }
    return null;
  }

  static DioLensSimulationRule _dropLargeFiles(
    DioLensSimulationRule rule,
    int limit,
  ) {
    DioLensFormFile fit(DioLensFormFile f) => f.size > limit && !f.isMissing
        ? DioLensFormFile(
            fileName: f.fileName,
            contentType: f.contentType,
            size: f.size,
          )
        : f;
    List<DioLensFormField> fields(List<DioLensFormField> list) => [
      for (final f in list)
        f.isFile ? f.copyWith(files: [for (final x in f.files) fit(x)]) : f,
    ];
    final body = rule.request.body;
    return rule.copyWith(
      formFields: fields(rule.formFields),
      bodyFile: rule.bodyFile == null ? null : fit(rule.bodyFile!),
      request: body == null
          ? null
          : rule.request.copyWith(
              body: body.copyWith(
                fields: fields(body.fields),
                file: body.file == null ? null : fit(body.file!),
              ),
            ),
    );
  }

  static String _comparable(DioLensSimulationRule rule) =>
      jsonEncode(ruleJson(rule)..remove('enabled'));

  /// The rule as imported: [hosts] maps old hosts to new ones; counters
  /// reset. It stays off when it needs attention.
  static DioLensSimulationRule prepare(
    DioLensSimulationRule rule, {
    required bool enabled,
    Map<String, String> hosts = const {},
    DateTime? now,
  }) {
    String swap(String h) {
      final to = hosts[h]?.trim() ?? '';
      return to.isEmpty ? h : to;
    }

    return rule.copyWith(
      match: rule.match.copyWith(host: swap(rule.match.host)),
      request: rule.request.redirects
          ? rule.request.copyWith(redirectHost: swap(rule.request.redirectHost))
          : null,
      enabled: enabled && !rule.needsAttention,
      hits: 0,
      createdAt: now ?? DateTime.now(),
      limit: rule.limit.copyWith(remaining: rule.limit.count),
    );
  }
}
