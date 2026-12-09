import '../../../../core/utils/format_utils.dart';
import '../entities/dio_lens_simulation_rule.dart';

/// Reason phrases of common status codes.
const Map<int, String> _reasons = {
  100: 'Continue',
  101: 'Switching Protocols',
  200: 'OK',
  201: 'Created',
  202: 'Accepted',
  203: 'Non-Authoritative Information',
  204: 'No Content',
  206: 'Partial Content',
  301: 'Moved Permanently',
  302: 'Found',
  303: 'See Other',
  304: 'Not Modified',
  307: 'Temporary Redirect',
  308: 'Permanent Redirect',
  400: 'Bad Request',
  401: 'Unauthorized',
  402: 'Payment Required',
  403: 'Forbidden',
  404: 'Not Found',
  405: 'Method Not Allowed',
  406: 'Not Acceptable',
  408: 'Request Timeout',
  409: 'Conflict',
  410: 'Gone',
  411: 'Length Required',
  412: 'Precondition Failed',
  413: 'Content Too Large',
  415: 'Unsupported Media Type',
  418: "I'm a teapot",
  422: 'Unprocessable Content',
  423: 'Locked',
  425: 'Too Early',
  426: 'Upgrade Required',
  428: 'Precondition Required',
  429: 'Too Many Requests',
  451: 'Unavailable For Legal Reasons',
  500: 'Internal Server Error',
  501: 'Not Implemented',
  502: 'Bad Gateway',
  503: 'Service Unavailable',
  504: 'Gateway Timeout',
  505: 'HTTP Version Not Supported',
  507: 'Insufficient Storage',
  511: 'Network Authentication Required',
};

/// The reason phrase of [code], e.g. `Service Unavailable`; the class name
/// (`Server error`) for codes without one.
String statusReason(int code) =>
    _reasons[code] ??
    switch (code ~/ 100) {
      1 => 'Informational',
      2 => 'Success',
      3 => 'Redirection',
      4 => 'Client error',
      5 => 'Server error',
      _ => '',
    };

/// Label of a behavior, e.g. `HTTP error`.
String behaviorLabel(DioLensSimulationBehavior behavior) => switch (behavior) {
  DioLensSimulationBehavior.realResponse => 'Real response',
  DioLensSimulationBehavior.httpError => 'HTTP error',
  DioLensSimulationBehavior.networkFailure => 'Network failure',
  DioLensSimulationBehavior.malformedBody => 'Malformed body',
  DioLensSimulationBehavior.mockResponse => 'Mock response',
};

/// Title and one-line explanation of a network failure.
({String title, String description, String chip}) networkFailureLabel(
  DioLensNetworkFailure failure,
) => switch (failure) {
  DioLensNetworkFailure.connectionTimeout => (
    title: 'Connection timeout',
    description: "Server didn't accept the connection in time",
    chip: 'Timeout',
  ),
  DioLensNetworkFailure.sendTimeout => (
    title: 'Send timeout',
    description: 'Upload took too long',
    chip: 'Send timeout',
  ),
  DioLensNetworkFailure.receiveTimeout => (
    title: 'Receive timeout',
    description: 'Server was too slow to answer',
    chip: 'Timeout',
  ),
  DioLensNetworkFailure.connectionError => (
    title: 'No connection',
    description: 'Offline or DNS failure',
    chip: 'Offline',
  ),
  DioLensNetworkFailure.badCertificate => (
    title: 'Bad certificate',
    description: 'TLS certificate rejected',
    chip: 'Bad certificate',
  ),
  DioLensNetworkFailure.cancel => (
    title: 'Cancelled',
    description: 'Request was cancelled',
    chip: 'Cancelled',
  ),
};

/// Title, preview and chip of a malformed body; [body] is what is sent.
({String title, String preview, String chip, String body}) malformedBodyLabel(
  DioLensMalformedBody kind,
) => switch (kind) {
  DioLensMalformedBody.invalidJson => (
    title: 'Invalid JSON',
    preview: '{"id": 42, "name": ',
    chip: 'Bad JSON',
    body: '{"id": 42, "name": ',
  ),
  DioLensMalformedBody.truncated => (
    title: 'Truncated',
    preview: '{"data": [{"id": 1}, {"id"',
    chip: 'Truncated',
    body: '{"data": [{"id": 1}, {"id"',
  ),
  DioLensMalformedBody.empty => (
    title: 'Empty body',
    preview: '(0 bytes)',
    chip: 'Empty body',
    body: '',
  ),
  DioLensMalformedBody.html => (
    title: 'HTML instead of JSON',
    preview: '<html>502 Bad Gateway',
    chip: 'HTML body',
    body: '<html><body><h1>502 Bad Gateway</h1></body></html>',
  ),
};

/// `4 s`, `0.5 s`.
String formatSeconds(Duration d) {
  final s = (d.inMilliseconds / 100).round() / 10;
  return '${s == s.roundToDouble() ? s.toInt() : s} s';
}

/// `4 s`, or `1.5 – 4 s` for a range.
String delayLabel(DioLensSimulationDelay delay) => delay.isRange
    ? '${formatSeconds(delay.min).replaceAll(' s', '')} – '
          '${formatSeconds(delay.max)}'
    : formatSeconds(delay.min);

/// Short labels for what [rule] does: list chips and the meta line of
/// simulated requests, e.g. `503`, `Mock 200`, `+4 s`.
List<String> simulationChips(DioLensSimulationRule rule) {
  final chips = <String>[];
  final status = rule.statusCode;
  switch (rule.behavior) {
    case DioLensSimulationBehavior.httpError:
      final type = switch (rule.bodyType) {
        DioLensSimulatedBodyType.html => ' · HTML',
        DioLensSimulatedBodyType.text => ' · Text',
        _ => '',
      };
      chips.add('${status ?? 500}$type');
    case DioLensSimulationBehavior.networkFailure:
      chips.add(networkFailureLabel(rule.networkFailure).chip);
    case DioLensSimulationBehavior.malformedBody:
      final label = malformedBodyLabel(rule.malformedBody).chip;
      chips.add(status != null && status != 200 ? '$label · $status' : label);
    case DioLensSimulationBehavior.mockResponse when rule.isGraphQL:
      chips.add(graphqlOutcomeChip(rule));
      if (status != null && status != 200) chips.add('$status');
    case DioLensSimulationBehavior.mockResponse:
      chips.add('Mock ${status ?? 200}');
    case DioLensSimulationBehavior.realResponse:
      if (status != null) chips.add('$status');
  }
  if (rule.callsServer) {
    final rw = rule.request;
    if (rw.redirects) chips.add('→ ${rw.redirectHost.split('.').first}');
    if (rw.path.isActive) chips.add('Path');
    for (final e in enabledEdits(rw.headers)) {
      chips.add(e.op == DioLensHeaderOp.remove ? '− ${e.name}' : '+ ${e.name}');
    }
    for (final e in enabledEdits(rw.query)) {
      chips.add(
        e.op == DioLensHeaderOp.remove ? '− ${e.name}' : '${e.name}=${e.value}',
      );
    }
    if (rw.body != null) chips.add('Body');
    if (rw.method case final m? when m.isNotEmpty) chips.add(m);
    if (rule.isGraphQL) {
      for (final e in enabledEdits(rw.variables)) {
        final name = e.name.trim();
        chips.add(e.op == DioLensHeaderOp.remove ? '− \$$name' : '\$$name');
      }
      if (rw.sendAs case final a?) chips.add(a.label);
    }
  }
  if (rule.delay case final delay?) chips.add('+${delayLabel(delay)}');
  if (chips.isEmpty) {
    final edits = enabledEdits(rule.responseHeaders).length;
    if (edits > 0) chips.add('$edits ${edits == 1 ? 'header' : 'headers'}');
  }
  return chips;
}

/// The outcome of a GraphQL mock response: `GQL data`, `GQL ERROR`,
/// `GQL ERROR ×2` or `PARTIAL ×2`.
String graphqlOutcomeChip(DioLensSimulationRule rule) {
  final errors = rule.graphqlErrors
      .where((e) => e.message.trim().isNotEmpty)
      .length;
  if (errors == 0) return 'GQL data';
  final times = errors > 1 ? ' ×$errors' : '';
  return rule.graphqlPartial ? 'PARTIAL$times' : 'GQL ERROR$times';
}

/// The header edits that apply: enabled, with a name.
List<DioLensHeaderEdit> enabledEdits(List<DioLensHeaderEdit> edits) => [
  for (final e in edits)
    if (e.enabled && e.name.trim().isNotEmpty) e,
];

/// `+ Retry-After: 30`, `− Cache-Control`.
List<String> headerChangeLabels(List<DioLensHeaderEdit> edits) => [
  for (final e in enabledEdits(edits))
    e.op == DioLensHeaderOp.remove ? '− ${e.name}' : '+ ${e.name}: ${e.value}',
];

/// `Fired 12× · last 2 min ago · next 3 only`.
String ruleMetaLine(DioLensSimulationRule rule, {DateTime? now}) {
  final bits = <String>[
    if (rule.hits == 0)
      'Never fired'
    else
      'Fired ${rule.hits}×'
          '${rule.lastFiredAt == null ? '' : ' · last ${_ago(rule.lastFiredAt!, now ?? DateTime.now())}'}',
    if (rule.limit.mode == DioLensSimulationLimitMode.next)
      'next ${rule.limit.remaining} only',
    if (rule.limit.mode == DioLensSimulationLimitMode.percent)
      '${rule.limit.percent}% of requests',
    if (rule.fileBytes > 0) FormatUtils.bytes(rule.fileBytes),
  ];
  return bits.join(' · ');
}

String _ago(DateTime at, DateTime now) {
  final d = now.difference(at);
  if (d.inSeconds < 60) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} hr ago';
  return d.inDays == 1 ? 'yesterday' : '${d.inDays} days ago';
}
