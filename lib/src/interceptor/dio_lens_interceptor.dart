import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/runtime/dio_lens_runtime.dart';
import '../core/storage/dio_lens_store.dart';
import '../features/graphql/domain/entities/graphql_info_entity.dart';
import '../features/request_detail/domain/entities/request_detail_entity.dart';
import '../features/console/data/dio_lens_console_logger.dart';
import '../features/console/domain/entities/dio_lens_console_settings.dart';
import 'request_capture.dart';
import '../features/simulation/data/dio_lens_simulation_adapter.dart';
import '../features/simulation/data/dio_lens_simulation_store.dart';
import '../features/simulation/domain/entities/request_simulation_entity.dart';

/// Records every request made through the Dio it is added to, stores it and
/// shows the request-finished banner. Add it last; pass the Dio so Replay can
/// re-send through it, and a name to tell Dios with the same base URL apart.
///
/// Also prints each request, response and error to the console, in the build
/// modes given as `consoleMode` to `DioLens.init`; [consoleSettings] choose
/// what is printed and [logPrint] where.
class DioLensInterceptor extends Interceptor {
  /// Creates the interceptor for an optional Dio and name.
  DioLensInterceptor({
    this._dio,
    this._name,
    DioLensConsoleSettings? consoleSettings,
    void Function(Object)? logPrint,
  }) : _consoleLogger = DioLensConsoleLogger(
         settings: consoleSettings ?? const DioLensConsoleSettings(),
         logPrint:
             logPrint ?? ((Object o) => log(o.toString(), name: 'dio_lens')),
       );

  final Dio? _dio;

  final String? _name;

  static const String _captureKey = 'dio_lens_capture';

  /// Captures whose response or error reached Dio Lens.
  static final Expando<bool> _finishing = Expando('dio_lens_finishing');
  static const String _timeStampKey = '_dio_lens_timeStamp_';

  final DioLensConsoleLogger _consoleLogger;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_timeStampKey] = DateTime.now().millisecondsSinceEpoch;

    final runtime = DioLensRuntime.current;
    if (runtime != null && runtime.consoleEnabled) {
      _consoleLogger.logRequest(options, runtime.store.settings.value);
    }

    _guard(() {
      if (runtime == null || !runtime.uiEnabled) return;
      final store = runtime.store;
      final id = runtime.nextRequestId();
      if (_name case final name?) {
        options.extra[DioLensSimulationAdapter.clientKey] = name;
      }
      if (_dio case final dio?) {
        runtime.replayer.register(id, dio, options: options, name: _name);
        if (runtime.isSimulationAllowed) {
          DioLensSimulationAdapter.install(dio, store: _simulationStore);
        }
      } else {
        _warnMissingDio();
        if (runtime.isSimulationAllowed) {
          runtime.simulations.noteClientWithoutDio(_name);
        }
      }
      _settleRetried(options, store);
      final capture =
          RequestCapture.pending(
            id: id,
            startedAt: DateTime.now(),
            options: options,
            maxBodyBytes: store.settings.value.maxBodyBytes,
            clientName: _name,
          ).then((request) async {
            await store.add(request);
            return request;
          });
      options.extra[_captureKey] = capture;
      capture.then<void>((_) {}, onError: _log);
    });

    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final finishedAt = DateTime.now();
    _guard(
      () => _finish(
        response.requestOptions,
        finishedAt: finishedAt,
        response: response,
      ),
    );
    final runtime = DioLensRuntime.current;
    if (runtime != null && runtime.consoleEnabled) {
      _consoleLogger.logResponse(response, runtime.store.settings.value);
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final finishedAt = DateTime.now();
    _guard(
      () => _finish(
        err.requestOptions,
        finishedAt: finishedAt,
        response: err.response,
        error: err,
      ),
    );
    final runtime = DioLensRuntime.current;
    if (runtime != null && runtime.consoleEnabled) {
      _consoleLogger.logError(err, runtime.store.settings.value);
    }
    handler.next(err);
  }

  void _finish(
    RequestOptions options, {
    required DateTime finishedAt,
    Response<dynamic>? response,
    DioException? error,
  }) {
    final runtime = DioLensRuntime.current;
    if (runtime == null || !runtime.uiEnabled) return;
    final capture = options.extra[_captureKey];
    if (capture is! Future<RequestDetailEntity>) return;
    _finishing[capture] = true;

    Future<void> finish() async {
      final request = await capture;
      final store = runtime.store;
      final captured = response != null
          ? await RequestCapture.completed(
              request,
              response,
              finishedAt: finishedAt,
              maxBodyBytes: store.settings.value.maxBodyBytes,
            )
          : RequestCapture.failed(request, error!, finishedAt: finishedAt);
      final finished =
          switch (options.extra[DioLensSimulationAdapter.extraKey]) {
            final RequestSimulationEntity simulation => captured.copyWith(
              simulation: simulation,
            ),
            _ => captured,
          };
      await store.update(finished);

      final settings = store.settings.value;
      if (settings.showNotification) {
        runtime.banner.show(
          finished,
          duration: settings.notificationDuration,
          position: settings.notificationPosition,
          graphqlErrorsAreFailures: settings.graphqlErrorsAreFailures,
        );
      }
    }

    finish().catchError(_log);
  }

  /// A dio_graphql retry copies the request's `extra`, capture included. When
  /// that capture never finished, an interceptor before Dio Lens answered the
  /// request with this retry, so it is settled now instead of staying pending.
  static void _settleRetried(RequestOptions options, DioLensStore store) {
    final original = options.extra[_captureKey];
    final retry = options.extra[GraphQLExtraKeys.retries];
    if (original is! Future<RequestDetailEntity> ||
        retry is! int ||
        retry < 1 ||
        _finishing[original] == true) {
      return;
    }
    _finishing[original] = true;
    final startedAt = DateTime.now();
    original
        .then(
          (request) => store.update(
            RequestCapture.retried(
              request,
              retry: retry,
              finishedAt: startedAt,
            ),
          ),
        )
        .catchError(_log);
  }

  static DioLensSimulationStore? _simulationStore() {
    final runtime = DioLensRuntime.current;
    if (runtime == null || !runtime.isSimulationAllowed) return null;
    return runtime.simulations;
  }

  static bool _warnedMissingDio = false;

  static void _warnMissingDio() {
    if (_warnedMissingDio) return;
    _warnedMissingDio = true;
    debugPrint(
      'DioLens: DioLensInterceptor was added without its Dio, so Replay '
      'falls back to a plain Dio (your interceptors, base options and '
      'adapter will not apply). Pass the Dio to the interceptor:\n'
      '  dio.interceptors.add(DioLensInterceptor(dio: dio));',
    );
  }

  static void _guard(VoidCallback capture) {
    try {
      capture();
    } catch (error, stack) {
      _log(error, stack);
    }
  }

  static void _log(Object error, StackTrace stack) =>
      debugPrint('DioLens: could not capture request: $error\n$stack');
}
