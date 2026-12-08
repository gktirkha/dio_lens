import '../entities/graphql_info_entity.dart';
import '../entities/graphql_payload.dart';

/// Recognises GraphQL requests: from dio_graphql's `gql.*` extras first, then
/// from the request itself.
abstract final class GraphQLDetector {
  /// The GraphQL info of a request, or null when it is not GraphQL.
  ///
  /// [extra] is the request's `RequestOptions.extra`; [body] is the captured
  /// request body (see `GraphQLPayload.read`).
  static GraphQLInfoEntity? detect({
    required Map<String, dynamic> extra,
    required Uri uri,
    Object? body,
    String? contentType,
  }) {
    final keys = GraphQLKeyNames.fromJson(extra[GraphQLExtraKeys.keyNames]);
    if (extra[GraphQLExtraKeys.operationType] case final String type) {
      return GraphQLInfoEntity(
        type: type,
        name: switch (extra[GraphQLExtraKeys.operationName]) {
          final String name when name.isNotEmpty => name,
          _ => null,
        },
        source: GraphQLSource.dioGraphql,
        retries: switch (extra[GraphQLExtraKeys.retries]) {
          final int n => n,
          _ => 0,
        },
        hasUploads: extra[GraphQLExtraKeys.hasUploads] == true,
        keys: keys,
      );
    }
    final payload = GraphQLPayload.read(
      uri: uri,
      body: body,
      contentType: contentType,
      keys: keys,
    );
    if (payload == null) return null;
    final op = operationOf(payload.document, payload.operationName);
    return GraphQLInfoEntity(
      type: op.type,
      name: op.name ?? payload.operationName,
      source: GraphQLSource.shape,
      hasUploads: payload.uploads.isNotEmpty,
      keys: keys,
    );
  }

  /// The type and name of the operation [document] runs: the one named
  /// [operationName] when given and present, otherwise the first. An
  /// anonymous `{ … }` operation is a query.
  static ({String type, String? name}) operationOf(
    String document, [
    String? operationName,
  ]) {
    final ops = _operations(document);
    if (ops.isEmpty) return (type: 'query', name: null);
    if (operationName != null) {
      for (final op in ops) {
        if (op.name == operationName) return op;
      }
    }
    return ops.first;
  }

  static final _token = RegExp(
    r'"""[\s\S]*?"""|"(?:[^"\\]|\\.)*"|#[^\n]*|[A-Za-z_]\w*|[{}()@]',
  );

  /// Top-level operation definitions, in order; fragments are skipped.
  static List<({String type, String? name})> _operations(String document) {
    final ops = <({String type, String? name})>[];
    var depth = 0;
    var parens = 0; // variable definitions, whose defaults may hold braces
    String? kind; // query, mutation, subscription or fragment, until its `{`
    String? name;
    var awaitingName = false;
    for (final m in _token.allMatches(document)) {
      final t = m[0]!;
      if (t.startsWith('"') || t.startsWith('#')) continue;
      if (t == '(' || t == ')') {
        parens = (parens + (t == '(' ? 1 : -1)).clamp(0, 1 << 20);
        awaitingName = false;
        continue;
      }
      if (parens > 0) continue;
      if (t == '}') {
        if (depth > 0) depth--;
        continue;
      }
      if (t == '{') {
        if (depth == 0) {
          if (kind == null) {
            ops.add((type: 'query', name: null));
          } else if (kind != 'fragment') {
            ops.add((type: kind, name: name));
          }
          kind = null;
          name = null;
          awaitingName = false;
        }
        depth++;
        continue;
      }
      if (depth != 0) continue;
      if (t == '@') {
        awaitingName = false;
      } else if (kind == null &&
          (t == 'query' ||
              t == 'mutation' ||
              t == 'subscription' ||
              t == 'fragment')) {
        kind = t;
        awaitingName = t != 'fragment';
      } else if (awaitingName) {
        name = t;
        awaitingName = false;
      }
    }
    return ops;
  }
}
