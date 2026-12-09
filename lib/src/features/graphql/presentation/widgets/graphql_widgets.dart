import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../../../core/enums/request_status_class.dart';
import '../../../../core/utils/clipboard_utils.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/dio_lens_tag.dart';
import '../../../../theme/dio_lens_theme.dart';
import '../../../request_detail/domain/entities/request_detail_entity.dart';
import '../../../request_detail/presentation/widgets/body_view.dart';
import '../../../request_detail/presentation/widgets/collapsible_section.dart';
import '../../../request_detail/presentation/widgets/key_value_box.dart';
import '../../../request_detail/presentation/widgets/overview_widgets.dart';
import '../../domain/entities/graphql_info_entity.dart';
import '../../domain/entities/graphql_payload.dart';
import '../../domain/entities/graphql_result.dart';
import '../../domain/utils/graphql_document.dart';

/// The marker next to a GraphQL request's HTTP status: `GQL`, `PARTIAL ×n`,
/// `GQL ERROR ×n` or `NOT GQL`.
class GraphQLTag extends StatelessWidget {
  /// Creates the tag.
  const GraphQLTag({
    super.key,
    this.status,
    this.errorCount = 0,
    this.long = false,
  });

  /// The response's GraphQL status; null shows the plain `GQL` marker.
  final GraphQLStatus? status;

  /// Errors in the response, shown as `×n` past one.
  final int errorCount;

  /// Spelled out (`GraphQL error`) for headers, short (`GQL ERROR`) for rows.
  final bool long;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final times = errorCount > 1 ? ' ×$errorCount' : '';
    final (label, fg, bg) = switch (status) {
      GraphQLStatus.invalid => (
        long ? 'Not GraphQL' : 'NOT GQL',
        theme.danger,
        theme.dangerBackground,
      ),
      GraphQLStatus.error => (
        '${long ? 'GraphQL error' : 'GQL ERROR'}$times',
        theme.danger,
        theme.dangerBackground,
      ),
      GraphQLStatus.partial => (
        '${long ? 'Partial' : 'PARTIAL'}$times',
        theme.warning,
        theme.warningBackground,
      ),
      _ => (long ? 'GraphQL' : 'GQL', theme.graphql, theme.graphqlBackground),
    };
    final problem = status?.hasProblems ?? false;
    return Semantics(
      label: switch (status) {
        GraphQLStatus.invalid => 'Not a GraphQL response',
        GraphQLStatus.error => 'GraphQL errors, no data',
        GraphQLStatus.partial => 'Data with GraphQL errors',
        _ => 'GraphQL',
      },
      excludeSemantics: true,
      child: DioLensTag(
        label: label,
        foreground: fg,
        background: bg,
        fontSize: 10.5,
        letterSpacing: 0.3,
        leading: problem
            ? Icon(Icons.error_outline_rounded, size: 12, color: fg)
            : null,
      ),
    );
  }
}

/// `query GetUser`: the type in the GraphQL color, then the name;
/// `anonymous` in italics when unnamed.
class GraphQLOperationText extends StatelessWidget {
  /// Creates the label.
  const GraphQLOperationText({
    super.key,
    required this.info,
    this.fontSize = 14,
    this.maxLines = 1,
    this.textAlign,
  });

  /// Alignment of the label, as for other left-to-right content.
  final TextAlign? textAlign;

  /// The operation shown.
  final GraphQLInfoEntity info;

  /// Size of the name; the type is a little smaller.
  final double fontSize;

  /// Lines before the name is cut.
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final mono = theme.monoTextStyle;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '${info.type} ',
            style: mono.copyWith(
              fontSize: fontSize - 2,
              fontWeight: FontWeight.w700,
              color: theme.graphql,
            ),
          ),
          TextSpan(
            text: info.name ?? 'anonymous',
            style: mono.copyWith(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              fontStyle: info.name == null ? FontStyle.italic : null,
              color: info.name == null ? theme.textMuted : theme.text,
            ),
          ),
        ],
      ),
      textDirection: TextDirection.ltr,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// One line describing a GraphQL result, such as `Partial: data with 1 error`.
String graphqlStatusText(GraphQLResult result) => result.summary;

/// The GraphQL box of the Overview tab: operation, result, error codes,
/// uploads, attempt, custom key names and how it was recognised.
class GraphQLOverviewBox extends StatelessWidget {
  /// Creates the box.
  const GraphQLOverviewBox({super.key, required this.request});

  /// A GraphQL request.
  final RequestDetailEntity request;

  @override
  Widget build(BuildContext context) {
    final info = request.graphql!;
    final result = request.graphqlResult;
    final payload = GraphQLPayload.read(
      uri: request.uri,
      body: request.requestBody,
      contentType: request.requestContentType,
      keys: info.keys,
    );
    final uploads = payload?.uploads ?? const <GraphQLUpload>[];
    final custom = info.keys.custom;
    final source = info.source == GraphQLSource.dioGraphql
        ? 'dio_graphql (request extras)'
        : 'Request shape${switch (payload?.transport) {
            GraphQLTransport.json => ' · JSON body',
            GraphQLTransport.text => ' · JSON in a text body',
            GraphQLTransport.form => ' · form fields',
            GraphQLTransport.multipart => ' · multipart operations + map',
            GraphQLTransport.url => ' · URL query',
            null => '',
          }}';
    return KeyValueBox(
      title: 'GraphQL',
      entries: [
        KeyValueEntry('Operation', info.label),
        if (result != null)
          KeyValueEntry('GraphQL result', graphqlStatusText(result)),
        if (result != null && result.errors.isNotEmpty)
          KeyValueEntry(
            'Error codes',
            result.errors.map((e) => e.code ?? '—').join(', '),
          ),
        if (uploads.isNotEmpty)
          KeyValueEntry(
            'Uploads',
            '${uploads.length} file${uploads.length == 1 ? '' : 's'} · '
                '${FormatUtils.bytes(uploads.fold<int>(0, (n, u) => n + (u.size ?? 0)))}',
          ),
        if (info.retries > 0)
          KeyValueEntry(
            'Attempt',
            'Retry #${info.retries} (resent by GqlInterceptor.retry)',
          ),
        if (custom.isNotEmpty)
          KeyValueEntry(
            'Key names',
            custom.entries.map((e) => '${e.key} → ${e.value}').join(' · '),
          ),
        KeyValueEntry('Detected from', source),
      ],
    );
  }
}

/// The GraphQL parts of the Request tab: document, variables and uploads; null
/// when the captured body or URL carries no readable document. [copy] is the
/// request as the clipboard may see it (variables masked for it).
List<Widget>? graphqlRequestSections(
  RequestDetailEntity request, {
  RequestDetailEntity? copy,
}) {
  final info = request.graphql;
  if (info == null) return null;
  GraphQLPayload? read(RequestDetailEntity r) => GraphQLPayload.read(
    uri: r.uri,
    body: r.requestBody,
    contentType: r.requestContentType,
    keys: info.keys,
  );
  final payload = read(request);
  if (payload == null) return null;
  final variables = payload.variables;
  final copyVariables = copy == null ? null : read(copy)?.variables;
  return [
    CollapsibleSection(
      title: 'Document',
      initiallyExpanded: true,
      trailingLabel: _lines(GraphQLDocument.format(payload.document)),
      child: GraphQLDocumentView(
        document: payload.document,
        transport: payload.transport,
      ),
    ),
    CollapsibleSection(
      title: 'Variables',
      initiallyExpanded: true,
      trailingLabel: _keys(variables),
      child: variables == null || variables.isEmpty
          ? const _Muted('No variables.')
          : BodyView(
              body: variables,
              copyBody: copyVariables,
              contentType: 'application/json',
              emptyLabel: 'No variables.',
            ),
    ),
    if (payload.uploads.isNotEmpty)
      KeyValueBox(
        title: 'Uploads',
        entries: [
          for (final u in payload.uploads)
            KeyValueEntry(
              u.part,
              '${u.filename ?? 'file'} · ${FormatUtils.bytes(u.size)} → '
              '${u.paths.join(', ')}',
            ),
        ],
      ),
  ];
}

/// The GraphQL parts of the Response tab: result line, errors, data and
/// extensions; null for other requests and while no result is known.
List<Widget>? graphqlResponseSections(RequestDetailEntity request) {
  final info = request.graphql;
  final result = request.graphqlResult;
  if (info == null || result == null) return null;
  final httpFailed = request.statusClass != RequestStatusClass.success;
  return [
    _StatusLine(
      result: result,
      suffix: httpFailed && result.errors.isNotEmpty
          ? ' · HTTP ${request.statusCode}'
          : '',
    ),
    if (result.errors.isNotEmpty) GraphQLErrorsBox(errors: result.errors),
    if (result.hasDataKey)
      CollapsibleSection(
        title: info.keys.data == 'data' ? 'Data' : 'Data (${info.keys.data})',
        initiallyExpanded: true,
        trailingLabel: result.data == null ? 'null' : _keys(result.data),
        child: result.data == null
            ? const _Muted('null')
            : BodyView(
                body: result.data,
                contentType: 'application/json',
                emptyLabel: 'null',
              ),
      ),
    if (result.extensions case final extensions?)
      CollapsibleSection(
        title: info.keys.extensions == 'extensions'
            ? 'Extensions'
            : 'Extensions (${info.keys.extensions})',
        initiallyExpanded: true,
        trailingLabel: _keys(extensions),
        child: BodyView(
          body: extensions,
          contentType: 'application/json',
          emptyLabel: 'None',
        ),
      ),
  ];
}

/// A GraphQL document, re-indented when sent on one line and highlighted,
/// with a Copy button.
class GraphQLDocumentView extends StatelessWidget {
  /// Creates the view.
  const GraphQLDocumentView({
    super.key,
    required this.document,
    this.transport,
  });

  /// The document as sent.
  final String document;

  /// How it was sent; URL and multipart are named in the toolbar.
  final GraphQLTransport? transport;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final mono = theme.monoTextStyle.copyWith(fontSize: 12.5, height: 1.5);
    Color colorOf(GraphQLTokenKind kind) => switch (kind) {
      GraphQLTokenKind.keyword => theme.graphql,
      GraphQLTokenKind.name => theme.text,
      GraphQLTokenKind.variable => theme.jsonNumber,
      GraphQLTokenKind.type => theme.jsonKey,
      GraphQLTokenKind.string => theme.jsonString,
      GraphQLTokenKind.punctuation => theme.textFaint,
      GraphQLTokenKind.plain => theme.textMuted,
    };
    final formatted = GraphQLDocument.format(document);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                switch (transport) {
                  GraphQLTransport.url => 'GRAPHQL · FROM URL',
                  GraphQLTransport.multipart => 'GRAPHQL · FROM OPERATIONS',
                  _ => 'GRAPHQL',
                },
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.33,
                  color: theme.textFaint,
                ),
              ),
            ),
            _CopyButton(text: document, label: 'Document'),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.surface2.withValues(alpha: 0.5),
            border: Border.all(color: theme.border),
            borderRadius: BorderRadius.circular(10),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SelectableText.rich(
              TextSpan(
                style: mono,
                children: [
                  for (final (text, kind) in GraphQLDocument.highlight(
                    formatted,
                  ))
                    TextSpan(
                      text: text,
                      style: TextStyle(
                        color: colorOf(kind),
                        fontWeight:
                            kind == GraphQLTokenKind.name ||
                                kind == GraphQLTokenKind.keyword
                            ? FontWeight.w600
                            : null,
                      ),
                    ),
                ],
              ),
              textDirection: TextDirection.ltr,
            ),
          ),
        ),
      ],
    );
  }
}

/// The errors of a GraphQL response: message, code, path and locations, with
/// Copy all.
class GraphQLErrorsBox extends StatelessWidget {
  /// Creates the box.
  const GraphQLErrorsBox({super.key, required this.errors});

  /// The errors shown.
  final List<GraphQLErrorEntity> errors;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final copyAll = const JsonEncoder.withIndent('  ').convert([
      for (final e in errors)
        {
          'message': e.message,
          if (e.code != null) 'code': e.code,
          if (e.path != null) 'path': e.path,
          if (e.locations.isNotEmpty)
            'locations': [
              for (final l in e.locations) {'line': l.line, 'column': l.column},
            ],
        },
    ]);
    final loc = theme.monoTextStyle.copyWith(
      fontSize: 11.5,
      height: 1.5,
      color: theme.textMuted,
    );
    Widget line(String label, String value) => Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '${label.toUpperCase()}  ',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 1,
              fontWeight: FontWeight.w500,
              color: theme.textFaint,
            ),
          ),
          TextSpan(text: value, style: loc),
        ],
      ),
      textDirection: TextDirection.ltr,
    );
    final radius = BorderRadius.circular(12);
    return Container(
      decoration: BoxDecoration(
        color: theme.surface2.withValues(alpha: 0.5),
        borderRadius: radius,
      ),
      // Painted over the content, so the title row does not hide the corners.
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: theme.border),
        borderRadius: radius,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 6, 4),
            decoration: BoxDecoration(
              color: theme.surface2.withValues(alpha: 0.7),
              border: Border(bottom: BorderSide(color: theme.border)),
            ),
            child: Row(
              children: [
                Expanded(child: OverviewLabel('Errors · ${errors.length}')),
                _CopyButton(text: copyAll, label: 'Errors', all: true),
              ],
            ),
          ),
          for (final (i, e) in errors.indexed)
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: BoxDecoration(
                border: i == 0
                    ? null
                    : Border(top: BorderSide(color: theme.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) => Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: SelectableText(
                            e.message,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: theme.text,
                            ),
                          ),
                        ),
                        if (e.code case final code?) ...[
                          const SizedBox(width: 8),
                          // A long code takes up to half the row and
                          // shortens; the message keeps the rest.
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: constraints.maxWidth * 0.5,
                            ),
                            child: DioLensTag(
                              label: code,
                              foreground: theme.danger,
                              background: theme.dangerBackground,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (e.pathText case final path?) ...[
                    const SizedBox(height: 6),
                    line('Path', path),
                  ],
                  if (e.locations.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    line(
                      'At',
                      'line:col ${e.locations.map((l) => '${l.line}:${l.column}').join(', ')}',
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.result, this.suffix = ''});

  final GraphQLResult result;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.surface2.withValues(alpha: 0.5),
        border: Border.all(color: theme.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          GraphQLTag(
            status: result.status,
            errorCount: result.errors.length,
            long: true,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${graphqlStatusText(result)}$suffix',
              style: TextStyle(fontSize: 12.5, color: theme.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _CopyButton extends StatelessWidget {
  const _CopyButton({
    required this.text,
    required this.label,
    this.all = false,
  });

  final String text;
  final String label;
  final bool all;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return TextButton.icon(
      onPressed: () => copyToClipboard(context, text, label: label),
      icon: const Icon(Icons.content_copy_rounded, size: 13),
      label: Text(all ? 'Copy all' : 'Copy'),
      style: TextButton.styleFrom(
        foregroundColor: theme.textFaint,
        textStyle: Theme.of(context).textTheme.labelSmall
            ?.copyWith(fontSize: 11),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

/// A section's key count: "none", "1 key", "3 keys"; for a list, its items;
/// null for a single value.
String? _keys(Object? value) => switch (value) {
  final Map<dynamic, dynamic> m when m.isEmpty => 'none',
  final Map<dynamic, dynamic> m => m.length == 1 ? '1 key' : '${m.length} keys',
  final List<dynamic> l => l.length == 1 ? '1 item' : '${l.length} items',
  null => 'none',
  _ => null,
};

/// A document's line count, such as "12 lines".
String _lines(String text) {
  final n = '\n'.allMatches(text).length + 1;
  return n == 1 ? '1 line' : '$n lines';
}

class _Muted extends StatelessWidget {
  const _Muted(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12.5,
        color: DioLensTheme.of(context).textFaint,
      ),
    );
  }
}
