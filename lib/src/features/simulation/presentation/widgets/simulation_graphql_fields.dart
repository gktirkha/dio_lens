import 'package:material_ui/material_ui.dart';

import '../../../../theme/dio_lens_theme.dart';
import '../../../settings/presentation/widgets/settings_widgets.dart';
import '../../domain/entities/dio_lens_simulation_rule.dart';
import 'simulation_widgets.dart';

/// Error codes offered as chips: the ones Apollo Server and most GraphQL
/// servers use.
const List<String> graphqlErrorCodes = [
  'BAD_USER_INPUT',
  'UNAUTHENTICATED',
  'FORBIDDEN',
  'NOT_FOUND',
  'INTERNAL_SERVER_ERROR',
  'GRAPHQL_VALIDATION_FAILED',
];

/// The errors of a GraphQL mock response: message, code (with chips) and
/// path per error.
class SimulationGraphQLErrorsEditor extends StatefulWidget {
  /// Creates the editor.
  const SimulationGraphQLErrorsEditor({
    super.key,
    required this.errors,
    required this.onChanged,
  });

  /// The errors.
  final List<DioLensGraphQLError> errors;

  /// Called with the new list.
  final ValueChanged<List<DioLensGraphQLError>> onChanged;

  @override
  State<SimulationGraphQLErrorsEditor> createState() =>
      _SimulationGraphQLErrorsEditorState();
}

typedef _Fields = ({
  TextEditingController message,
  TextEditingController code,
  TextEditingController path,
});

class _SimulationGraphQLErrorsEditorState
    extends State<SimulationGraphQLErrorsEditor> {
  final List<_Fields> _fields = [];

  @override
  void initState() {
    super.initState();
    for (final e in widget.errors) {
      _fields.add(_controllers(e));
    }
  }

  @override
  void dispose() {
    for (final f in _fields) {
      f.message.dispose();
      f.code.dispose();
      f.path.dispose();
    }
    super.dispose();
  }

  static _Fields _controllers(DioLensGraphQLError e) => (
    message: TextEditingController(text: e.message),
    code: TextEditingController(text: e.code ?? ''),
    path: TextEditingController(text: e.path ?? ''),
  );

  void _update(int i, DioLensGraphQLError e) =>
      widget.onChanged([...widget.errors]..[i] = e);

  void _add() {
    const error = DioLensGraphQLError(message: '', code: 'BAD_USER_INPUT');
    setState(() => _fields.add(_controllers(error)));
    widget.onChanged([...widget.errors, error]);
  }

  void _remove(int i) {
    final f = _fields.removeAt(i);
    f.message.dispose();
    f.code.dispose();
    f.path.dispose();
    setState(() {});
    widget.onChanged([...widget.errors]..removeAt(i));
  }

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final mono = theme.monoTextStyle.copyWith(fontSize: 12.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.errors.isEmpty)
          Text(
            'No errors: the response carries only data',
            style: TextStyle(fontSize: 12, color: theme.textFaint),
          ),
        for (var i = 0; i < widget.errors.length; i++)
          Container(
            key: ObjectKey(_fields[i]),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(10, 6, 4, 10),
            decoration: BoxDecoration(
              color: theme.surface2,
              border: Border.all(color: theme.border),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Error ${i + 1}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: theme.textMuted,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove error',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: theme.textMuted,
                      ),
                      onPressed: () => _remove(i),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _fields[i].message,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'Message',
                        ),
                        onChanged: (v) =>
                            _update(i, widget.errors[i].copyWith(message: v)),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        autocorrect: false,
                        smartQuotesType: SmartQuotesType.disabled,
                        smartDashesType: SmartDashesType.disabled,
                        controller: _fields[i].code,
                        textDirection: TextDirection.ltr,
                        style: mono,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'Code',
                          hintText: 'None',
                        ),
                        onChanged: (v) =>
                            _update(i, widget.errors[i].copyWith(code: v)),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final code in graphqlErrorCodes)
                            _CodeChip(
                              code: code,
                              selected: widget.errors[i].code == code,
                              onTap: () {
                                _fields[i].code.text = code;
                                _update(
                                  i,
                                  widget.errors[i].copyWith(code: code),
                                );
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        autocorrect: false,
                        smartQuotesType: SmartQuotesType.disabled,
                        smartDashesType: SmartDashesType.disabled,
                        controller: _fields[i].path,
                        textDirection: TextDirection.ltr,
                        style: mono,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'Path',
                          hintText: 'user.posts.0',
                        ),
                        onChanged: (v) =>
                            _update(i, widget.errors[i].copyWith(path: v)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: _add,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add error'),
          ),
        ),
      ],
    );
  }
}

class _CodeChip extends StatelessWidget {
  const _CodeChip({
    required this.code,
    required this.selected,
    required this.onTap,
  });

  final String code;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            color: selected ? theme.graphqlBackground : theme.surface,
            border: Border.all(color: selected ? theme.graphql : theme.border),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            code,
            textDirection: TextDirection.ltr,
            style: theme.monoTextStyle.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: selected ? theme.graphql : theme.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

/// The GraphQL answer a mock response sends, read-only.
class SimulationGraphQLPreview extends StatelessWidget {
  /// Creates the preview.
  const SimulationGraphQLPreview({super.key, required this.rule});

  /// The rule whose answer is shown.
  final DioLensSimulationRule rule;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.surface2,
        border: Border.all(color: theme.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: SelectableText(
        rule.graphqlResponseBody(),
        textDirection: TextDirection.ltr,
        style: theme.monoTextStyle.copyWith(fontSize: 12, color: theme.text),
      ),
    );
  }
}

/// How a GraphQL rule re-sends the operation: keep, or a method plus URL or
/// body.
class SimulationGraphQLSendAs extends StatelessWidget {
  /// Creates the control.
  const SimulationGraphQLSendAs({
    super.key,
    required this.sendAs,
    required this.hasUploads,
    required this.onChanged,
  });

  /// The current choice; null keeps how the app sends it.
  final DioLensGraphQLSendAs? sendAs;

  /// Whether the request uploads files, which cannot go in the URL.
  final bool hasUploads;

  /// Called with the new choice.
  final ValueChanged<DioLensGraphQLSendAs?> onChanged;

  static const String _keep = 'Keep';

  @override
  Widget build(BuildContext context) {
    final a = sendAs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSelect<String>(
          value: a?.method ?? _keep,
          options: const [_keep, ...DioLensGraphQLSendAs.methods],
          labelOf: (m) => m == _keep ? 'Keep the app’s method' : m,
          semanticLabel: 'Send as method',
          onChanged: (m) => onChanged(
            m == _keep
                ? null
                : (a ?? const DioLensGraphQLSendAs()).copyWith(method: m),
          ),
        ),
        if (a != null) ...[
          const SizedBox(height: 8),
          SimulationSegmented<DioLensGraphQLTransport?>(
            options: [
              null,
              if (!hasUploads) DioLensGraphQLTransport.url,
              DioLensGraphQLTransport.body,
            ],
            selected: hasUploads ? DioLensGraphQLTransport.body : a.transport,
            labelOf: (t) => switch (t) {
              null =>
                'Default (${!hasUploads && a.effectiveTransport == DioLensGraphQLTransport.url ? 'URL' : 'Body'})',
              DioLensGraphQLTransport.url => 'In the URL',
              DioLensGraphQLTransport.body => 'In the body',
            },
            onChanged: (t) => onChanged(
              t == null
                  ? a.copyWith(clearTransport: true)
                  : a.copyWith(transport: t),
            ),
          ),
          const SizedBox(height: 6),
          SimulationNote(
            hasUploads
                ? 'Files are sent in the body: only the method changes'
                : a.effectiveTransport == DioLensGraphQLTransport.url
                ? 'The query, operation name and variables go in the URL, with '
                      'Apollo-Require-Preflight; no body is sent'
                : 'Sent as a JSON body; GraphQL parameters leave the URL',
          ),
        ],
      ],
    );
  }
}
