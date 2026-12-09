import 'package:dio/dio.dart' show DioExceptionType;
import 'package:dio_lens/src/core/enums/request_state.dart';
import 'package:dio_lens/src/features/graphql/domain/entities/graphql_info_entity.dart';
import 'package:dio_lens/src/features/request_detail/domain/entities/request_detail_entity.dart';
import 'package:dio_lens/src/features/socket/domain/entities/socket_session_entity.dart';

/// A captured request with sensible defaults.
RequestDetailEntity request(
  String id, {
  String method = 'GET',
  String url = 'https://api.example.com/v1/orders',
  DateTime? startedAt,
  Duration ago = Duration.zero,
  RequestState state = RequestState.completed,
  int? statusCode = 200,
  bool? validStatus,
  Duration? duration = const Duration(milliseconds: 96),
  Map<String, String> requestHeaders = const {},
  Map<String, String> responseHeaders = const {},
  Object? requestBody,
  Object? responseBody,
  String? requestContentType,
  String? responseContentType,
  int? responseSize,
  DioExceptionType? errorType,
  String? errorMessage,
  String? stackTrace,
}) => RequestDetailEntity(
  id: id,
  method: method,
  uri: Uri.parse(url),
  startedAt: startedAt ?? DateTime.now().subtract(ago),
  state: state,
  statusCode: state == RequestState.completed ? statusCode : null,
  validStatus: validStatus,
  duration: state == RequestState.pending ? null : duration,
  requestHeaders: requestHeaders,
  responseHeaders: responseHeaders,
  requestBody: requestBody,
  responseBody: responseBody,
  requestContentType: requestContentType,
  responseContentType: responseContentType,
  responseSize: responseSize,
  errorType: errorType,
  errorMessage: errorMessage,
  stackTrace: stackTrace,
);

/// A recorded GraphQL subscription: live when [end] is null.
RequestDetailEntity subscription(
  String id, {
  String name = 'OnTick',
  SocketEnd? end,
  int? closeCode,
  int results = 3,
  String token = 'Bearer abc',
}) {
  final start = DateTime.now().subtract(const Duration(seconds: 30));
  var socket = SocketSessionEntity(
    protocol: 'graphql-transport-ws',
    operationId: '1',
    connectionId: '1',
  );
  var at = start;
  SocketEventEntity e(SocketDirection d, String type, [Object? payload]) =>
      SocketEventEntity(
        at: at = at.add(const Duration(milliseconds: 400)),
        direction: d,
        type: type,
        payload: payload,
        size: 40,
      );
  final body = {
    'query': 'subscription $name(\$count: Int!) { ticks(count: \$count) }',
    'operationName': name,
    'variables': {'count': results},
  };
  for (final event in [
    e(SocketDirection.connection, 'connection_init', {'Authorization': token}),
    e(SocketDirection.connection, 'connection_ack'),
    e(SocketDirection.sent, 'subscribe', body),
    for (var i = 1; i <= results; i++)
      e(SocketDirection.received, 'next', {
        'data': {'ticks': i % 3 == 0 ? null : i},
        if (i % 3 == 0)
          'errors': [
            {'message': 'Tick $i failed'},
          ],
      }),
    if (end == SocketEnd.completed) e(SocketDirection.received, 'complete'),
    if (end == SocketEnd.connectionLost)
      e(SocketDirection.connection, 'close', {'code': ?closeCode}),
  ]) {
    socket = socket.withEvent(event);
  }
  return RequestDetailEntity(
    id: id,
    method: 'WS',
    uri: Uri.parse('wss://api.example.com/graphql'),
    startedAt: start,
    state: end == null
        ? RequestState.pending
        : end.isClean
        ? RequestState.completed
        : RequestState.failed,
    statusCode: 101,
    validStatus: true,
    duration: end == null ? null : at.difference(start),
    requestBody: body,
    requestContentType: 'application/json',
    responseContentType: 'application/json',
    responseSize: socket.bytesReceived,
    errorType: end == SocketEnd.connectionLost
        ? DioExceptionType.connectionError
        : null,
    errorMessage: end == SocketEnd.connectionLost
        ? 'The connection closed while the subscription was live.'
        : null,
    graphql: GraphQLInfoEntity(
      type: 'subscription',
      name: name,
      source: GraphQLSource.shape,
    ),
    socket: socket.copyWith(end: end, closeCode: closeCode),
  );
}
