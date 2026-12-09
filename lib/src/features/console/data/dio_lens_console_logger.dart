import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/utils/format_utils.dart';
import '../../graphql/domain/entities/graphql_info_entity.dart';
import '../../graphql/domain/entities/graphql_payload.dart';
import '../../graphql/domain/entities/graphql_result.dart';
import '../../graphql/domain/utils/graphql_detector.dart';
import '../../graphql/domain/utils/graphql_document.dart';
import '../../graphql/domain/utils/graphql_variable_redactor.dart';
import '../../settings/domain/entities/dio_lens_settings.dart';
import '../../settings/domain/enums/dio_lens_redaction_target.dart';
import '../../settings/domain/utils/request_redactor.dart';
import '../domain/entities/dio_lens_console_settings.dart';
import '../../simulation/data/dio_lens_simulation_adapter.dart';
import '../../simulation/domain/entities/request_simulation_entity.dart';

/// Console logger for Dio requests similar to pretty_dio_logger.
class DioLensConsoleLogger {
  /// Creates a console logger.
  DioLensConsoleLogger({
    DioLensConsoleSettings? settings,
    void Function(Object)? logPrint,
  }) : _settings = settings ?? const DioLensConsoleSettings(),
       logPrint = logPrint ?? ((Object o) => debugPrint(o.toString()));

  final DioLensConsoleSettings _settings;

  /// Log printer function used to output logs.
  final void Function(Object object) logPrint;

  static const String _timeStampKey = '_dio_lens_timeStamp_';

  /// Initial tab count for pretty printing.
  static const int kInitialTab = 1;

  /// Tab step for indentation.
  static const String tabStep = '    ';

  /// Logs a request.
  void logRequest(RequestOptions options, DioLensSettings dioSettings) {
    if (!_settings.request) return;
    final graphql = _graphql(options);

    _printBoxed(
      header: _withState(
        'REQUEST',
        '${options.method}${_operation(graphql, retries: true)} ',
      ),
      text: _maskUrl(options.uri, dioSettings, graphql),
    );

    if (_settings.requestHeader) {
      final queryParams = <String, dynamic>{};
      options.queryParameters.forEach((key, value) {
        queryParams[key] =
            dioSettings.isQueryParamRedacted(
              key,
              target: DioLensRedactionTarget.console,
            )
            ? RequestRedactor.mask
            : graphql != null &&
                  key == graphql.keys.variables &&
                  value is String
            ? GraphQLVariableRedactor.variablesText(
                value,
                isRedacted: (name) => dioSettings.isVariableRedacted(
                  name,
                  target: DioLensRedactionTarget.console,
                ),
                mask: RequestRedactor.mask,
              )
            : value;
      });
      if (queryParams.isNotEmpty) {
        _printMapAsTable(
          queryParams,
          header: _withState('REQUEST', 'Query Parameters'),
        );
      }

      final reqHeaders = <String, dynamic>{};
      options.headers.forEach((key, value) {
        if (value == null) return;
        reqHeaders[key] =
            dioSettings.isHeaderRedacted(
              key,
              target: DioLensRedactionTarget.console,
            )
            ? RequestRedactor.mask
            : value;
      });
      reqHeaders['responseType'] = options.responseType.toString();
      reqHeaders['followRedirects'] = options.followRedirects;
      if (options.connectTimeout != null) {
        reqHeaders['connectTimeout'] = options.connectTimeout?.toString();
      }
      if (options.receiveTimeout != null) {
        reqHeaders['receiveTimeout'] = options.receiveTimeout?.toString();
      }

      _printMapAsTable(reqHeaders, header: _withState('REQUEST', 'Headers'));
      if (options.extra.isNotEmpty) {
        // dio_graphql's `gql.*` keys are shown as the GraphQL section.
        final extra = Map<String, dynamic>.from(options.extra)
          ..remove(_timeStampKey)
          ..remove('dio_lens_capture')
          ..removeWhere((key, _) => key.startsWith('gql.'));
        if (extra.isNotEmpty) {
          _printMapAsTable(extra, header: _withState('REQUEST', 'Extras'));
        }
      }
    }

    if (_settings.requestBody) {
      final payload = graphql == null ? null : _payload(options, graphql);
      if (payload != null) {
        _printGraphQLRequest(graphql!, payload, dioSettings);
        return;
      }
    }

    if (_settings.requestBody && options.data != null) {
      final dynamic data = options.data;
      if (data is Map) {
        final redacted = _redactMap(data, dioSettings);
        _printMapAsTable(
          redacted,
          header: _withState('REQUEST', 'Request Body'),
        );
      } else if (data is FormData) {
        final formDataMap = <String, dynamic>{
          ...Map.fromEntries(
            data.fields.map(
              (e) => MapEntry(
                e.key,
                dioSettings.isHeaderRedacted(
                          e.key,
                          target: DioLensRedactionTarget.console,
                        ) ||
                        dioSettings.isQueryParamRedacted(
                          e.key,
                          target: DioLensRedactionTarget.console,
                        )
                    ? RequestRedactor.mask
                    : e.value,
              ),
            ),
          ),
          ...Map.fromEntries(
            data.files.map(
              (e) => MapEntry(
                e.key,
                '${e.value.filename ?? 'file'} (${e.value.length} bytes)',
              ),
            ),
          ),
        };
        _printMapAsTable(
          formDataMap,
          header: _withState('REQUEST', 'Form data | ${data.boundary}'),
        );
      } else {
        logPrint('╔ ${_withState('REQUEST', 'Unknown Form')} ');
        _printBlock(_redactString(data.toString(), dioSettings));
        _printLine('╚');
      }
    }
  }

  /// Logs a response.
  void logResponse(Response response, DioLensSettings dioSettings) {
    if (!_settings.responseBody && !_settings.responseHeader) return;
    final graphql = _graphql(response.requestOptions);

    _printBoxed(
      header: _withState(
        'RESPONSE',
        '${_simulated(response.requestOptions)}${response.requestOptions.method}${_operation(graphql)} ║ Status: ${response.statusCode} ${response.statusMessage ?? ''}${_graphqlResult(graphql, response.data, response.requestOptions.method)}  ║ Time: ${_calculateTimeDifference(response.requestOptions.extra)} ms',
      ),
      text: _maskUrl(response.requestOptions.uri, dioSettings, graphql),
    );

    if (_settings.responseHeader) {
      final responseHeaders = <String, String>{};
      response.headers.map.forEach((k, v) {
        responseHeaders[k] =
            dioSettings.isHeaderRedacted(
              k,
              target: DioLensRedactionTarget.console,
            )
            ? RequestRedactor.mask
            : v.toString();
      });
      if (responseHeaders.isNotEmpty) {
        _printMapAsTable(
          responseHeaders,
          header: _withState('RESPONSE', 'Headers'),
        );
      }
    }

    if (_settings.responseBody) {
      _printGraphQLErrors('RESPONSE', graphql, response.data, dioSettings);
      logPrint('╔ ${_withState('RESPONSE', 'Body')}');
      _printPaddedResponse(response, dioSettings);
      _printLine('╚');
    }
  }

  /// Logs an error.
  void logError(DioException err, DioLensSettings dioSettings) {
    if (!_settings.error) return;
    final graphql = _graphql(err.requestOptions);
    final operation = _operation(graphql);

    if (err.type == DioExceptionType.badResponse) {
      final response = err.response;
      final uri = response?.requestOptions.uri;
      _printBoxed(
        header: _withState(
          'ERROR',
          '${_simulated(err.requestOptions)}DioError$operation ║ Status: ${response?.statusCode} ${response?.statusMessage ?? ''}${_graphqlResult(graphql, response?.data, err.requestOptions.method)} ║ Time: ${_calculateTimeDifference(err.requestOptions.extra)} ms',
        ),
        text: uri == null ? null : _maskUrl(uri, dioSettings, graphql),
      );

      if (response?.data != null && _settings.responseBody) {
        _printGraphQLErrors('ERROR', graphql, response!.data, dioSettings);
        logPrint('╔ ${_withState('ERROR', err.type.toString())}');
        _printResponse(response, dioSettings);
        _printLine('╚');

        if (_settings.responseHeader && response.headers.map.isNotEmpty) {
          final responseHeaders = <String, String>{};
          response.headers.map.forEach((k, v) {
            responseHeaders[k] =
                dioSettings.isHeaderRedacted(
                  k,
                  target: DioLensRedactionTarget.console,
                )
                ? RequestRedactor.mask
                : v.toString();
          });
          _printMapAsTable(
            responseHeaders,
            header: _withState('ERROR', 'Response Headers'),
          );
        }
      } else {
        logPrint('╔ ${_withState('ERROR', err.type.toString())}');
        if (err.message != null) {
          _printBlock(_redactString(err.message!, dioSettings));
        }
        _printLine('╚');
      }
    } else {
      _printBoxed(
        header: _withState(
          'ERROR',
          '${_simulated(err.requestOptions)}DioError$operation ║ ${err.type}',
        ),
        text: err.message,
      );
      if (err.response?.data != null && _settings.responseBody) {
        _printGraphQLErrors('ERROR', graphql, err.response!.data, dioSettings);
        logPrint('╔ ${_withState('ERROR', 'Body')}');
        _printPaddedResponse(err.response!, dioSettings);
        _printLine('╚');
      }
    }
  }

  /// The GraphQL info of a request, from dio_graphql's extras or its body;
  /// null when it is not GraphQL.
  static GraphQLInfoEntity? _graphql(RequestOptions options) =>
      GraphQLDetector.detect(
        extra: options.extra,
        uri: options.uri,
        body: _detectableBody(options.data),
        contentType: _contentType(options),
      );

  /// The GraphQL document, variables and uploads a request sent; null when
  /// its body cannot be read.
  static GraphQLPayload? _payload(
    RequestOptions options,
    GraphQLInfoEntity graphql,
  ) => GraphQLPayload.read(
    uri: options.uri,
    body: _detectableBody(options.data),
    contentType: _contentType(options),
    keys: graphql.keys,
  );

  /// The request body as Dio Lens captures it: form data as its fields and
  /// `name (n bytes)` file summaries.
  static Object? _detectableBody(Object? data) => switch (data) {
    final FormData form => <String, dynamic>{
      for (final field in form.fields) field.key: field.value,
      for (final file in form.files)
        file.key:
            '${file.value.filename ?? 'file'} (${file.value.length} bytes)',
    },
    final Map<dynamic, dynamic> map => map,
    final String text => text,
    _ => null,
  };

  static String? _contentType(RequestOptions options) =>
      options.data is FormData
      ? Headers.multipartFormDataContentType
      : options.contentType ??
            options.headers[Headers.contentTypeHeader]?.toString();

  /// ` ║ query Users`, with ` ║ retry #1` when [retries] and it was resent;
  /// empty when the request is not GraphQL.
  static String _operation(GraphQLInfoEntity? graphql, {bool retries = false}) {
    if (graphql == null) return '';
    final retry = retries && graphql.retries > 0
        ? ' ║ retry #${graphql.retries}'
        : '';
    return ' ║ ${graphql.label}$retry';
  }

  void _printGraphQLRequest(
    GraphQLInfoEntity graphql,
    GraphQLPayload payload,
    DioLensSettings settings,
  ) {
    logPrint('╔ ${_withState('REQUEST', 'GraphQL')}');
    logPrint('╟ operation: ${graphql.label}');
    final variables = payload.variables;
    if (variables != null && variables.isNotEmpty) {
      final masked = GraphQLVariableRedactor.variables(
        variables,
        isRedacted: (name) => settings.isVariableRedacted(
          name,
          target: DioLensRedactionTarget.console,
        ),
        mask: RequestRedactor.mask,
      );
      _printJsonKV(
        'variables',
        _redactMap(masked! as Map<dynamic, dynamic>, settings),
      );
    }
    for (final upload in payload.uploads) {
      final size = upload.size == null
          ? ''
          : ' (${FormatUtils.bytes(upload.size)})';
      final paths = upload.paths.isEmpty ? '' : ' → ${upload.paths.join(', ')}';
      logPrint('╟ upload: ${upload.filename ?? upload.part}$size$paths');
    }
    logPrint('╟ document:');
    for (final line in _dedent(GraphQLDocument.format(payload.document))) {
      _printBlock(line);
    }
    _printLine('╚');
  }

  /// ` · PARTIAL (1 error: BAD_USER_INPUT at addTags)` after the status when
  /// a GraphQL answer has errors or is not GraphQL; empty otherwise.
  static String _graphqlResult(
    GraphQLInfoEntity? graphql,
    Object? body,
    String method,
  ) {
    if (graphql == null) return '';
    final result = GraphQLResult.read(
      body,
      keys: graphql.keys,
      method: method,
      fromDioGraphql: graphql.source == GraphQLSource.dioGraphql,
    );
    if (result == null) return '';
    final label = switch (result.status) {
      GraphQLStatus.none when result.headResponse => 'NO BODY (HEAD)',
      GraphQLStatus.invalid when result.headResponse =>
        'NOT GQL (HEAD, NO BODY)',
      GraphQLStatus.partial => 'PARTIAL',
      GraphQLStatus.error => 'GQL ERROR',
      GraphQLStatus.invalid => 'NOT GQL',
      GraphQLStatus.none => 'NO DATA',
      GraphQLStatus.success => null,
    };
    if (label == null) return '';
    final errors = result.errors;
    if (errors.isEmpty) return ' · $label';
    final first = errors.first;
    final where = first.pathText == null ? '' : ' at ${first.pathText}';
    final count = '${errors.length} error${errors.length == 1 ? '' : 's'}';
    return ' · $label ($count: ${first.code ?? first.message}$where)';
  }

  /// The response's GraphQL errors, one per line with its code, path and
  /// location; nothing when it has none.
  void _printGraphQLErrors(
    String state,
    GraphQLInfoEntity? graphql,
    Object? body,
    DioLensSettings settings,
  ) {
    if (graphql == null) return;
    final errors = GraphQLResult.read(body, keys: graphql.keys)?.errors;
    if (errors == null || errors.isEmpty) return;
    logPrint('╔ ${_withState(state, 'GraphQL errors · ${errors.length}')}');
    for (final error in errors) {
      final code = error.code == null ? '' : '[${error.code}] ';
      _printKV(null, '$code${_redactString(error.message, settings)}');
      final where = [
        if (error.pathText case final path?) 'path: $path',
        for (final l in error.locations) 'at ${l.line}:${l.column}',
      ];
      if (where.isNotEmpty) logPrint('║   ${where.join('  ')}');
    }
    _printLine('╚');
  }

  /// [text]'s lines with the indent shared by all but the first removed, so
  /// a document written in an indented Dart string reads flush left.
  static List<String> _dedent(String text) {
    final lines = text.split('\n');
    final rest = lines.skip(1).where((l) => l.trim().isNotEmpty);
    if (rest.isEmpty) return lines;
    final indent = rest
        .map((l) => l.length - l.trimLeft().length)
        .reduce(math.min);
    return [
      lines.first,
      for (final l in lines.skip(1))
        l.length < indent ? l.trimLeft() : l.substring(indent),
    ];
  }

  /// [uri] with the values of redacted query parameters, and of redacted
  /// variables in a GraphQL `variables` parameter, masked.
  String _maskUrl(
    Uri uri,
    DioLensSettings settings, [
    GraphQLInfoEntity? graphql,
  ]) {
    if (!uri.hasQuery || uri.query.isEmpty) return uri.toString();
    if (graphql != null) {
      uri = GraphQLVariableRedactor.uri(
        uri,
        keys: graphql.keys,
        isRedacted: (name) => settings.isVariableRedacted(
          name,
          target: DioLensRedactionTarget.console,
        ),
        mask: RequestRedactor.mask,
      );
    }
    final pairs = uri.query.split('&').map((pair) {
      final i = pair.indexOf('=');
      final key = Uri.decodeQueryComponent(i < 0 ? pair : pair.substring(0, i));
      return settings.isQueryParamRedacted(
            key,
            target: DioLensRedactionTarget.console,
          )
          ? '${i < 0 ? pair : pair.substring(0, i)}=${RequestRedactor.mask}'
          : pair;
    });
    return uri.replace(query: pairs.join('&')).toString();
  }

  String _withState(String state, String label) {
    if (!_settings.showStateInHeader) return label;
    return '[$state] ║ $label';
  }

  Map<String, dynamic> _redactMap(Map data, DioLensSettings settings) {
    final result = <String, dynamic>{};
    data.forEach((key, value) {
      if (value is Map) {
        result[key.toString()] = _redactMap(value, settings);
      } else if (value is List) {
        result[key.toString()] = _redactList(value, settings);
      } else if (settings.isHeaderRedacted(
            key.toString(),
            target: DioLensRedactionTarget.console,
          ) ||
          settings.isQueryParamRedacted(
            key.toString(),
            target: DioLensRedactionTarget.console,
          )) {
        result[key.toString()] = RequestRedactor.mask;
      } else {
        result[key.toString()] = value;
      }
    });
    return result;
  }

  List _redactList(List list, DioLensSettings settings) {
    final result = [];
    for (final item in list) {
      if (item is Map) {
        result.add(_redactMap(item, settings));
      } else if (item is List) {
        result.add(_redactList(item, settings));
      } else {
        result.add(item);
      }
    }
    return result;
  }

  String _redactString(String text, DioLensSettings settings) {
    if (!settings.redactionTargets.contains(DioLensRedactionTarget.console)) {
      return text;
    }
    var result = text;
    for (final key in settings.redactedHeaders) {
      final pattern = RegExp('"$key"\\s*:\\s*"([^"]+)"', caseSensitive: false);
      result = result.replaceAllMapped(
        pattern,
        (m) => '"$key": "${RequestRedactor.mask}"',
      );
    }
    for (final key in settings.redactedQueryParams) {
      final pattern = RegExp('"$key"\\s*:\\s*"([^"]+)"', caseSensitive: false);
      result = result.replaceAllMapped(
        pattern,
        (m) => '"$key": "${RequestRedactor.mask}"',
      );
    }
    return result;
  }

  /// `[simulated: Users down] ` when a simulation rule answered, with the
  /// host it went to when redirected: `[simulated: Use staging → staging…]`.
  static String _simulated(RequestOptions options) =>
      switch (options.extra[DioLensSimulationAdapter.extraKey]) {
        final RequestSimulationEntity simulation =>
          '[simulated: ${simulation.ruleName}'
              '${_redirect(options, simulation.sentAs)}] ',
        _ => '',
      };

  static String _redirect(RequestOptions options, RequestSentAsEntity? sent) =>
      sent == null || sent.uri.host == options.uri.host
      ? ''
      : ' → ${sent.uri.host}';

  int _calculateTimeDifference(Map<String, dynamic> extra) {
    final triggerTime = extra[_timeStampKey];
    if (triggerTime is int) {
      return DateTime.now().millisecondsSinceEpoch - triggerTime;
    }
    return 0;
  }

  void _printBoxed({String? header, String? text}) {
    logPrint('');
    logPrint('╔╣ $header');
    logPrint('║  $text');
    _printLine('╚');
  }

  /// Whether [data] has nothing to print: null, blank text, or an empty map,
  /// list or byte array.
  static bool _isEmptyBody(Object? data) => switch (data) {
    null => true,
    final String text => text.trim().isEmpty,
    final Map map => map.isEmpty,
    final List list => list.isEmpty,
    _ => false,
  };

  /// The body between blank `║` lines; a single one when the body is empty.
  void _printPaddedResponse(Response response, DioLensSettings settings) {
    logPrint('║');
    if (_isEmptyBody(response.data)) return;
    _printResponse(response, settings);
    logPrint('║');
  }

  void _printResponse(Response response, DioLensSettings settings) {
    final dynamic data = response.data;
    if (data == null) return;

    if (data is Map) {
      _printPrettyMap(_redactMap(data, settings));
    } else if (data is Uint8List) {
      logPrint('║${_indent()}[');
      logPrint('║${_indent()}[bytes: ${data.length}]');
      logPrint('║${_indent()}]');
    } else if (data is List) {
      logPrint('║${_indent()}[');
      _printList(_redactList(data, settings));
      logPrint('║${_indent()}]');
    } else {
      _printBlock(_redactString(data.toString(), settings));
    }
  }

  void _printLine([String pre = '', String suf = '╝']) =>
      logPrint('$pre${'═' * _settings.maxWidth}$suf');

  void _printKV(String? key, Object? v) {
    final pre = key == null ? '╟ ' : '╟ $key: ';
    final msg = v.toString();

    if (pre.length + msg.length > _settings.maxWidth || msg.contains('\n')) {
      logPrint(pre.trimRight());
      _printBlock(msg);
    } else {
      logPrint('$pre$msg');
    }
  }

  void _printMapAsTable(Map? map, {String? header}) {
    if (map == null || map.isEmpty) return;

    final Map cleanMap = Map.from(map)..remove(_timeStampKey);
    if (cleanMap.isEmpty) return;

    logPrint('╔ $header ');
    for (final entry in cleanMap.entries) {
      _printKV(entry.key.toString(), entry.value);
    }
    _printLine('╚');
  }

  /// Prints [msg] line by line, each cut at the width and kept inside the box.
  void _printBlock(String msg) {
    for (final line in msg.split('\n')) {
      if (line.isEmpty) {
        logPrint('║');
        continue;
      }
      for (var start = 0; start < line.length; start += _settings.maxWidth) {
        final end = math.min(start + _settings.maxWidth, line.length);
        logPrint('║ ${line.substring(start, end)}');
      }
    }
  }

  /// `╟ key: {…}` on one line when it fits, otherwise pretty-printed below.
  void _printJsonKV(String key, Map<String, dynamic> map) {
    final flat = _json(map);
    if (_settings.compact && '╟ $key: $flat'.length <= _settings.maxWidth) {
      logPrint('╟ $key: $flat');
      return;
    }
    logPrint('╟ $key:');
    _printPrettyMap(map);
  }

  /// [value] as one-line JSON; values JSON cannot hold print as text.
  static String _json(Object? value) =>
      jsonEncode(value, toEncodable: (Object? o) => o.toString());

  String _indent([int tabCount = kInitialTab]) => tabStep * tabCount;

  /// Prints [data] in braces; a list item gets a trailing comma unless
  /// [isLast].
  void _printPrettyMap(
    Map data, {
    int initialTab = kInitialTab,
    bool isListItem = false,
    bool isLast = false,
  }) {
    final indent = _indent(initialTab);
    final pad = isListItem ? ' ' : '';
    logPrint('║$indent$pad{');
    _printMapEntries(data, initialTab + 1);
    logPrint('║$indent$pad}${isListItem && !isLast ? ',' : ''}');
  }

  /// The `"key": value` lines of [data], indented by [tabs].
  void _printMapEntries(Map data, int tabs) {
    final keys = data.keys.toList();
    for (var index = 0; index < keys.length; index++) {
      final rawKey = keys[index];
      final key = '"$rawKey"';
      final value = data[rawKey];
      final suffix = index == keys.length - 1 ? '' : ',';

      if (value is Map) {
        if (_settings.compact && _canFlattenMap(value)) {
          logPrint('║${_indent(tabs)} $key: ${_json(value)}$suffix');
        } else {
          logPrint('║${_indent(tabs)} $key: {');
          _printMapEntries(value, tabs + 1);
          logPrint('║${_indent(tabs)} }$suffix');
        }
      } else if (value is List) {
        if (_settings.compact && _canFlattenList(value)) {
          logPrint('║${_indent(tabs)} $key: ${_json(value)}$suffix');
        } else {
          logPrint('║${_indent(tabs)} $key: [');
          _printList(value, tabs: tabs);
          logPrint('║${_indent(tabs)} ]$suffix');
        }
      } else {
        final text = value is String
            ? '"${value.replaceAll(RegExp(r'[\r\n]+'), ' ')}"'
            : '$value';
        _printValue(key, text, tabs, suffix);
      }
    }
  }

  void _printValue(String key, String msg, int tabs, String suffix) {
    final indent = _indent(tabs);
    final linWidth = _settings.maxWidth - indent.length;
    if (msg.length + indent.length > linWidth && linWidth > 10) {
      final lines = (msg.length / linWidth).ceil();
      for (var i = 0; i < lines; ++i) {
        final multilineKey = i == 0 ? '$key:' : '';
        final start = i * linWidth;
        final end = math.min(start + linWidth, msg.length);
        final tail = i == lines - 1 ? suffix : '';
        logPrint('║$indent $multilineKey ${msg.substring(start, end)}$tail');
      }
    } else {
      logPrint('║$indent $key: $msg$suffix');
    }
  }

  /// The items of [list], one level deeper than [tabs].
  void _printList(List list, {int tabs = kInitialTab}) {
    final itemTabs = tabs + 1;
    for (var i = 0; i < list.length; i++) {
      final element = list[i];
      final isLast = i == list.length - 1;
      final suffix = isLast ? '' : ',';

      if (element is Map) {
        if (_settings.compact && _canFlattenMap(element)) {
          logPrint('║${_indent(itemTabs)} ${_json(element)}$suffix');
        } else {
          _printPrettyMap(
            element,
            initialTab: itemTabs,
            isListItem: true,
            isLast: isLast,
          );
        }
      } else if (element is List) {
        logPrint('║${_indent(itemTabs)} [');
        _printList(element, tabs: itemTabs);
        logPrint('║${_indent(itemTabs)} ]$suffix');
      } else {
        final text = element is String ? _json(element) : '$element';
        logPrint('║${_indent(itemTabs)} $text$suffix');
      }
    }
  }

  bool _canFlattenMap(Map map) {
    return !map.values.any((val) => val is Map || val is List) &&
        _json(map).length < _settings.maxWidth;
  }

  bool _canFlattenList(List list) {
    return list.length < 10 &&
        !list.any((item) => item is Map || item is List) &&
        _json(list).length < _settings.maxWidth;
  }
}
