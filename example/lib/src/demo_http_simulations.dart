import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dio_lens/dio_lens.dart';

import 'demo_requests.dart';

const _host = 'httpbingo.org';

/// The HTTP rules the example passes to `DioLens.init`. They show in the
/// Simulations tab, where they can be edited or turned off.
List<DioLensSimulationRule> httpSimulations() => [
  // A made-up profile, answered after a second without calling httpbingo.
  DioLensSimulationRule.mockResponse(
    id: 'example-http-profile',
    name: 'Mock profile',
    match: DioLensSimulationMatch.endpoint('GET', _host, '/anything/profile'),
    body: jsonEncode({
      'id': 42,
      'name': 'Ava',
      'plan': 'pro',
      'features': ['export', 'share'],
    }),
    delay: const DioLensSimulationDelay.fixed(Duration(seconds: 1)),
  ),
  // The checkout service is down: a 503 with a JSON body and Retry-After.
  DioLensSimulationRule.httpError(
    id: 'example-http-checkout',
    name: 'Checkout down',
    match: DioLensSimulationMatch.endpoint('POST', _host, '/anything/checkout'),
    statusCode: 503,
    bodyType: DioLensSimulatedBodyType.json,
    body: jsonEncode({
      'error': 'service_unavailable',
      'message': 'Checkout is down for maintenance',
    }),
    responseHeaders: const [
      DioLensHeaderEdit(name: 'Retry-After', value: '120'),
    ],
  ),
];

/// Requests answered by [httpSimulations].
List<DemoRequest> httpSimulatedRequests(Dio dio) => [
  DemoRequest('GET', 'Mock profile', 'Made-up JSON after 1 s', () {
    return dio.get('/anything/profile');
  }),
  DemoRequest('POST', 'Checkout down', '503 with Retry-After', () {
    return dio.post(
      '/anything/checkout',
      data: {'cartId': 'c-381', 'total': 59.9},
    );
  }),
];
