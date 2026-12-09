import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../theme/dio_lens_theme.dart';
import '../../../settings/domain/entities/dio_lens_settings.dart';
import '../../domain/entities/dio_lens_simulation_rule.dart';
import '../../domain/utils/simulation_labels.dart';
import 'simulation_widgets.dart';

/// Status chips grouped by class, a Custom code, and Keep real where the
/// server is called.
class SimulationStatusPicker extends StatefulWidget {
  /// Creates the picker; [status] null means Keep real.
  const SimulationStatusPicker({
    super.key,
    required this.status,
    required this.onChanged,
    required this.allowKeepReal,
    this.errorsFirst = false,
    this.onPendingChanged,
  });

  /// Called with true while Custom is open without a valid code, so Save can
  /// wait for one.
  final ValueChanged<bool>? onPendingChanged;

  /// The picked code; null keeps the real one.
  final int? status;

  /// Picks a code, or null for Keep real.
  final ValueChanged<int?> onChanged;

  /// Whether Keep real is offered.
  final bool allowKeepReal;

  /// Lists the 4xx and 5xx chips first, for HTTP errors.
  final bool errorsFirst;

  /// The chips, by class.
  static const List<(String, List<int>)> groups = [
    ('2xx', [200, 201, 202, 204]),
    ('3xx', [301, 302, 304]),
    ('4xx', [400, 401, 403, 404, 409, 422, 429]),
    ('5xx', [500, 502, 503, 504]),
  ];

  @override
  State<SimulationStatusPicker> createState() => _SimulationStatusPickerState();
}

class _SimulationStatusPickerState extends State<SimulationStatusPicker> {
  late final TextEditingController _custom = TextEditingController(
    text: _isChip(widget.status) ? '' : '${widget.status ?? ''}',
  );
  late bool _customOpen = widget.status != null && !_isChip(widget.status);

  static bool _isChip(int? code) =>
      code != null &&
      SimulationStatusPicker.groups.any((g) => g.$2.contains(code));

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  int? get _customValue => int.tryParse(_custom.text.trim());

  bool _pending = false;

  void _reportPending() {
    final pending = _customOpen && (_customValue == null || _customInvalid);
    if (pending == _pending) return;
    _pending = pending;
    widget.onPendingChanged?.call(pending);
  }

  bool get _customInvalid {
    final v = _customValue;
    return _custom.text.trim().isNotEmpty && (v == null || v < 100 || v > 599);
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reportPending();
    });
    final theme = DioLensTheme.of(context);
    final groups = widget.errorsFirst
        ? [
            ...SimulationStatusPicker.groups.skip(2),
            ...SimulationStatusPicker.groups.take(2),
          ]
        : SimulationStatusPicker.groups;
    final status = widget.status;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.allowKeepReal)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                _Chip(
                  label: 'Keep real',
                  selected: status == null && !_customOpen,
                  color: theme.accent,
                  onTap: () {
                    setState(() => _customOpen = false);
                    widget.onChanged(null);
                  },
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    'Whatever the server returns',
                    style: TextStyle(fontSize: 11.5, color: theme.textFaint),
                  ),
                ),
              ],
            ),
          ),
        for (final (label, codes) in groups)
          _Group(
            label: label,
            children: [
              for (final code in codes)
                _Chip(
                  label: '$code',
                  selected: status == code && !_customOpen,
                  color: _statusColor(theme, code),
                  onTap: () {
                    setState(() => _customOpen = false);
                    widget.onChanged(code);
                  },
                ),
            ],
          ),
        _Group(
          label: 'Other',
          children: [
            _Chip(
              label: 'Custom',
              selected: _customOpen,
              color: theme.text,
              onTap: () {
                setState(() => _customOpen = true);
                if (_customValue case final v? when !_customInvalid) {
                  widget.onChanged(v);
                }
              },
            ),
          ],
        ),
        if (_customOpen) ...[
          const SizedBox(height: 4),
          TextField(
            controller: _custom,
            autofocus: _custom.text.isEmpty,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            style: theme.monoTextStyle.copyWith(fontSize: 14),
            decoration: InputDecoration(
              isDense: true,
              hintText: '418',
              errorText: _customInvalid ? 'Use a code from 100 to 599' : null,
            ),
            onChanged: (_) {
              setState(() {});
              if (_customValue case final v? when !_customInvalid) {
                widget.onChanged(v);
              }
            },
          ),
        ],
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: theme.surface2,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            _customOpen && (_customValue == null || _customInvalid)
                ? 'Type a code from 100 to 599'
                : status == null
                ? 'Keep real · whatever the server returns'
                : '$status ${statusReason(status)}',
            style: theme.monoTextStyle.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: theme.text,
            ),
          ),
        ),
      ],
    );
  }

  static Color _statusColor(DioLensTheme theme, int code) => switch (code) {
    < 300 => theme.success,
    < 400 => theme.redirect,
    < 500 => theme.warning,
    _ => theme.danger,
  };
}

class _Group extends StatelessWidget {
  const _Group({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 38,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                label,
                style: theme.monoTextStyle.copyWith(
                  fontSize: 10.5,
                  color: theme.textFaint,
                ),
              ),
            ),
          ),
          Expanded(child: Wrap(spacing: 6, runSpacing: 6, children: children)),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? color.withValues(alpha: 0.16) : theme.surface2,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: selected ? color : theme.border,
            width: selected ? 1.4 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Text(
              label,
              style: theme.monoTextStyle.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Usual casing and a sample value of well-known headers, by lower-case
/// name.
const Map<String, (String, String)> _knownHeaders = {
  'www-authenticate': ('WWW-Authenticate', 'Bearer realm="api"'),
  'retry-after': ('Retry-After', '30'),
  'etag': ('ETag', '"v42"'),
  'last-modified': ('Last-Modified', 'Wed, 25 Nov 2026 09:00:00 GMT'),
  'location': ('Location', '/v1/new-location'),
  'set-cookie': ('Set-Cookie', 'session=expired; Path=/'),
  'cache-control': ('Cache-Control', 'no-store'),
  'content-type': ('Content-Type', 'application/json'),
  'content-encoding': ('Content-Encoding', 'gzip'),
  'x-request-id': ('X-Request-Id', 'sim-7f3a'),
  'x-ratelimit-remaining': ('X-RateLimit-Remaining', '0'),
  'authorization': ('Authorization', 'Bearer <token>'),
  'accept-language': ('Accept-Language', 'ar'),
  'accept': ('Accept', 'application/json'),
  'user-agent': ('User-Agent', 'Dio/5.4.0'),
  'x-app-version': ('X-App-Version', '3.2.0'),
  'cookie': ('Cookie', 'session=abc'),
};

/// (name, sample value) for each of [names]: known headers get their usual
/// casing and a sample value; others are kept as typed, with no value.
List<(String, String)> headerSuggestions(List<String> names) => [
  for (final n in names)
    if (n.trim().isNotEmpty)
      _knownHeaders[n.trim().toLowerCase()] ?? (n.trim(), ''),
];

/// Suggested response headers: those that matter for [status] first, then
/// [common] (the `suggestedResponseHeaders` setting).
List<(String, String)> suggestedHeaders(
  int? status, {
  List<String> common = DioLensSettings.defaultSuggestedResponseHeaders,
}) {
  final forStatus = switch (status) {
    401 => ['WWW-Authenticate'],
    429 || 503 => ['Retry-After'],
    304 => ['ETag', 'Last-Modified'],
    final s? when s >= 300 && s < 400 => ['Location'],
    _ => const <String>[],
  };
  final seen = <String>{};
  return [
    for (final h in headerSuggestions([...forStatus, ...common]))
      if (seen.add(h.$1.toLowerCase())) h,
  ];
}

/// What a [SimulationHeaderEditor] edits.
enum SimulationEditKind {
  /// Response headers.
  response,

  /// Request headers.
  request,

  /// Query parameters.
  query,

  /// GraphQL variables; values are JSON.
  variables,
}

/// Header or query edits of a rule: one row per edit, with Set, Add or
/// Remove, plus suggestions.
class SimulationHeaderEditor extends StatefulWidget {
  /// Creates the editor.
  const SimulationHeaderEditor({
    super.key,
    required this.edits,
    required this.onChanged,
    this.status,
    this.madeUp = false,
    this.autoHeaders = const {},
    this.kind = SimulationEditKind.response,
    this.suggestions,
    this.original = const {},
    this.isRedacted,
    this.warningFor,
  });

  /// Suggested names, as (name, sample value); null uses the defaults.
  final List<(String, String)>? suggestions;

  /// The values the app or server sent, offered for Remove and Edit.
  final Map<String, String> original;

  /// Whether a name's value is masked on screen.
  final bool Function(String name)? isRedacted;

  /// A warning shown under an edit, e.g. a Content-Type that doesn't match
  /// the body.
  final String? Function(DioLensHeaderEdit edit)? warningFor;

  /// Response headers, request headers or query parameters.
  final SimulationEditKind kind;

  /// The edits.
  final List<DioLensHeaderEdit> edits;

  /// Called with the new edits.
  final ValueChanged<List<DioLensHeaderEdit>> onChanged;

  /// The rule's status, for suggestions.
  final int? status;

  /// Whether the response is made up (otherwise edits apply on top of the
  /// real headers).
  final bool madeUp;

  /// Headers Dio Lens adds itself to a made-up response.
  final Map<String, String> autoHeaders;

  @override
  State<SimulationHeaderEditor> createState() => _SimulationHeaderEditorState();
}

class _SimulationHeaderEditorState extends State<SimulationHeaderEditor> {
  final List<(TextEditingController, TextEditingController)> _fields = [];

  @override
  void initState() {
    super.initState();
    for (final e in widget.edits) {
      _fields.add(_controllers(e));
    }
  }

  (TextEditingController, TextEditingController) _controllers(
    DioLensHeaderEdit e,
  ) => (
    TextEditingController(text: e.name),
    TextEditingController(text: e.value),
  );

  @override
  void dispose() {
    for (final (a, b) in _fields) {
      a.dispose();
      b.dispose();
    }
    super.dispose();
  }

  void _update(int i, DioLensHeaderEdit edit) {
    final edits = [...widget.edits];
    edits[i] = edit;
    widget.onChanged(edits);
  }

  bool _originalOpen = false;

  void _add(
    String name,
    String value, {
    DioLensHeaderOp op = DioLensHeaderOp.set,
  }) {
    final edit = DioLensHeaderEdit(name: name, value: value, op: op);
    setState(() => _fields.add(_controllers(edit)));
    widget.onChanged([...widget.edits, edit]);
  }

  void _remove(int i) {
    final (a, b) = _fields.removeAt(i);
    a.dispose();
    b.dispose();
    setState(() {});
    widget.onChanged([...widget.edits]..removeAt(i));
  }

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final kind = widget.kind;
    final noun = switch (kind) {
      SimulationEditKind.query => 'parameter',
      SimulationEditKind.variables => 'variable',
      _ => 'header',
    };
    final used = {for (final e in widget.edits) e.name.toLowerCase()};
    final suggestions = [
      for (final s
          in widget.suggestions ??
              switch (kind) {
                SimulationEditKind.response => suggestedHeaders(widget.status),
                SimulationEditKind.request => headerSuggestions(
                  DioLensSettings.defaultSuggestedRequestHeaders,
                ),
                SimulationEditKind.query ||
                SimulationEditKind.variables => const <(String, String)>[],
              })
        if (!used.contains(s.$1.toLowerCase())) s,
    ];
    final edited = {
      for (final e in widget.edits)
        if (e.name.trim().isNotEmpty) e.name.trim().toLowerCase(),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(switch (kind) {
          SimulationEditKind.response =>
            widget.madeUp
                ? 'Sent with the made-up response'
                : 'Changes on top of what the server sends',
          SimulationEditKind.request =>
            'Changes on top of what the app sends, including headers added '
                'by its interceptors',
          SimulationEditKind.query =>
            'Changes on top of the query the app sends',
          SimulationEditKind.variables =>
            'Changes on top of the variables the app sends. Values are JSON: '
                '5, true, "text", {"a": 1}; anything else is sent as text',
        }, style: TextStyle(fontSize: 12, color: theme.textFaint)),
        const SizedBox(height: 10),
        for (final MapEntry(:key, :value) in widget.autoHeaders.entries)
          _AutoRow(
            name: key,
            value: value,
            overridden: widget.edits.any(
              (e) =>
                  e.enabled &&
                  e.op == DioLensHeaderOp.set &&
                  e.name.trim().toLowerCase() == key.toLowerCase(),
            ),
            onOverride: () =>
                _add(key, RegExp(r'^\d+$|/').hasMatch(value) ? value : ''),
          ),
        for (var i = 0; i < widget.edits.length; i++)
          _EditRow(
            key: ObjectKey(_fields[i]),
            edit: widget.edits[i],
            name: _fields[i].$1,
            value: _fields[i].$2,
            noun: noun,
            warning: widget.warningFor?.call(widget.edits[i]),
            onChanged: (e) => _update(i, e),
            onDelete: () => _remove(i),
          ),
        const SizedBox(height: 4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => _add('', ''),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text('Add $noun'),
          ),
        ),
        if (widget.original.isNotEmpty) ...[
          InkWell(
            onTap: () => setState(() => _originalOpen = !_originalOpen),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  AnimatedRotation(
                    turns: _originalOpen ? 0.25 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: theme.textMuted,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      switch (kind) {
                        SimulationEditKind.query => 'Original',
                        SimulationEditKind.variables => 'Original variables',
                        _ => 'Original headers',
                      },
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: theme.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${widget.original.length}',
                    style: TextStyle(fontSize: 11.5, color: theme.textFaint),
                  ),
                ],
              ),
            ),
          ),
          if (_originalOpen)
            for (final MapEntry(:key, :value) in widget.original.entries)
              _OriginalRow(
                name: key,
                value: value,
                masked: widget.isRedacted?.call(key) ?? false,
                edited: edited.contains(key.toLowerCase()),
                onRemove: () => _add(key, '', op: DioLensHeaderOp.remove),
                onEdit: () => _add(
                  key,
                  (widget.isRedacted?.call(key) ?? false) ? '' : value,
                ),
              ),
        ],
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'SUGGESTED',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: theme.textFaint,
            ),
          ),
          const SizedBox(height: 6),
          for (final (name, sample) in suggestions)
            InkWell(
              onTap: () => _add(name, sample),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                child: Row(
                  children: [
                    Icon(Icons.add_rounded, size: 16, color: theme.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        name,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.ltr,
                        style: theme.monoTextStyle.copyWith(
                          fontSize: 12.5,
                          color: theme.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _AutoRow extends StatelessWidget {
  const _AutoRow({
    required this.name,
    required this.value,
    required this.overridden,
    required this.onOverride,
  });

  final String name;
  final String value;
  final bool overridden;
  final VoidCallback onOverride;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Semantics(
      button: !overridden,
      label: overridden
          ? '$name is overridden'
          : '$name is automatic. Override',
      excludeSemantics: true,
      child: Material(
        color: theme.surface2,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: theme.border),
          borderRadius: BorderRadius.circular(9),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: overridden ? null : onOverride,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: theme.surface3,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'auto',
                    style: TextStyle(fontSize: 10, color: theme.textFaint),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$name: $value',
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.ltr,
                    style: theme.monoTextStyle.copyWith(
                      fontSize: 12,
                      color: theme.textMuted,
                      decoration: overridden
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  overridden ? 'Overridden' : 'Override',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: overridden ? theme.textFaint : theme.accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).withBottomGap(6);
  }
}

extension on Widget {
  Widget withBottomGap(double gap) => Padding(
    padding: EdgeInsets.only(bottom: gap),
    child: this,
  );
}

class _OriginalRow extends StatelessWidget {
  const _OriginalRow({
    required this.name,
    required this.value,
    required this.masked,
    required this.edited,
    required this.onRemove,
    required this.onEdit,
  });

  final String name;
  final String value;
  final bool masked;
  final bool edited;
  final VoidCallback onRemove;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 4, 6),
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border.all(color: theme.border),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  textDirection: TextDirection.ltr,
                  style: theme.monoTextStyle.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.text,
                  ),
                ),
                Text(
                  masked ? '[REDACTED]' : value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: theme.monoTextStyle.copyWith(
                    fontSize: 11.5,
                    color: theme.textFaint,
                  ),
                ),
              ],
            ),
          ),
          if (edited)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                'Changed',
                style: TextStyle(fontSize: 11.5, color: theme.textFaint),
              ),
            )
          else ...[
            TextButton(
              onPressed: onRemove,
              style: TextButton.styleFrom(foregroundColor: theme.danger),
              child: Text('Remove', semanticsLabel: 'Remove $name'),
            ),
            TextButton(
              onPressed: onEdit,
              child: Text('Edit', semanticsLabel: 'Edit $name'),
            ),
          ],
        ],
      ),
    );
  }
}

class _EditRow extends StatelessWidget {
  const _EditRow({
    super.key,
    required this.edit,
    required this.name,
    required this.value,
    required this.onChanged,
    required this.onDelete,
    this.noun = 'header',
    this.warning,
  });

  final String? warning;
  final String noun;
  final DioLensHeaderEdit edit;
  final TextEditingController name;
  final TextEditingController value;
  final ValueChanged<DioLensHeaderEdit> onChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final remove = edit.op == DioLensHeaderOp.remove;
    final opColor = switch (edit.op) {
      DioLensHeaderOp.set => theme.textMuted,
      DioLensHeaderOp.add => theme.accent,
      DioLensHeaderOp.remove => theme.danger,
    };
    final fieldStyle = theme.monoTextStyle.copyWith(
      fontSize: 12.5,
      color: theme.text,
      decoration: remove ? TextDecoration.lineThrough : null,
      decorationColor: theme.danger,
    );
    return Opacity(
      opacity: edit.enabled ? 1 : 0.55,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(4, 4, 8, 8),
        decoration: BoxDecoration(
          color: theme.surface2,
          border: Border.all(color: theme.border),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Delete $noun',
                  visualDensity: VisualDensity.compact,
                  onPressed: onDelete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: theme.danger,
                  ),
                ),
                Checkbox(
                  value: edit.enabled,
                  visualDensity: VisualDensity.compact,
                  onChanged: (v) => onChanged(edit.copyWith(enabled: v)),
                ),
                Tooltip(
                  message: 'Set, Add or Remove',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: () => onChanged(
                      edit.copyWith(
                        op:
                            DioLensHeaderOp.values[(edit.op.index + 1) %
                                DioLensHeaderOp.values.length],
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: opColor.withValues(alpha: 0.6),
                        ),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        switch (edit.op) {
                          DioLensHeaderOp.set => 'Set',
                          DioLensHeaderOp.add => 'Add',
                          DioLensHeaderOp.remove => 'Remove',
                        },
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: opColor,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    autocorrect: false,
                    smartQuotesType: SmartQuotesType.disabled,
                    smartDashesType: SmartDashesType.disabled,
                    controller: name,
                    style: fieldStyle,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      isDense: true,
                      hintText: 'Name',
                    ),
                    onChanged: (v) => onChanged(edit.copyWith(name: v)),
                  ),
                ),
              ],
            ),
            if (!remove)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 12),
                child: TextField(
                  autocorrect: false,
                  smartQuotesType: SmartQuotesType.disabled,
                  smartDashesType: SmartDashesType.disabled,
                  controller: value,
                  style: fieldStyle,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    isDense: true,
                    hintText: 'Value',
                  ),
                  onChanged: (v) => onChanged(edit.copyWith(value: v)),
                ),
              ),
            if (warning case final w?)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 12, top: 6),
                child: SimulationNote(w, warning: true),
              ),
            if (!remove && edit.value == DioLensSimulationRule.redactedValue)
              const Padding(
                padding: EdgeInsetsDirectional.only(start: 12, top: 6),
                child: SimulationNote(
                  'This value was redacted on export. Fill it in before '
                  'turning the rule on.',
                  warning: true,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
