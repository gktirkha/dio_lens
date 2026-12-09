import 'package:dio/dio.dart';

import '../domain/entities/graphql_info_entity.dart';
import '../domain/entities/graphql_payload.dart';
import '../domain/utils/graphql_detector.dart';

/// Reads GraphQL from a request as Dio holds it, before it is captured: used
/// by the console logger and the simulation adapter.
abstract final class GraphQLRequestReader {
  /// The GraphQL info of [options], from dio_graphql's extras or its body;
  /// null when it is not GraphQL.
  static GraphQLInfoEntity? info(RequestOptions options) =>
      GraphQLDetector.detect(
        extra: options.extra,
        uri: options.uri,
        body: body(options.data),
        contentType: contentType(options),
      );

  /// The document, variables and uploads [options] sends; null when its body
  /// cannot be read.
  static GraphQLPayload? payload(
    RequestOptions options, {
    GraphQLKeyNames keys = const GraphQLKeyNames(),
  }) => GraphQLPayload.read(
    uri: options.uri,
    body: body(options.data),
    contentType: contentType(options),
    keys: keys,
  );

  /// [data] in the shape [GraphQLPayload.read] takes: form data as a map of
  /// fields and `name (n bytes)` file summaries, maps and strings as they
  /// are, anything else as null.
  static Object? body(Object? data) => switch (data) {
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

  /// The content type [options] is sent with.
  static String? contentType(RequestOptions options) => options.data is FormData
      ? Headers.multipartFormDataContentType
      : options.contentType ??
            options.headers[Headers.contentTypeHeader]?.toString();
}
