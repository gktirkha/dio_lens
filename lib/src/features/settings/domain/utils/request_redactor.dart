import '../../../request_detail/domain/entities/request_detail_entity.dart';
import '../entities/dio_lens_settings.dart';
import '../enums/dio_lens_redaction_target.dart';

/// Masks sensitive values in a captured request before it leaves Dio Lens
/// (export, share), as the redaction settings say.
abstract final class RequestRedactor {
  /// Replaces masked header and query values.
  static const String mask = '[REDACTED]';

  /// The request with redacted headers and query values masked for [target]
  /// (the UI by default).
  static RequestDetailEntity redact(
    RequestDetailEntity request,
    DioLensSettings settings, {
    DioLensRedactionTarget target = DioLensRedactionTarget.ui,
  }) {
    Map<String, String> headers(Map<String, String> all) => {
      for (final e in all.entries)
        e.key: settings.isHeaderRedacted(e.key, target: target)
            ? mask
            : e.value,
    };
    Uri url(Uri uri) => !uri.hasQuery || uri.query.isEmpty
        ? uri
        : uri.replace(
            query: [
              for (final pair in uri.query.split('&'))
                if (pair.isNotEmpty) _maskPair(pair, settings, target),
            ].join('&'),
          );
    final simulation = request.simulation;
    final sent = simulation?.sentAs;
    return request.copyWith(
      requestHeaders: headers(request.requestHeaders),
      responseHeaders: headers(request.responseHeaders),
      uri: url(request.uri),
      simulation: sent == null
          ? simulation
          : simulation!.withSentAs(
              sent.copyWith(uri: url(sent.uri), headers: headers(sent.headers)),
            ),
    );
  }

  static String _maskPair(
    String pair,
    DioLensSettings settings,
    DioLensRedactionTarget target,
  ) {
    final i = pair.indexOf('=');
    final key = Uri.decodeQueryComponent(i < 0 ? pair : pair.substring(0, i));
    if (!settings.isQueryParamRedacted(key, target: target)) return pair;
    return '${Uri.encodeQueryComponent(key)}=$mask';
  }
}
