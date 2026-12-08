import 'package:flutter/foundation.dart';

/// The `RequestOptions.extra` keys dio_graphql sets on every request it sends.
/// Read as plain values, so Dio Lens does not depend on dio_graphql.
abstract final class GraphQLExtraKeys {
  /// The operation name, such as `GetUser`.
  static const operationName = 'gql.operationName';

  /// `query` or `mutation`.
  static const operationType = 'gql.operationType';

  /// Whether the request is a multipart upload.
  static const hasUploads = 'gql.hasUploads';

  /// The body key names, as a `Map<String, String>`.
  static const keyNames = 'gql.keyNames';

  /// How many times `GqlInterceptor.retry` has resent the request.
  static const retries = 'gql.retries';
}

/// Where Dio Lens learned a request is GraphQL.
enum GraphQLSource {
  /// From the `gql.*` keys dio_graphql puts in `RequestOptions.extra`.
  dioGraphql,

  /// From the request itself: a body or URL carrying a GraphQL document.
  shape,
}

/// The overall outcome of a GraphQL response.
enum GraphQLStatus {
  /// Data and no errors.
  success,

  /// Data with errors.
  partial,

  /// Errors and no data.
  error,

  /// A JSON object with neither data nor errors.
  none,

  /// Not a JSON object (an HTML page, an empty body): dio_graphql throws.
  invalid;

  /// Whether the GraphQL answer carries errors or could not be read.
  bool get hasProblems => this != success && this != none;
}

/// The key names a GraphQL endpoint uses in its bodies, as dio_graphql's
/// `GqlKeys`. Endpoints that follow the spec use the defaults.
@immutable
class GraphQLKeyNames {
  /// Creates key names; each defaults to the spec's name.
  const GraphQLKeyNames({
    this.query = 'query',
    this.operationName = 'operationName',
    this.variables = 'variables',
    this.data = 'data',
    this.errors = 'errors',
    this.extensions = 'extensions',
    this.operations = 'operations',
    this.map = 'map',
    this.errorCode = 'code',
    this.filePrefix = '',
    this.fileSuffix = '',
  });

  /// Reads a map such as `gql.keyNames` or one written by [toJson]; missing or
  /// non-string entries keep their defaults.
  factory GraphQLKeyNames.fromJson(Object? json) {
    if (json is! Map) return const GraphQLKeyNames();
    const d = GraphQLKeyNames();
    String read(String key, String fallback) => switch (json[key]) {
      final String v => v,
      _ => fallback,
    };
    return GraphQLKeyNames(
      query: read('query', d.query),
      operationName: read('operationName', d.operationName),
      variables: read('variables', d.variables),
      data: read('data', d.data),
      errors: read('errors', d.errors),
      extensions: read('extensions', d.extensions),
      operations: read('operations', d.operations),
      map: read('map', d.map),
      errorCode: read('errorCode', d.errorCode),
      filePrefix: read('filePrefix', d.filePrefix),
      fileSuffix: read('fileSuffix', d.fileSuffix),
    );
  }

  /// Request key of the document.
  final String query;

  /// Request key of the operation name.
  final String operationName;

  /// Request key of the variables.
  final String variables;

  /// Response key of the data.
  final String data;

  /// Response key of the errors list.
  final String errors;

  /// Response key of the extensions.
  final String extensions;

  /// Multipart field holding the JSON request.
  final String operations;

  /// Multipart field mapping file parts to variable paths.
  final String map;

  /// Key of an error's code, in its `extensions` or on the error itself.
  final String errorCode;

  /// Text before the index in a file part's name.
  final String filePrefix;

  /// Text after the index in a file part's name.
  final String fileSuffix;

  /// All names, keyed as in dio_graphql's `GqlKeys.toMap`.
  Map<String, String> toMap() => {
    'query': query,
    'operationName': operationName,
    'variables': variables,
    'data': data,
    'errors': errors,
    'extensions': extensions,
    'operations': operations,
    'map': map,
    'errorCode': errorCode,
    'filePrefix': filePrefix,
    'fileSuffix': fileSuffix,
  };

  /// The names that differ from the defaults, as `key → name`.
  Map<String, String> get custom {
    final defaults = const GraphQLKeyNames().toMap();
    return {
      for (final e in toMap().entries)
        if (defaults[e.key] != e.value) e.key: e.value,
    };
  }

  /// Only the names that differ from the defaults, to keep storage small.
  Map<String, dynamic> toJson() => custom;

  @override
  bool operator ==(Object other) =>
      other is GraphQLKeyNames && mapEquals(other.toMap(), toMap());

  @override
  int get hashCode => Object.hashAll(toMap().values);
}

/// What Dio Lens knows about a GraphQL request, captured when it was sent.
@immutable
class GraphQLInfoEntity {
  /// Creates the record.
  const GraphQLInfoEntity({
    required this.type,
    required this.source,
    this.name,
    this.retries = 0,
    this.hasUploads = false,
    this.keys = const GraphQLKeyNames(),
  });

  /// Reads a record written by [toJson].
  factory GraphQLInfoEntity.fromJson(Map<String, dynamic> json) =>
      GraphQLInfoEntity(
        type: json['type'] as String? ?? 'query',
        name: json['name'] as String?,
        source: json['source'] == 'dio_graphql'
            ? GraphQLSource.dioGraphql
            : GraphQLSource.shape,
        retries: (json['retries'] as num?)?.toInt() ?? 0,
        hasUploads: json['has_uploads'] == true,
        keys: GraphQLKeyNames.fromJson(json['keys']),
      );

  /// `query`, `mutation` or `subscription`.
  final String type;

  /// The operation name; null for an anonymous operation.
  final String? name;

  /// Where the request was recognised as GraphQL.
  final GraphQLSource source;

  /// How many times `GqlInterceptor.retry` had resent the request.
  final int retries;

  /// Whether the request is a multipart upload with files.
  final bool hasUploads;

  /// The key names of the endpoint.
  final GraphQLKeyNames keys;

  /// `query GetUser`, or `query anonymous` when unnamed.
  String get label => '$type ${name ?? 'anonymous'}';

  /// The record as JSON.
  Map<String, dynamic> toJson() => {
    'type': type,
    if (name != null) 'name': name,
    'source': source == GraphQLSource.dioGraphql ? 'dio_graphql' : 'shape',
    if (retries != 0) 'retries': retries,
    if (hasUploads) 'has_uploads': true,
    if (keys.custom.isNotEmpty) 'keys': keys.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is GraphQLInfoEntity &&
      other.type == type &&
      other.name == name &&
      other.source == source &&
      other.retries == retries &&
      other.hasUploads == hasUploads &&
      other.keys == keys;

  @override
  int get hashCode =>
      Object.hash(type, name, source, retries, hasUploads, keys);
}
