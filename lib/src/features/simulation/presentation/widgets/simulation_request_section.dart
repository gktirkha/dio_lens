import 'package:material_ui/material_ui.dart';

import '../../../../theme/dio_lens_theme.dart';
import '../../../settings/presentation/widgets/settings_widgets.dart';
import '../../data/simulation_tools.dart';
import '../../domain/entities/dio_lens_simulation_rule.dart';
import '../../domain/utils/simulation_labels.dart';
import 'simulation_body_editor.dart';
import 'simulation_editor_fields.dart';
import 'simulation_widgets.dart';
import '../../../../core/utils/http_methods.dart';

/// "Change the request": redirect, path, query, request headers, body and
/// method, with a before and after of the URL.
class SimulationRequestSection extends StatefulWidget {
  /// Creates the section.
  const SimulationRequestSection({
    super.key,
    required this.rewrite,
    required this.onChanged,
    required this.original,
    required this.method,
    required this.pathPattern,
    required this.madeUp,
    this.hostSuggestions = const [],
    this.tools = const SimulationTools(),
    this.requestHeaderSuggestions,
    this.originalHeaders = const {},
    this.originalQuery = const {},
    this.isRedacted,
  });

  /// Suggested request headers, as (name, sample value).
  final List<(String, String)>? requestHeaderSuggestions;

  /// Headers the app sent, offered for Remove and Edit.
  final Map<String, String> originalHeaders;

  /// Query parameters the app sent, offered for Remove and Edit.
  final Map<String, String> originalQuery;

  /// Whether a header's value is masked on screen.
  final bool Function(String name)? isRedacted;

  /// The changes.
  final DioLensRequestRewrite rewrite;

  /// Called with the new changes.
  final ValueChanged<DioLensRequestRewrite> onChanged;

  /// URL of the request the rule starts from.
  final Uri original;

  /// Method of that request.
  final String method;

  /// The rule's path pattern, for `$1` captures.
  final String pathPattern;

  /// Whether the rule answers without calling the server, so nothing is
  /// sent.
  final bool madeUp;

  /// Hosts offered for a redirect.
  final List<String> hostSuggestions;

  /// The app's file picker.
  final SimulationTools tools;

  @override
  State<SimulationRequestSection> createState() =>
      _SimulationRequestSectionState();
}

enum _RowKey { redirect, path, query, headers, body, method }

class _SimulationRequestSectionState extends State<SimulationRequestSection> {
  bool _open = false;
  final Set<_RowKey> _rows = {};

  late final TextEditingController _host = TextEditingController(
    text: widget.rewrite.redirectHost,
  );
  late final TextEditingController _port = TextEditingController(
    text: widget.rewrite.redirectPort?.toString() ?? '',
  );
  late final TextEditingController _from = TextEditingController(
    text: widget.rewrite.path.from,
  );
  late final TextEditingController _to = TextEditingController(
    text: widget.rewrite.path.to,
  );

  static const _methods = httpMethods;

  @override
  void initState() {
    super.initState();
    _open = !widget.rewrite.isEmpty;
  }

  @override
  void dispose() {
    _host.dispose();
    _port.dispose();
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  DioLensRequestRewrite get _rw => widget.rewrite;

  void _set(DioLensRequestRewrite rw) => widget.onChanged(rw);

  String _summary() {
    final rw = _rw;
    final bits = <String>[
      if (rw.redirects) 'Redirect → ${rw.redirectLabel}',
      if (rw.path.isActive) 'Path rewritten',
      if (enabledEdits(rw.query).length case final n when n > 0)
        '$n query ${n == 1 ? 'change' : 'changes'}',
      if (enabledEdits(rw.headers).length case final n when n > 0)
        '$n ${n == 1 ? 'header' : 'headers'} changed',
      if (rw.body != null) 'Body replaced',
      if (rw.method case final m? when m.isNotEmpty) 'Method → $m',
    ];
    return bits.isEmpty ? 'Add a change' : bits.join(' · ');
  }

  String _rowValue(_RowKey key) {
    final rw = _rw;
    return switch (key) {
      _RowKey.redirect =>
        rw.redirects ? '${rw.redirectScheme}://${rw.redirectLabel}' : '',
      _RowKey.path => rw.path.isActive ? rw.path.label : '',
      _RowKey.query => _count(enabledEdits(rw.query).length),
      _RowKey.headers => _count(enabledEdits(rw.headers).length),
      _RowKey.body => rw.body == null ? '' : 'Replace · ${rw.body!.type.label}',
      _RowKey.method =>
        rw.method == null ? '' : '${widget.method} → ${rw.method}',
    };
  }

  static String _count(int n) =>
      n == 0 ? '' : '$n ${n == 1 ? 'change' : 'changes'}';

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.surface2,
        border: Border.all(color: theme.border),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Change the request',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: widget.madeUp ? theme.textFaint : theme.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _summary(),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: theme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: _open ? 0.25 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: theme.textFaint,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (widget.madeUp)
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 0, 12, 4),
              child: SimulationNote(
                'Not sent: this rule answers without calling the server',
              ),
            ),
          if (_open) ...[
            for (final key in _RowKey.values) _row(theme, key),
            Padding(
              padding: const EdgeInsets.all(12),
              child: _Diff(
                original: widget.original,
                method: widget.method,
                rewrite: _rw,
                pattern: widget.pathPattern,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(DioLensTheme theme, _RowKey key) {
    final open = _rows.contains(key);
    final title = switch (key) {
      _RowKey.redirect => 'Redirect to',
      _RowKey.path => 'Path',
      _RowKey.query => 'Query parameters',
      _RowKey.headers => 'Request headers',
      _RowKey.body => 'Body',
      _RowKey.method => 'Method',
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: theme.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () =>
                setState(() => open ? _rows.remove(key) : _rows.add(key)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: LayoutBuilder(
                builder: (context, constraints) => Row(
                  children: [
                    // The title takes what it needs, up to 60% of the row,
                    // so large text can't push the arrow off the edge.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth * 0.6,
                      ),
                      child: Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: theme.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Takes the rest, so the arrow always sits at the end.
                    Expanded(
                      child: Text(
                        _rowValue(key),
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.ltr,
                        style: theme.monoTextStyle.copyWith(
                          fontSize: 11.5,
                          color: theme.accent,
                        ),
                      ),
                    ),
                    Icon(
                      open
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 20,
                      color: theme.textFaint,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: switch (key) {
                _RowKey.redirect => _redirect(theme),
                _RowKey.path => _path(theme),
                _RowKey.query => SimulationHeaderEditor(
                  edits: _rw.query,
                  kind: SimulationEditKind.query,
                  original: widget.originalQuery,
                  onChanged: (e) => _set(_rw.copyWith(query: e)),
                ),
                _RowKey.headers => SimulationHeaderEditor(
                  edits: _rw.headers,
                  kind: SimulationEditKind.request,
                  suggestions: widget.requestHeaderSuggestions,
                  original: widget.originalHeaders,
                  isRedacted: widget.isRedacted,
                  onChanged: (e) => _set(_rw.copyWith(headers: e)),
                ),
                _RowKey.body => _body(),
                _RowKey.method => _method(),
              },
            ),
        ],
      ),
    );
  }

  Widget _redirect(DioLensTheme theme) {
    final rw = _rw;
    final mono = theme.monoTextStyle.copyWith(fontSize: 13);
    final suggestions = <(String, String, int?)>[
      for (final h in widget.hostSuggestions)
        if (h != widget.original.host) ('https', h, null),
      ('http', 'localhost', 8080),
      ('http', '10.0.2.2', 8080),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SizedBox(
              width: 112,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SimulationFieldLabel('Scheme'),
                  SettingsSelect<String>(
                    value: rw.redirectScheme,
                    options: const ['https', 'http'],
                    labelOf: (s) => s,
                    onChanged: (s) => _set(rw.copyWith(redirectScheme: s)),
                    semanticLabel: 'Scheme',
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SimulationFieldLabel('Host'),
                  TextField(
                    autocorrect: false,
                    smartQuotesType: SmartQuotesType.disabled,
                    smartDashesType: SmartDashesType.disabled,
                    controller: _host,
                    keyboardType: TextInputType.url,
                    textDirection: TextDirection.ltr,
                    style: mono,
                    decoration: const InputDecoration(
                      isDense: true,
                      hintText: 'staging.example.com',
                    ),
                    onChanged: (v) => _set(rw.copyWith(redirectHost: v.trim())),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 70,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SimulationFieldLabel('Port'),
                  TextField(
                    autocorrect: false,
                    smartQuotesType: SmartQuotesType.disabled,
                    smartDashesType: SmartDashesType.disabled,
                    controller: _port,
                    keyboardType: TextInputType.number,
                    style: mono,
                    decoration: const InputDecoration(
                      isDense: true,
                      hintText: '443',
                    ),
                    onChanged: (v) {
                      final port = int.tryParse(v.trim());
                      _set(
                        port == null
                            ? rw.copyWith(clearRedirectPort: true)
                            : rw.copyWith(redirectPort: port),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (scheme, host, port) in suggestions)
              ChoiceChip(
                label: Text(port == null ? host : '$host:$port'),
                selected: rw.redirectHost == host && rw.redirectPort == port,
                visualDensity: VisualDensity.compact,
                onSelected: (_) {
                  _host.text = host;
                  _port.text = port?.toString() ?? '';
                  _set(
                    DioLensRequestRewrite(
                      redirectScheme: scheme,
                      redirectHost: host,
                      redirectPort: port,
                      path: rw.path,
                      query: rw.query,
                      headers: rw.headers,
                      body: rw.body,
                      method: rw.method,
                    ),
                  );
                },
              ),
          ],
        ),
        const SizedBox(height: 10),
        _Preview(
          label: 'Sends to',
          value: rw
              .applyToUri(widget.original, pattern: widget.pathPattern)
              .toString(),
        ),
        if (rw.redirects)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () {
                _host.clear();
                _port.clear();
                _set(
                  rw.copyWith(
                    redirectHost: '',
                    redirectScheme: 'https',
                    clearRedirectPort: true,
                  ),
                );
              },
              child: const Text('Remove redirect'),
            ),
          ),
      ],
    );
  }

  Widget _path(DioLensTheme theme) {
    final p = _rw.path;
    final whole = p.mode == DioLensPathRewriteMode.whole;
    final mono = theme.monoTextStyle.copyWith(fontSize: 13);
    Widget field(
      String label,
      TextEditingController c,
      String hint,
      ValueChanged<String> onChanged,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SimulationFieldLabel(label),
        TextField(
          autocorrect: false,
          smartQuotesType: SmartQuotesType.disabled,
          smartDashesType: SmartDashesType.disabled,
          controller: c,
          keyboardType: TextInputType.url,
          textDirection: TextDirection.ltr,
          style: mono,
          decoration: InputDecoration(isDense: true, hintText: hint),
          onChanged: onChanged,
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SimulationSegmented<DioLensPathRewriteMode>(
          options: DioLensPathRewriteMode.values,
          selected: p.mode,
          labelOf: (m) => m == DioLensPathRewriteMode.prefix
              ? 'Replace prefix'
              : 'Replace whole path',
          onChanged: (m) => _set(_rw.copyWith(path: p.copyWith(mode: m))),
        ),
        if (whole)
          field(
            'New path',
            _to,
            r'/v2/users/$1',
            (v) => _set(_rw.copyWith(path: p.copyWith(to: v.trim()))),
          )
        else
          Row(
            children: [
              Expanded(
                child: field(
                  'From',
                  _from,
                  '/v1/',
                  (v) => _set(_rw.copyWith(path: p.copyWith(from: v.trim()))),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: field(
                  'To',
                  _to,
                  '/v2/',
                  (v) => _set(_rw.copyWith(path: p.copyWith(to: v.trim()))),
                ),
              ),
            ],
          ),
        if (widget.pathPattern.contains('*'))
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              r'Use $1, $2… for the parts matched by *',
              style: TextStyle(fontSize: 11.5, color: theme.textFaint),
            ),
          ),
      ],
    );
  }

  Widget _body() {
    final body = _rw.body;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsRow(
          title: 'Replace body',
          description: "Send this body instead of the app's",
          control: DioLensSwitch(
            value: body != null,
            semanticLabel: 'Replace body',
            onChanged: (on) => _set(
              on
                  ? _rw.copyWith(body: const DioLensSimulatedBody())
                  : _rw.copyWith(clearBody: true),
            ),
          ),
        ),
        if (body != null)
          SimulationBodyEditor(
            body: body,
            tools: widget.tools,
            types: const [
              DioLensSimulatedBodyType.json,
              DioLensSimulatedBodyType.text,
              DioLensSimulatedBodyType.html,
              DioLensSimulatedBodyType.urlEncoded,
              DioLensSimulatedBodyType.multipart,
              DioLensSimulatedBodyType.file,
            ],
            fileHint: 'Choose a file to send as the request body',
            title: 'Request body',
            onChanged: (b) => _set(_rw.copyWith(body: b)),
          ),
      ],
    );
  }

  Widget _method() {
    const keep = '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SimulationFieldLabel('Send as'),
        SettingsSelect<String>(
          value: _rw.method ?? keep,
          options: [
            keep,
            for (final m in _methods)
              if (m != widget.method) m,
          ],
          labelOf: (m) => m == keep ? 'Keep ${widget.method}' : m,
          onChanged: (m) => _set(
            m == keep
                ? _rw.copyWith(clearMethod: true)
                : _rw.copyWith(method: m),
          ),
          semanticLabel: 'Send as',
        ),
      ],
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border.all(color: theme.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: theme.textFaint)),
          const SizedBox(height: 2),
          Text(
            value,
            textDirection: TextDirection.ltr,
            style: theme.monoTextStyle.copyWith(
              fontSize: 12,
              color: theme.text,
            ),
          ),
        ],
      ),
    );
  }
}

/// Original vs sent URL, with removed parts struck through and new ones
/// highlighted, plus header and body changes.
class _Diff extends StatelessWidget {
  const _Diff({
    required this.original,
    required this.method,
    required this.rewrite,
    required this.pattern,
  });

  final Uri original;
  final String method;
  final DioLensRequestRewrite rewrite;
  final String pattern;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final sent = rewrite.applyToUri(original, pattern: pattern);
    final newMethod = (rewrite.method ?? '').isEmpty ? method : rewrite.method!;
    final mono = theme.monoTextStyle.copyWith(
      fontSize: 11.5,
      height: 1.5,
      color: theme.text,
    );
    final del = mono.copyWith(
      color: theme.danger,
      decoration: TextDecoration.lineThrough,
      decorationColor: theme.danger,
    );
    final ins = mono.copyWith(
      color: theme.success,
      backgroundColor: theme.success.withValues(alpha: 0.12),
    );
    String origin(Uri u) =>
        '${u.scheme}://${u.host}${u.hasPort ? ':${u.port}' : ''}';
    List<InlineSpan> line(bool isNew) {
      InlineSpan part(String a, String b) => a == b
          ? TextSpan(text: a)
          : TextSpan(text: isNew ? b : a, style: isNew ? ins : del);
      final aq = DioLensRequestRewrite.queryPairs(original);
      final bq = DioLensRequestRewrite.queryPairs(sent);
      final mine = isNew ? bq : aq, other = isNew ? aq : bq;
      return [
        part(method, newMethod),
        const TextSpan(text: ' '),
        part(origin(original), origin(sent)),
        part(original.path, sent.path),
        if (mine.isNotEmpty) const TextSpan(text: '?'),
        for (var i = 0; i < mine.length; i++) ...[
          if (i > 0) const TextSpan(text: '&'),
          TextSpan(
            text: '${mine[i].$1}=${mine[i].$2}',
            style: other.contains(mine[i]) ? null : (isNew ? ins : del),
          ),
        ],
      ];
    }

    final extras = [
      for (final e in enabledEdits(rewrite.headers))
        e.op == DioLensHeaderOp.remove
            ? TextSpan(text: e.name, style: del)
            : TextSpan(text: '${e.name}: ${e.value}', style: ins),
      if (rewrite.body case final b?)
        TextSpan(text: 'Body replaced · ${b.type.label}', style: ins),
    ];
    Widget row(String label, List<InlineSpan> spans) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: theme.textFaint)),
          Text.rich(
            TextSpan(style: mono, children: spans),
            textDirection: TextDirection.ltr,
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border.all(color: theme.border),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row('Original', line(false)),
          row('Sent as', line(true)),
          for (final e in extras)
            Text.rich(
              TextSpan(style: mono, children: [e]),
              textDirection: TextDirection.ltr,
            ),
          if (rewrite.isEmpty)
            Text(
              'No changes yet: the request goes out as the app made it.',
              style: TextStyle(fontSize: 11.5, color: theme.textFaint),
            ),
        ],
      ),
    );
  }
}
