import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/dio_lens_icon_button.dart';
import '../../../../core/widgets/dio_lens_sheet_route.dart';
import '../../../../theme/dio_lens_theme.dart';
import '../../../../theme/dio_lens_theme_scope.dart';
import '../../../settings/presentation/widgets/settings_widgets.dart';
import '../../../share/domain/entities/dio_lens_share_content.dart';
import '../../data/dio_lens_simulation_store.dart';
import '../../data/simulation_transfer.dart';
import '../../domain/entities/dio_lens_file_pick.dart';
import '../../domain/entities/dio_lens_simulation_rule.dart';
import '../../domain/utils/simulation_labels.dart';
import '../widgets/simulation_body_editor.dart';
import '../widgets/simulation_widgets.dart';

/// Which rules an export holds.
enum SimulationExportScope {
  /// Every rule.
  all,

  /// Rules that are on.
  active,

  /// Rules picked in selection mode.
  selected,

  /// One rule.
  one,
}

Future<T?> _showSheet<T>(BuildContext context, Widget child) {
  final themeController = DioLensThemeScope.controllerOf(context);
  final mode = DioLensThemeScope.modeOf(context);
  return Navigator.of(context).push(
    DioLensSheetRoute<T>(
      barrierLabel: MaterialLocalizations.of(context).scrimLabel,
      builder: (_) => DioLensThemeScope(
        controller: themeController,
        mode: mode,
        child: child,
      ),
    ),
  );
}

/// Opens the export sheet; completes with true once something was exported.
Future<bool> showSimulationExport(
  BuildContext context, {
  required DioLensSimulationStore store,
  SimulationExportScope scope = SimulationExportScope.all,
  List<String> selected = const [],
  String? ruleId,
}) async =>
    await _showSheet<bool>(
      context,
      SimulationExportSheet(
        store: store,
        scope: scope,
        selected: selected,
        ruleId: ruleId,
      ),
    ) ??
    false;

/// Opens the import sheet; completes with the ids imported.
Future<List<String>> showSimulationImport(
  BuildContext context, {
  required DioLensSimulationStore store,
}) async =>
    await _showSheet<List<String>>(
      context,
      SimulationImportSheet(store: store),
    ) ??
    const [];

class _Frame extends StatelessWidget {
  const _Frame({
    required this.title,
    required this.body,
    this.subtitle,
    this.footer,
    this.closeLabel = 'Close',
  });

  final String title;
  final String? subtitle;
  final Widget body;
  final Widget? footer;
  final String closeLabel;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final height = MediaQuery.sizeOf(context).height;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: keyboard > 0 ? height - keyboard : height * 0.9,
        ),
        child: Material(
          color: theme.surface,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: theme.border),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 8),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: theme.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: theme.text,
                            ),
                          ),
                          if (subtitle case final s?)
                            Text(
                              s,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: theme.textFaint,
                              ),
                            ),
                        ],
                      ),
                    ),
                    DioLensIconButton(
                      icon: Icons.close_rounded,
                      tooltip: closeLabel,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  child: body,
                ),
              ),
              if (footer case final f?)
                Container(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    10,
                    16,
                    12 + MediaQuery.paddingOf(context).bottom,
                  ),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: theme.border)),
                  ),
                  child: f,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

ButtonStyle _primary(DioLensTheme theme) => FilledButton.styleFrom(
  backgroundColor: theme.accent,
  foregroundColor: theme.onAccent,
  minimumSize: const Size(0, 44),
);

ButtonStyle _secondary(DioLensTheme theme) => OutlinedButton.styleFrom(
  foregroundColor: theme.text,
  backgroundColor: theme.surface2,
  side: BorderSide(color: theme.border),
  minimumSize: const Size(0, 44),
);

void _snack(BuildContext context, String text) =>
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          duration: const Duration(milliseconds: 1600),
        ),
      );

/// Exports rules: what to export, files on or off, then Save file, Copy
/// JSON or Share.
class SimulationExportSheet extends StatefulWidget {
  /// Creates the sheet.
  const SimulationExportSheet({
    super.key,
    required this.store,
    this.scope = SimulationExportScope.all,
    this.selected = const [],
    this.ruleId,
  });

  /// The rules.
  final DioLensSimulationStore store;

  /// What is exported at first.
  final SimulationExportScope scope;

  /// Ids picked in selection mode.
  final List<String> selected;

  /// The rule of [SimulationExportScope.one].
  final String? ruleId;

  @override
  State<SimulationExportSheet> createState() => _SimulationExportSheetState();
}

class _SimulationExportSheetState extends State<SimulationExportSheet> {
  late SimulationExportScope _scope = widget.scope;
  bool _files = true;

  List<DioLensSimulationRule> _rules(SimulationExportScope scope) {
    final all = widget.store.state.value.rules;
    return switch (scope) {
      SimulationExportScope.all => all,
      SimulationExportScope.active => [
        for (final r in all)
          if (r.enabled) r,
      ],
      SimulationExportScope.selected => [
        for (final r in all)
          if (widget.selected.contains(r.id)) r,
      ],
      SimulationExportScope.one => [
        for (final r in all)
          if (r.id == widget.ruleId) r,
      ],
    };
  }

  Future<void> _do(String action) async {
    final tools = widget.store.tools;
    final rules = _rules(_scope);
    final file = tools.export(rules, includeFiles: _files);
    final label = '${rules.length} ${rules.length == 1 ? 'rule' : 'rules'}';
    final messenger = ScaffoldMessenger.maybeOf(context);
    final navigator = Navigator.of(context);
    switch (action) {
      case 'save':
        await tools.onExport?.call(file);
      case 'share':
        await tools.onShare?.call(
          DioLensShareContent(
            subject: 'Dio Lens simulations · $label',
            text: file.text,
          ),
        );
      default:
        await Clipboard.setData(ClipboardData(text: file.text));
    }
    navigator.pop(true);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(switch (action) {
            'save' => 'Exported $label',
            'share' => 'Shared $label',
            _ => 'Copied $label',
          }),
          duration: const Duration(milliseconds: 1600),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final tools = widget.store.tools;
    final rules = _rules(_scope);
    final fileBytes = rules.fold<int>(0, (n, r) => n + r.fileBytes);
    final redacted = tools.redactedCount(rules);
    final preview = tools.export(rules, includeFiles: _files);
    final n = rules.length;
    return _Frame(
      title: 'Export simulations',
      closeLabel: 'Close export',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SimulationSectionLabel('What to export'),
          if (_scope == SimulationExportScope.one)
            SimulationChoiceCard(
              title: rules.isEmpty ? 'Rule' : rules.first.name,
              subtitle: 'One rule',
              icon: Icons.science_outlined,
              selected: true,
              onTap: () {},
            )
          else
            SimulationSegmented<SimulationExportScope>(
              options: [
                SimulationExportScope.all,
                SimulationExportScope.active,
                if (widget.scope == SimulationExportScope.selected)
                  SimulationExportScope.selected,
              ],
              selected: _scope,
              labelOf: (s) =>
                  '${switch (s) {
                    SimulationExportScope.all => 'All',
                    SimulationExportScope.active => 'Active',
                    SimulationExportScope.selected => 'Selected',
                    SimulationExportScope.one => 'One',
                  }} (${_rules(s).length})',
              onChanged: (s) => setState(() => _scope = s),
            ),
          if (fileBytes > 0) ...[
            const SizedBox(height: 8),
            SettingsRow(
              title: 'Include files · ${FormatUtils.bytes(fileBytes)}',
              description: _files
                  ? 'File contents are stored in the JSON'
                  : 'Files are listed by name; choose them again after '
                        'importing',
              control: DioLensSwitch(
                value: _files,
                semanticLabel: 'Include files',
                onChanged: (v) => setState(() => _files = v),
              ),
            ),
          ],
          if (redacted > 0)
            SimulationNote(
              '$redacted ${redacted == 1 ? 'value' : 'values'} will be '
              'exported as [REDACTED]',
            ),
          const SizedBox(height: 10),
          Text(
            '${preview.fileName} · $n ${n == 1 ? 'rule' : 'rules'} · '
            '${FormatUtils.bytes(preview.bytes.length)}',
            textDirection: TextDirection.ltr,
            style: theme.monoTextStyle.copyWith(
              fontSize: 11.5,
              color: theme.textMuted,
            ),
          ),
        ],
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (tools.onExport != null) ...[
            FilledButton.icon(
              style: _primary(theme),
              onPressed: n == 0 ? null : () => _do('save'),
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Save file'),
            ),
            const SizedBox(height: 8),
          ],
          if (tools.onExport == null)
            FilledButton.icon(
              style: _primary(theme),
              onPressed: n == 0 ? null : () => _do('copy'),
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copy JSON'),
            )
          else
            OutlinedButton.icon(
              style: _secondary(theme),
              onPressed: n == 0 ? null : () => _do('copy'),
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copy JSON'),
            ),
          if (tools.onShare != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: _secondary(theme),
              onPressed: n == 0 ? null : () => _do('share'),
              icon: const Icon(Icons.ios_share_rounded, size: 18),
              label: const Text('Share'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Imports rules in two steps: a source (paste or a file from the app's
/// picker), then a preview with a status per rule.
class SimulationImportSheet extends StatefulWidget {
  /// Creates the sheet.
  const SimulationImportSheet({super.key, required this.store});

  /// Where the rules go.
  final DioLensSimulationStore store;

  @override
  State<SimulationImportSheet> createState() => _SimulationImportSheetState();
}

class _SimulationImportSheetState extends State<SimulationImportSheet> {
  final TextEditingController _text = TextEditingController();
  bool _fromFile = false;
  bool _waiting = false;
  String? _error;
  String _source = 'Pasted JSON';

  SimulationImportPreview? _preview;
  final List<bool> _checked = [];
  DioLensImportConflict _conflict = DioLensImportConflict.replace;
  final Map<String, TextEditingController> _hostTo = {};
  final Set<String> _replaceHost = {};
  bool _turnOn = false;

  DioLensSimulationStore get _store => widget.store;

  @override
  void dispose() {
    _text.dispose();
    for (final c in _hostTo.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _load(String text, String source) {
    try {
      final raw = SimulationTransfer.decode(text);
      final preview = SimulationTransfer.preview(
        raw,
        existing: _store.state.value.rules,
        maxFileBytes: _store.tools.maxFileBytes,
      );
      setState(() {
        _error = null;
        _source = source;
        _preview = preview;
        _checked
          ..clear()
          ..addAll(preview.rows.map((r) => r.checkedByDefault));
        for (final h in preview.hosts) {
          _hostTo.putIfAbsent(h, TextEditingController.new);
        }
      });
    } on FormatException catch (e) {
      setState(
        () => _error = source == 'Pasted JSON'
            ? e.message
            : '$source: ${e.message}',
      );
    }
  }

  Future<void> _pickFile() async {
    final picker = _store.tools.pickFile;
    if (picker == null) return;
    setState(() {
      _waiting = true;
      _error = null;
    });
    try {
      final files = await picker(
        const DioLensFilePickRequest(contentTypes: ['application/json']),
      );
      if (!mounted) return;
      setState(() => _waiting = false);
      if (files.isEmpty) return;
      final f = files.first;
      final String text;
      try {
        text = utf8.decode(f.bytes);
      } on FormatException {
        setState(() => _error = '${f.name}: Not a text file');
        return;
      }
      _load(text, f.name);
    } catch (error, stack) {
      debugPrint('DioLens: the app\'s file picker failed: $error\n$stack');
      if (mounted) {
        setState(() {
          _waiting = false;
          _error = "Couldn't read the file";
        });
      }
    }
  }

  int get _count {
    final p = _preview;
    if (p == null) return 0;
    var n = 0;
    for (var i = 0; i < p.rows.length; i++) {
      final row = p.rows[i];
      if (!_checked[i] || row.kind == SimulationImportKind.invalid) continue;
      if (row.kind != SimulationImportKind.added &&
          _conflict == DioLensImportConflict.skip) {
        continue;
      }
      n++;
    }
    return n;
  }

  void _import() {
    final p = _preview!;
    final rules = <DioLensSimulationRule>[];
    var skipped = 0;
    for (var i = 0; i < p.rows.length; i++) {
      final row = p.rows[i];
      if (row.kind == SimulationImportKind.invalid) continue;
      if (_checked[i]) {
        rules.add(row.rule);
      } else {
        skipped++;
      }
    }
    final result = _store.importRules(
      rules,
      conflict: _conflict,
      enable: _turnOn,
      skipped: skipped,
      hosts: {
        for (final h in _replaceHost)
          if (_hostTo[h]!.text.trim().isNotEmpty) h: _hostTo[h]!.text.trim(),
      },
    );
    final messenger = ScaffoldMessenger.maybeOf(context);
    Navigator.of(context).pop(result.ids);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Imported ${result.imported}'
            '${result.skipped > 0 ? ' · ${result.skipped} skipped' : ''}',
          ),
          duration: const Duration(milliseconds: 1800),
        ),
      );
  }

  @override
  Widget build(BuildContext context) =>
      _preview == null ? _sourceStep(context) : _previewStep(context);

  Widget _sourceStep(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final canPick = _store.tools.pickFile != null;
    return _Frame(
      title: 'Import simulations',
      subtitle: 'Step 1 of 2 · Source',
      closeLabel: 'Close import',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          SimulationChoiceCard(
            title: 'Paste JSON',
            subtitle: 'From the clipboard or typed in',
            icon: Icons.content_paste_rounded,
            selected: !_fromFile,
            onTap: () => setState(() {
              _fromFile = false;
              _error = null;
            }),
          ),
          Opacity(
            opacity: canPick ? 1 : 0.5,
            child: SimulationChoiceCard(
              title: 'Choose file',
              subtitle: "Through the app's file picker",
              icon: Icons.insert_drive_file_outlined,
              selected: _fromFile,
              onTap: canPick
                  ? () => setState(() {
                      _fromFile = true;
                      _error = null;
                    })
                  : () {},
            ),
          ),
          if (!canPick) const SimulationNote(noFilePickerNote),
          if (!_fromFile) ...[
            const SimulationFieldLabel('Exported JSON'),
            TextField(
              autocorrect: false,
              smartQuotesType: SmartQuotesType.disabled,
              smartDashesType: SmartDashesType.disabled,
              controller: _text,
              minLines: 7,
              maxLines: 12,
              textDirection: TextDirection.ltr,
              style: theme.monoTextStyle.copyWith(fontSize: 12),
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Paste the exported JSON',
              ),
              onChanged: (_) => setState(() => _error = null),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () async {
                  final data = await Clipboard.getData(Clipboard.kTextPlain);
                  final text = data?.text ?? '';
                  if (!context.mounted) return;
                  if (text.isEmpty) {
                    _snack(context, 'The clipboard is empty');
                    return;
                  }
                  setState(() {
                    _text.text = text;
                    _error = null;
                  });
                },
                icon: const Icon(Icons.content_paste_rounded, size: 17),
                label: const Text('Paste from clipboard'),
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: _secondary(theme),
              onPressed: _waiting ? null : _pickFile,
              icon: _waiting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_rounded, size: 18),
              label: Text(
                _waiting ? 'Waiting for file…' : 'Choose a .json file',
              ),
            ),
          ],
          if (_error case final e?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: theme.danger,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      e,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: theme.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      footer: _fromFile
          ? null
          : FilledButton(
              style: _primary(theme),
              onPressed: _text.text.trim().isEmpty
                  ? null
                  : () => _load(_text.text, 'Pasted JSON'),
              child: const Text('Preview'),
            ),
    );
  }

  Widget _previewStep(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final p = _preview!;
    final kinds = {for (final k in SimulationImportKind.values) k: 0};
    var attention = 0;
    for (final r in p.rows) {
      kinds[r.kind] = kinds[r.kind]! + 1;
      if (r.kind != SimulationImportKind.invalid && r.rule.needsAttention) {
        attention++;
      }
    }
    final total = p.rows.length;
    final counts = [
      '$total ${total == 1 ? 'rule' : 'rules'}',
      if (kinds[SimulationImportKind.added]! > 0)
        '${kinds[SimulationImportKind.added]} new',
      if (kinds[SimulationImportKind.replaces]! > 0)
        '${kinds[SimulationImportKind.replaces]} '
            '${kinds[SimulationImportKind.replaces] == 1 ? 'replaces' : 'replace'}',
      if (kinds[SimulationImportKind.same]! > 0)
        '${kinds[SimulationImportKind.same]} same',
      if (attention > 0)
        '$attention ${attention == 1 ? 'needs' : 'need'} attention',
      if (kinds[SimulationImportKind.invalid]! > 0)
        '${kinds[SimulationImportKind.invalid]} invalid',
    ];
    final suggestions = <String>{
      for (final r in _store.state.value.rules) ...[
        r.match.host,
        if (r.request.redirects) r.request.redirectHost,
      ],
    };
    final n = _count;
    return _Frame(
      title: 'Import simulations',
      subtitle: 'Step 2 of 2 · Preview',
      closeLabel: 'Close import',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          Text(
            _source,
            textDirection: TextDirection.ltr,
            style: theme.monoTextStyle.copyWith(
              fontSize: 12,
              color: theme.text,
            ),
          ),
          Text(
            counts.join(' · '),
            style: TextStyle(fontSize: 11.5, color: theme.textFaint),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < p.rows.length; i++)
            _ImportRow(
              row: p.rows[i],
              checked: _checked[i],
              onChanged: (v) => setState(() => _checked[i] = v),
            ),
          if (kinds[SimulationImportKind.replaces]! > 0) ...[
            const SimulationFieldLabel('If a rule already exists'),
            SimulationSegmented<DioLensImportConflict>(
              options: DioLensImportConflict.values,
              selected: _conflict,
              labelOf: (c) => switch (c) {
                DioLensImportConflict.replace => 'Replace',
                DioLensImportConflict.keepBoth => 'Keep both',
                DioLensImportConflict.skip => 'Skip',
              },
              onChanged: (c) => setState(() => _conflict = c),
            ),
          ],
          if (p.hosts.isNotEmpty) ...[
            const SimulationSectionLabel('Replace host'),
            for (final host in p.hosts)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      host,
                      textDirection: TextDirection.ltr,
                      style: theme.monoTextStyle.copyWith(
                        fontSize: 12.5,
                        color: theme.text,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SimulationSegmented<bool>(
                      options: const [false, true],
                      selected: _replaceHost.contains(host),
                      labelOf: (r) => r ? 'Replace' : 'Use as is',
                      onChanged: (r) => setState(
                        () => r
                            ? _replaceHost.add(host)
                            : _replaceHost.remove(host),
                      ),
                    ),
                    if (_replaceHost.contains(host)) ...[
                      const SizedBox(height: 6),
                      TextField(
                        autocorrect: false,
                        smartQuotesType: SmartQuotesType.disabled,
                        smartDashesType: SmartDashesType.disabled,
                        controller: _hostTo[host],
                        keyboardType: TextInputType.url,
                        textDirection: TextDirection.ltr,
                        style: theme.monoTextStyle.copyWith(fontSize: 13),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: 'api.dev.example.com',
                          labelText: 'Replace $host with',
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final s in suggestions)
                            if (s != host && s.isNotEmpty)
                              ChoiceChip(
                                label: Text(s),
                                visualDensity: VisualDensity.compact,
                                selected: _hostTo[host]!.text == s,
                                onSelected: (_) =>
                                    setState(() => _hostTo[host]!.text = s),
                              ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
          ],
          SettingsRow(
            title: 'Turn on imported rules',
            description: 'Rules that need attention stay off',
            control: DioLensSwitch(
              value: _turnOn,
              semanticLabel: 'Turn on imported rules',
              onChanged: (v) => setState(() => _turnOn = v),
            ),
          ),
        ],
      ),
      footer: Row(
        children: [
          OutlinedButton.icon(
            style: _secondary(theme),
            onPressed: () => setState(() => _preview = null),
            icon: const Icon(Icons.chevron_left_rounded, size: 18),
            label: const Text('Back'),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton(
              style: _primary(theme),
              onPressed: n == 0 ? null : _import,
              child: Text('Import $n ${n == 1 ? 'rule' : 'rules'}'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImportRow extends StatelessWidget {
  const _ImportRow({
    required this.row,
    required this.checked,
    required this.onChanged,
  });

  final SimulationImportRow row;
  final bool checked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final rule = row.rule;
    final invalid = row.kind == SimulationImportKind.invalid;
    Widget chip(String text, Color color) => Container(
      margin: const EdgeInsetsDirectional.only(end: 6, top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
    return Opacity(
      opacity: invalid ? 0.6 : (checked ? 1 : 0.7),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(4, 6, 10, 10),
        decoration: BoxDecoration(
          color: theme.surface2,
          border: Border.all(
            color: invalid ? theme.danger.withValues(alpha: 0.4) : theme.border,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: !invalid && checked,
              semanticLabel: 'Import ${rule.name}',
              onChanged: invalid ? null : (v) => onChanged(v ?? false),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  Text(
                    rule.name.isEmpty ? rule.id : rule.name,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: theme.text,
                    ),
                  ),
                  if (!invalid)
                    Wrap(
                      children: [
                        for (final c in simulationChips(rule))
                          chip(c, theme.simulation),
                      ],
                    ),
                  const SizedBox(height: 4),
                  Text(
                    rule.match.label,
                    textDirection: TextDirection.ltr,
                    style: theme.monoTextStyle.copyWith(
                      fontSize: 11.5,
                      color: theme.textMuted,
                    ),
                  ),
                  Wrap(
                    children: [
                      switch (row.kind) {
                        SimulationImportKind.added => chip(
                          'New',
                          theme.success,
                        ),
                        SimulationImportKind.replaces => chip(
                          'Replaces “${row.existingName}”',
                          theme.warning,
                        ),
                        SimulationImportKind.same => chip(
                          'Same as existing',
                          theme.textMuted,
                        ),
                        SimulationImportKind.invalid => chip(
                          'Invalid',
                          theme.danger,
                        ),
                      },
                      if (!invalid && rule.needsAttention)
                        chip(
                          'Needs attention: '
                          '${rule.redactedValues > 0 ? 'redacted value' : 'file missing'}',
                          theme.warning,
                        ),
                    ],
                  ),
                  if (invalid)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        row.reason,
                        style: TextStyle(fontSize: 12, color: theme.danger),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
