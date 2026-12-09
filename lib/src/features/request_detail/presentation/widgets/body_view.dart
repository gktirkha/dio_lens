import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/clipboard_utils.dart';
import '../../../../core/widgets/keep_alive.dart';
import '../../../../theme/dio_lens_theme.dart';
import 'json_tree_view.dart';
import 'key_value_box.dart';

/// A request or response body, rendered by content type: form data as key/value
/// rows, text as raw text, anything else as JSON with a Pretty / Raw toggle.
class BodyView extends StatelessWidget {
  /// Creates the body view.
  const BodyView({
    super.key,
    required this.body,
    required this.contentType,
    required this.emptyLabel,
    this._copyBody,
  });

  /// Decoded body: map, list, string or null.
  final Object? body;

  final Object? _copyBody;

  /// What Copy copies: [body] unless a differently masked copy was given.
  Object? get copyBody => _copyBody ?? body;

  /// MIME type of the body.
  final String? contentType;

  /// Shown when [body] is null, e.g. "No request body."
  final String emptyLabel;

  /// [value] as indented JSON for reading: a line break inside a string, such
  /// as in a GraphQL query, starts a new line instead of showing as `\n`.
  /// Not always valid JSON; Copy copies the encoded form.
  static String readableJson(Object? value) =>
      const JsonEncoder.withIndent('  ')
          .convert(value)
          .replaceAllMapped(
            _escape,
            (m) => m[1] == null || m[1] == 'n' ? '\n' : m[0]!,
          );

  /// A `\r\n` or `\n` escape in encoded JSON, or any other escape, matched
  /// whole so an escaped backslash before `n` (`\\n`) stays as it is.
  static final _escape = RegExp(r'\\r\\n|\\(.)');

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final body = this.body;
    final type = (contentType ?? '').toLowerCase();

    if (body == null) {
      return Text(
        emptyLabel,
        style: TextStyle(fontSize: 12.5, color: theme.textFaint),
      );
    }
    final isForm =
        type.contains('x-www-form-urlencoded') ||
        type.contains('multipart/form-data');
    if (isForm && body is Map) {
      final copy = copyBody;
      final entries = [
        for (final e in body.entries)
          KeyValueEntry(
            '${e.key}',
            '${e.value}',
            copyText: copy is Map ? '${copy[e.key]}' : null,
          ),
      ];
      return KeyValueBox(title: 'Form data', entries: entries);
    }
    if (type.startsWith('text/') || body is String) {
      String asText(Object? b) =>
          b is String ? b : const JsonEncoder.withIndent('  ').convert(b);
      final text = asText(body);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Toolbar(
            leading: Text(
              'PLAIN TEXT',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.33,
                color: theme.textFaint,
              ),
            ),
            copyText: asText(copyBody),
          ),
          const SizedBox(height: 10),
          _RawBox(text: text),
        ],
      );
    }
    return _JsonBody(body: body, copyBody: copyBody);
  }
}

class _JsonBody extends StatefulWidget {
  const _JsonBody({required this.body, required this.copyBody});

  final Object body;
  final Object? copyBody;

  @override
  State<_JsonBody> createState() => _JsonBodyState();
}

class _JsonBodyState extends State<_JsonBody>
    with AutomaticKeepAliveClientMixin, KeepAliveOnceChanged {
  bool _pretty = true;
  String get _raw => BodyView.readableJson(widget.body);

  String get _copyRaw =>
      const JsonEncoder.withIndent('  ').convert(widget.copyBody);

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Toolbar(
          leading: _PrettyRawToggle(
            pretty: _pretty,
            onChanged: (pretty) {
              markChanged();
              setState(() => _pretty = pretty);
            },
          ),
          copyText: _copyRaw,
          readableCopyText: BodyView.readableJson(widget.copyBody),
        ),
        const SizedBox(height: 10),
        _pretty ? JsonTreeView(value: widget.body) : _RawBox(text: _raw),
      ],
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.leading,
    required this.copyText,
    this.readableCopyText,
  });

  final Widget leading;

  /// What a tap on Copy copies.
  final String copyText;

  /// What a double tap on Copy copies: the body with line breaks inside
  /// strings shown as new lines. Ignored when it is the same as [copyText].
  final String? readableCopyText;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final readable = readableCopyText;
    Widget copy = OutlinedButton.icon(
      onPressed: () => copyToClipboard(context, copyText, label: 'Body'),
      icon: const Icon(Icons.content_copy_rounded, size: 13),
      label: const Text('Copy'),
      style: OutlinedButton.styleFrom(
        foregroundColor: theme.textMuted,
        backgroundColor: theme.surface2,
        side: BorderSide(color: theme.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        minimumSize: const Size(0, 28),
        visualDensity: VisualDensity.compact,
        textStyle: Theme.of(context).textTheme.labelMedium
            ?.copyWith(fontSize: 11.5, fontWeight: FontWeight.w600),
      ),
    );
    if (readable != null && readable != copyText) {
      // A double tap wins over the button's tap, so a single tap waits for
      // the double-tap window before copying.
      copy = Tooltip(
        message: 'Double-tap to copy with line breaks',
        child: GestureDetector(
          onDoubleTap: () => copyToClipboard(
            context,
            readable,
            label: 'Body with line breaks',
          ),
          child: copy,
        ),
      );
    }
    return Row(children: [leading, const Spacer(), copy]);
  }
}

class _PrettyRawToggle extends StatelessWidget {
  const _PrettyRawToggle({required this.pretty, required this.onChanged});

  final bool pretty;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    Widget option(String label, bool value) {
      final selected = pretty == value;
      return Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? theme.accent : theme.surface2,
          child: InkWell(
            onTap: () => onChanged(value),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? theme.onAccent : theme.textMuted,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.border),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [option('Pretty', true), option('Raw', false)],
      ),
    );
  }
}

class _RawBox extends StatelessWidget {
  const _RawBox({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.surface2.withValues(alpha: 0.4),
        border: Border.all(color: theme.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: SelectableText(
        text,
        textDirection: TextDirection.ltr,
        style: theme.monoTextStyle.copyWith(fontSize: 12, height: 1.6),
      ),
    );
  }
}
