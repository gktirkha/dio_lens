import 'dart:convert';

import '../../../../core/enums/request_state.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../request_detail/domain/entities/request_detail_entity.dart';
import '../../../settings/domain/entities/dio_lens_settings.dart';
import '../../../settings/domain/enums/dio_lens_redaction_target.dart';
import '../../../settings/domain/utils/request_redactor.dart';
import '../entities/dio_lens_share_content.dart';

/// Builds the shared report of one request. Pure, so it can run in an isolate.
abstract final class ShareContentBuilder {
  /// The report of the request, masked as the settings say for the external
  /// target, since it is handed to the app.
  static DioLensShareContent build(
    RequestDetailEntity request,
    DioLensSettings settings,
  ) {
    final r = RequestRedactor.redact(
      request,
      settings,
      target: DioLensRedactionTarget.external,
    );
    final socket = r.socket;
    final status = socket != null
        ? (socket.end?.label ?? 'Live')
        : switch (r.state) {
            RequestState.pending => 'Pending',
            RequestState.failed => 'Failed (${r.errorLabel ?? 'unknown'})',
            RequestState.completed => '${r.statusCode ?? '—'}',
          };
    final out = StringBuffer();

    _section(out, 'Overview');
    _field(out, 'URL', _readableUrl(r.uri));
    _field(out, 'Method', r.method);
    _field(out, 'Status', status);
    _field(out, 'Started', _time(r.startedAt));
    _field(out, 'Duration', FormatUtils.duration(r.duration));
    if (r.protocol case final protocol?) _field(out, 'Protocol', protocol);
    _field(out, 'Request size', FormatUtils.bytes(r.requestSize));
    _field(out, 'Response size', FormatUtils.bytes(r.responseSize));

    if (r.graphql case final info?) {
      _section(out, 'GraphQL');
      _field(out, 'Operation', info.label);
      if (info.retries > 0) _field(out, 'Attempt', 'Retry #${info.retries}');
      if (r.graphqlResult case final result?) {
        _field(out, 'Result', result.summary);
        if (result.errors.isNotEmpty) {
          out
            ..writeln()
            ..writeln('-- Errors --');
          for (final e in result.errors) {
            out.writeln('- ${e.oneLine}');
          }
        }
      }
    }

    _section(out, 'Request');
    _field(out, 'Content-Type', r.requestContentType ?? '—');
    _pairs(out, 'Headers', r.requestHeaders.entries);
    if (r.queryParameters.isNotEmpty) {
      _pairs(out, 'Query params', [
        for (final p in r.queryParameters) MapEntry(p.key, p.value),
      ]);
    }
    _body(out, r.requestBody, r.requestContentType);

    if (r.state == RequestState.failed) {
      _section(out, 'Error');
      _field(
        out,
        'Type',
        r.retriedAs != null
            ? 'Retried (retry #${r.retriedAs})'
            : 'DioExceptionType.${r.errorType?.name ?? 'unknown'}',
      );
      _field(out, 'Message', r.errorMessage ?? '—');
      if (r.stackTrace case final stack? when stack.isNotEmpty) {
        out
          ..writeln()
          ..writeln('-- Stack trace --')
          ..writeln(stack.trimRight());
      }
    } else if (r.state == RequestState.completed) {
      _section(out, 'Response');
      _field(out, 'Content-Type', r.responseContentType ?? '—');
      _pairs(out, 'Headers', r.responseHeaders.entries);
      _body(out, r.responseBody, r.responseContentType);
    }

    if (socket != null) {
      _section(out, 'Events');
      if (socket.droppedEvents > 0) {
        out.writeln(
          'Last ${socket.events.length} of ${socket.eventCount} events.',
        );
      }
      for (final e in socket.events) {
        final payload = switch (e.payload) {
          null => '',
          final String t => ' $t',
          final p => ' ${jsonEncode(p)}',
        };
        out.writeln('${_time(e.at)}  ${e.direction.name}  ${e.type}$payload');
      }
    } else {
      _section(out, 'cURL');
      out.writeln(r.curl);
    }

    return DioLensShareContent(
      subject: '${r.method} ${r.graphql?.label ?? r.path} · $status',
      text: out.toString().trimRight(),
    );
  }

  static String _readableUrl(Uri uri) {
    try {
      return Uri.decodeFull('$uri');
    } on ArgumentError {
      return '$uri';
    }
  }

  static void _section(StringBuffer out, String title) {
    if (out.isNotEmpty) out.writeln();
    out.writeln('=============== $title ===============');
  }

  static void _field(StringBuffer out, String label, String value) =>
      out.writeln('$label: $value');

  static void _pairs(
    StringBuffer out,
    String title,
    Iterable<MapEntry<String, String>> entries,
  ) {
    out
      ..writeln()
      ..writeln('-- $title --');
    if (entries.isEmpty) out.writeln('(none)');
    for (final e in entries) {
      out.writeln('${e.key}: ${e.value}');
    }
  }

  static void _body(StringBuffer out, Object? body, String? contentType) {
    out
      ..writeln()
      ..writeln('-- Body --');
    final isImage = (contentType ?? '').toLowerCase().startsWith('image/');
    out.writeln(switch (body) {
      null => '(none)',
      String _ when isImage => '(image, not included)',
      String text => text,
      _ => const JsonEncoder.withIndent('  ').convert(body),
    });
  }

  static String _time(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} '
        '${two(t.hour)}:${two(t.minute)}:${two(t.second)}.'
        '${t.millisecond.toString().padLeft(3, '0')}';
  }
}
