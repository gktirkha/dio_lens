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

/// Suggested request headers. Each is (name, hint, sample value).
const List<(String, String, String)> suggestedRequestHeaders = [
  ('Authorization', 'Credentials sent by the app', 'Bearer <token>'),
  ('Accept-Language', 'Preferred response language', 'ar'),
  ('Accept', 'Formats the app accepts', 'application/json'),
  ('User-Agent', 'Client identifier', 'Dio/5.4.0'),
  ('X-App-Version', 'App version header', '3.2.0'),
  ('Cookie', 'Cookies sent by the app', 'session=abc'),
];

/// What a [SimulationHeaderEditor] edits.
enum SimulationEditKind {
  /// Response headers.
  response,

  /// Request headers.
  request,

  /// Query parameters.
  query,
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
  });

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
    final kind = widget.kind;
    final noun = kind == SimulationEditKind.query ? 'parameter' : 'header';
    final used = {for (final e in widget.edits) e.name.toLowerCase()};
    final suggestions = [
      for (final s in switch (kind) {
        SimulationEditKind.response => suggestedHeaders(widget.status),
        SimulationEditKind.request => suggestedRequestHeaders,
        SimulationEditKind.query => const <(String, String, String)>[],
      })
        if (!used.contains(s.$1.toLowerCase())) s,
    ];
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
        }, style: TextStyle(fontSize: 12, color: theme.textFaint)),
        const SizedBox(height: 10),
        for (final MapEntry(:key, :value) in widget.autoHeaders.entries)
          _AutoRow(name: key, value: value),
        for (var i = 0; i < widget.edits.length; i++)
          _EditRow(
            key: ObjectKey(_fields[i]),
            edit: widget.edits[i],
            name: _fields[i].$1,
            value: _fields[i].$2,
            noun: noun,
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
    this.noun = 'header',
  });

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
