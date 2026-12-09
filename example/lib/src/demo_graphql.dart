import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dio_lens/dio_lens.dart';

import 'demo_requests.dart';

/// Path of the example's GraphQL endpoint. httpbingo only echoes requests,
/// so [graphqlSimulations] answer them as a GraphQL server would.
const graphqlPath = '/anything/graphql';

const _host = 'httpbingo.org';

/// The GraphQL rules the example passes to `DioLens.init`: one per outcome.
/// They show in the Simulations tab, where they can be edited or turned off.
List<DioLensSimulationRule> graphqlSimulations() => [
  DioLensSimulationRule.graphql(
    id: 'example-gql-users',
    name: 'query Users',
    match: _operation('query', 'Users'),
    data: jsonEncode({
      'users': [
        {'id': 'u1', 'name': 'Ava', 'role': 'ADMIN'},
        {'id': 'u2', 'name': 'Ben', 'role': 'MEMBER'},
      ],
    }),
  ),
  DioLensSimulationRule.graphql(
    id: 'example-gql-user',
    name: 'query User',
    match: _operation('query', 'User'),
    data: jsonEncode({
      'user': {'id': 'u1', 'name': 'Ava', 'email': 'ava@example.com'},
    }),
  ),
  DioLensSimulationRule.graphql(
    id: 'example-gql-add-tags',
    name: 'mutation AddTags (partial)',
    match: _operation('mutation', 'AddTags'),
    data: jsonEncode({
      'addTags': [
        {'id': 't1', 'name': 'urgent'},
        null,
      ],
    }),
    errors: const [
      DioLensGraphQLError(
        message: 'Tag names must be lowercase',
        code: 'BAD_USER_INPUT',
        path: 'addTags.1',
      ),
    ],
    partial: true,
  ),
  DioLensSimulationRule.graphql(
    id: 'example-gql-upload',
    name: 'mutation UploadAvatar',
    match: _operation('mutation', 'UploadAvatar'),
    data: jsonEncode({
      'uploadAvatar': {'filename': 'avatar.png', 'size': 29},
    }),
  ),
  DioLensSimulationRule.graphql(
    id: 'example-gql-me',
    name: 'query Me (401)',
    match: _operation('query', 'Me'),
    statusCode: 401,
    errors: const [
      DioLensGraphQLError(
        message: 'You must be signed in',
        code: 'UNAUTHENTICATED',
        path: 'me',
      ),
    ],
  ),
  DioLensSimulationRule.graphql(
    id: 'example-gql-search',
    name: 'query Search (error)',
    match: _operation('query', 'Search'),
    errors: const [
      DioLensGraphQLError(
        message: 'Search is unavailable',
        code: 'INTERNAL_SERVER_ERROR',
        path: 'search',
      ),
    ],
  ),
];

DioLensSimulationMatch _operation(String type, String name) =>
    DioLensSimulationMatch(
      host: _host,
      path: graphqlPath,
      operationType: type,
      operationName: name,
    );

/// GraphQL requests as an app sends them without a GraphQL client: a JSON
/// body, the URL, a multipart upload, and outcomes from success to errors.
/// Each one is answered by a rule in [graphqlSimulations], except the last,
/// which reaches httpbingo and gets back an echo that is not GraphQL.
List<DemoRequest> graphqlRequests(Dio dio) => [
  DemoRequest('POST', 'query Users', 'JSON body → data', () {
    return _post(
      dio,
      r'''
query Users($role: Role, $first: Int) {
  users(role: $role, first: $first) { id name role }
}''',
      'Users',
      {'role': 'ADMIN', 'first': 10},
    );
  }),
  DemoRequest('GET', 'query User', 'In the URL → data', () {
    return dio.get(
      graphqlPath,
      queryParameters: {
        'query': r'query User($id: ID!) { user(id: $id) { id name email } }',
        'operationName': 'User',
        'variables': jsonEncode({'id': 'u1'}),
      },
    );
  }),
  DemoRequest('POST', 'mutation AddTags', 'Partial data and an error', () {
    return _post(
      dio,
      r'''
mutation AddTags($tags: [String!]!) {
  addTags(tags: $tags) { id name }
}''',
      'AddTags',
      {
        'tags': ['urgent', 'Later'],
      },
    );
  }),
  DemoRequest('POST', 'mutation UploadAvatar', 'Multipart upload', () {
    // The GraphQL multipart request spec: operations, map, then the files.
    return dio.post(
      graphqlPath,
      data: FormData.fromMap({
        'operations': jsonEncode({
          'query':
              r'mutation UploadAvatar($file: Upload!) '
              r'{ uploadAvatar(file: $file) { filename size } }',
          'operationName': 'UploadAvatar',
          'variables': {'file': null},
        }),
        'map': jsonEncode({
          '0': ['variables.file'],
        }),
        '0': MultipartFile.fromString(
          'pretend these are image bytes',
          filename: 'avatar.png',
        ),
      }),
    );
  }),
  DemoRequest('POST', 'query Me', '401 UNAUTHENTICATED', () {
    return _post(dio, 'query Me { me { id name } }', 'Me', const {});
  }),
  DemoRequest('POST', 'query Search', 'Errors and no data', () {
    return _post(
      dio,
      r'''
query Search($text: String!) {
  search(text: $text) { id }
}''',
      'Search',
      {'text': 'ava'},
    );
  }),
  DemoRequest('POST', 'mutation Login', 'Masked password, no rule', () {
    // password is in redactedVariables by default. No rule matches, so
    // httpbingo answers with its echo: a response that is not GraphQL.
    return _post(
      dio,
      r'''
mutation Login($email: String!, $password: String!) {
  login(email: $email, password: $password) { token }
}''',
      'Login',
      {'email': 'ava@example.com', 'password': 'hunter2'},
    );
  }),
];

Future<Response<dynamic>> _post(
  Dio dio,
  String query,
  String operationName,
  Map<String, Object?> variables,
) {
  return dio.post(
    graphqlPath,
    data: {
      'query': query,
      'operationName': operationName,
      'variables': variables,
    },
  );
}
