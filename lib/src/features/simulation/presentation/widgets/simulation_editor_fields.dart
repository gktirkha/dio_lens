import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../theme/dio_lens_theme.dart';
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

/// Suggested response headers: those that matter for [status] first, then
/// the common ones. Each is (name, hint, sample value).
List<(String, String, String)> suggestedHeaders(int? status) => [
  ...switch (status) {
    401 => const [
      (
        'WWW-Authenticate',
        'How the client should authenticate',
        'Bearer realm="api"',
      ),
    ],
    429 ||
    503 => const [('Retry-After', 'Seconds until the client may retry', '30')],
    304 => const [
      ('ETag', 'Version tag the client cached', '"v42"'),
      (
        'Last-Modified',
        'When the resource last changed',
        'Wed, 25 Nov 2026 09:00:00 GMT',
      ),
    ],
    final s? when s >= 300 && s < 400 => const [
      ('Location', 'Where the client is redirected', '/v1/new-location'),
    ],
    _ => const <(String, String, String)>[],
  },
  const (
    'Set-Cookie',
    'Sets a cookie on the client',
    'session=expired; Path=/',
  ),
  const ('Cache-Control', 'Caching rules', 'no-store'),
  const ('Content-Type', 'Overrides the automatic type', 'application/json'),
  const ('X-Request-Id', 'Trace id for this response', 'sim-7f3a'),
  const ('X-RateLimit-Remaining', 'Calls left in this window', '0'),
];

/// The response header edits of a rule: one row per edit, with Set, Add or
/// Remove, plus suggestions.
class SimulationHeaderEditor extends StatefulWidget {
  /// Creates the editor.
  const SimulationHeaderEditor({
    super.key,
    required this.edits,
    required this.onChanged,
    required this.status,
    required this.madeUp,
    this.autoHeaders = const {},
  });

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

  void _add(String name, String value) {
    setState(
      () => _fields.add(
        _controllers(DioLensHeaderEdit(name: name, value: value)),
      ),
    );
    widget.onChanged([
      ...widget.edits,
      DioLensHeaderEdit(name: name, value: value),
    ]);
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
    final used = {for (final e in widget.edits) e.name.toLowerCase()};
    final suggestions = [
      for (final s in suggestedHeaders(widget.status))
        if (!used.contains(s.$1.toLowerCase())) s,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.madeUp
              ? 'Sent with the made-up response'
              : 'Changes on top of what the server sends',
          style: TextStyle(fontSize: 12, color: theme.textFaint),
        ),
        const SizedBox(height: 10),
        for (final MapEntry(:key, :value) in widget.autoHeaders.entries)
          _AutoRow(name: key, value: value),
        for (var i = 0; i < widget.edits.length; i++)
          _EditRow(
            key: ObjectKey(_fields[i]),
            edit: widget.edits[i],
            name: _fields[i].$1,
            value: _fields[i].$2,
            onChanged: (e) => _update(i, e),
            onDelete: () => _remove(i),
          ),
        const SizedBox(height: 4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => _add('', ''),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add header'),
          ),
        ),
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
          for (final (name, hint, sample) in suggestions)
            InkWell(
              onTap: () => _add(name, sample),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                child: Row(
                  children: [
                    Icon(Icons.add_rounded, size: 16, color: theme.accent),
                    const SizedBox(width: 8),
                    Text(
                      name,
                      style: theme.monoTextStyle.copyWith(
                        fontSize: 12.5,
                        color: theme.text,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hint,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: theme.textFaint,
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
  const _AutoRow({required this.name, required this.value});

  final String name;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: theme.surface2,
        border: Border.all(color: theme.border),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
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
              ),
            ),
          ),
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
  });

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
                  tooltip: 'Delete header',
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
          ],
        ),
      ),
    );
  }
}

/// The body of a made-up response: a type, a mono editor with Format and
/// Validate, and "Use captured response".
class SimulationBodyEditor extends StatefulWidget {
  /// Creates the editor.
  const SimulationBodyEditor({
    super.key,
    required this.type,
    required this.text,
    required this.onChanged,
    this.allowNone = true,
    this.captured,
  });

  /// The body type.
  final DioLensSimulatedBodyType type;

  /// The body text.
  final String text;

  /// Called with the new type and text.
  final void Function(DioLensSimulatedBodyType type, String text) onChanged;

  /// Whether None is offered.
  final bool allowNone;

  /// The captured response body to start from, if any.
  final String? captured;

  @override
  State<SimulationBodyEditor> createState() => _SimulationBodyEditorState();
}

class _SimulationBodyEditorState extends State<SimulationBodyEditor> {
  late final TextEditingController _text = TextEditingController(
    text: widget.text,
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _set(String text) {
    _text.text = text;
    widget.onChanged(widget.type, text);
    setState(() {});
  }

  String? get _jsonError {
    if (widget.type != DioLensSimulatedBodyType.json) return null;
    final text = _text.text.trim();
    if (text.isEmpty) return null;
    try {
      jsonDecode(text);
      return null;
    } on FormatException catch (e) {
      return e.message;
    }
  }

  static String _template(DioLensSimulatedBodyType type) => switch (type) {
    DioLensSimulatedBodyType.json =>
      '{\n  "error": {\n    "message": "Something went wrong"\n  }\n}',
    DioLensSimulatedBodyType.html =>
      '<html><body><h1>Something went wrong</h1></body></html>',
    DioLensSimulatedBodyType.text => 'Something went wrong',
    DioLensSimulatedBodyType.none => '',
  };

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final types = [
      if (widget.allowNone) DioLensSimulatedBodyType.none,
      DioLensSimulatedBodyType.json,
      DioLensSimulatedBodyType.text,
      DioLensSimulatedBodyType.html,
    ];
    final error = _jsonError;
    final isJson = widget.type == DioLensSimulatedBodyType.json;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SimulationSegmented<DioLensSimulatedBodyType>(
          options: types,
          selected: widget.type,
          labelOf: (t) => switch (t) {
            DioLensSimulatedBodyType.none => 'None',
            DioLensSimulatedBodyType.json => 'JSON',
            DioLensSimulatedBodyType.text => 'Text',
            DioLensSimulatedBodyType.html => 'HTML',
          },
          onChanged: (t) {
            final text = _text.text.trim().isEmpty ? _template(t) : _text.text;
            _text.text = text;
            widget.onChanged(t, text);
            setState(() {});
          },
        ),
        if (widget.type != DioLensSimulatedBodyType.none) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (isJson)
                _ToolButton(
                  icon: Icons.format_align_left_rounded,
                  label: 'Format',
                  onTap: error != null || _text.text.trim().isEmpty
                      ? null
                      : () => _set(
                          const JsonEncoder.withIndent('  ')
                              .convert(jsonDecode(_text.text)),
                        ),
                ),
              if (widget.captured case final captured?)
                _ToolButton(
                  icon: Icons.content_copy_rounded,
                  label: 'Use captured response',
                  onTap: () => _set(captured),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: theme.surface2,
              border: Border.all(
                color: error != null ? theme.danger : theme.border,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: TextField(
              controller: _text,
              minLines: 5,
              maxLines: 14,
              keyboardType: TextInputType.multiline,
              textDirection: TextDirection.ltr,
              style: theme.monoTextStyle.copyWith(
                fontSize: 12.5,
                height: 1.45,
                color: theme.text,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                hintText: isJson
                    ? 'Paste JSON or tap Use captured response'
                    : 'Response body',
              ),
              onChanged: (t) {
                widget.onChanged(widget.type, t);
                setState(() {});
              },
            ),
          ),
          if (isJson && _text.text.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  error == null
                      ? Icons.check_rounded
                      : Icons.error_outline_rounded,
                  size: 15,
                  color: error == null ? theme.success : theme.danger,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    error == null ? 'Valid JSON' : 'Invalid JSON: $error',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: error == null ? theme.success : theme.danger,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 15),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: theme.textMuted,
        backgroundColor: theme.surface2,
        side: BorderSide(color: theme.border),
        minimumSize: const Size(0, 32),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
