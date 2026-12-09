import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/enums/dio_lens_mode.dart';
import '../enums/dio_lens_bubble_position.dart';
import '../enums/dio_lens_delete_confirmation.dart';
import '../enums/dio_lens_notification_position.dart';
import '../enums/dio_lens_redaction_target.dart';
import '../enums/dio_lens_request_kind.dart';
import '../enums/dio_lens_retention.dart';

part 'dio_lens_settings.freezed.dart';
part 'dio_lens_settings.g.dart';

const int _unlimitedBodyBytes = -1;

Object? _readMaxBodyBytes(Map<dynamic, dynamic> json, String key) =>
    json.containsKey(key) ? json[key] ?? _unlimitedBodyBytes : null;

int? _maxBodyBytesFromJson(Object? value) =>
    value == _unlimitedBodyBytes ? null : (value as num?)?.toInt();

/// Stored targets, or those of a `redaction_mode` stored before 2.0.0, e.g.
/// `ui_clipboard`, `all` or `none`.
Object? _readRedactionTargets(Map<dynamic, dynamic> json, String key) {
  if (json.containsKey(key)) return json[key];
  final mode = json['redaction_mode'];
  if (mode is! String) return null;
  return switch (mode) {
    'all' ||
    'redact' => [for (final t in DioLensRedactionTarget.values) t.name],
    'none' || 'off' => const <String>[],
    _ => [
      for (final t in DioLensRedactionTarget.values)
        if (mode.split('_').contains(t.name)) t.name,
    ],
  };
}

/// User-adjustable Dio Lens settings, persisted through `DioLensStorage`.
/// Values passed to `DioLens.init` are only the starting point: once the user
/// changes something in the settings screen, the stored copy wins.
@freezed
abstract class DioLensSettings with _$DioLensSettings {
  const DioLensSettings._();

  /// Creates settings; every value has a default.
  @Assert(
    'maxRequests >= DioLensSettings.minRequests && '
        'maxRequests <= DioLensSettings.maxRequestsLimit',
    'maxRequests must be between 10 and 10000',
  )
  @Assert(
    'maxBodyBytes == null || maxBodyBytes > 0',
    'maxBodyBytes must be positive, or null for unlimited',
  )
  const factory DioLensSettings({
    /// Most requests kept; the oldest are removed past this limit (10 to
    /// 10,000).
    @JsonKey(name: 'max_requests') @Default(500) int maxRequests,

    /// Largest body kept, in bytes (see `DioLensSizeUnit`). Bigger text and
    /// JSON bodies are stored truncated, bigger images without a preview; sizes
    /// still report the full body. Null keeps every body whole.
    @JsonKey(
      name: 'max_body_bytes',
      readValue: _readMaxBodyBytes,
      fromJson: _maxBodyBytesFromJson,
    )
    @Default(DioLensSettings.defaultMaxBodyBytes)
    int? maxBodyBytes,

    /// How long captured requests are kept on the device.
    @JsonKey(name: 'retention')
    @Default(DioLensRetention.oneDay)
    DioLensRetention retention,

    /// Show a banner over the host app when a request finishes.
    @JsonKey(name: 'show_notification') @Default(true) bool showNotification,

    /// Where the request-finished banner appears.
    @JsonKey(name: 'notification_position')
    @Default(DioLensNotificationPosition.top)
    DioLensNotificationPosition notificationPosition,

    /// How long the request-finished banner stays on screen (2 to 15 seconds).
    @JsonKey(name: 'notification_duration')
    @Default(Duration(seconds: 4))
    Duration notificationDuration,

    /// Show the floating bubble that opens Dio Lens.
    @JsonKey(name: 'show_bubble') @Default(true) bool showBubble,

    /// Corner where the floating bubble starts.
    @JsonKey(name: 'bubble_position')
    @Default(DioLensBubblePosition.bottomEnd)
    DioLensBubblePosition bubblePosition,

    /// Code only: the build modes in which [redactionTargets], [redactedHeaders],
    /// [redactedQueryParams] and [redactedVariables] stay as given to `DioLens.init`; stored
    /// settings, the settings sheet and `DioLens.updateSettings` can't change
    /// them there. Never locked by default. Never stored.
    @JsonKey(includeFromJson: false, includeToJson: false)
    @Default(DioLensMode.disabled)
    DioLensMode lockRedaction,

    /// Code only: the build modes in which captured requests can be deleted
    /// from the UI, one by one or all at once. Elsewhere the Delete and Clear
    /// all buttons are hidden; `DioLens.clear` and retention still remove
    /// requests. Always allowed by default. Never stored, and stored settings,
    /// the settings sheet and `DioLens.updateSettings` can't change it.
    @JsonKey(includeFromJson: false, includeToJson: false)
    @Default(DioLensMode.enabled)
    DioLensMode allowDelete,

    /// Code only: the build modes in which API simulation is available: the
    /// Simulations tab, the Simulate action and every rule. Elsewhere no rule
    /// applies and requests go to the server as usual. Debug only by default.
    /// Never stored, and stored settings, the settings sheet and
    /// `DioLens.updateSettings` can't change it.
    @JsonKey(includeFromJson: false, includeToJson: false)
    @Default(DioLensMode.debug)
    DioLensMode allowSimulation,

    /// Code only: the tabs of the request list's All / HTTP / GQL switch, in
    /// the order given. The first is picked when the inspector opens. With a
    /// single kind the switch is hidden and the list always shows that kind:
    /// `{DioLensRequestKind.graphql}` lists only GraphQL requests. An empty
    /// set counts as `{DioLensRequestKind.all}`. Never
    /// stored, and stored settings, the settings sheet and
    /// `DioLens.updateSettings` can't change it.
    @JsonKey(includeFromJson: false, includeToJson: false)
    @Default(DioLensSettings.defaultRequestKinds)
    Set<DioLensRequestKind> requestKinds,

    /// The kinds of delete that ask first: deleting one request, clearing
    /// all of them, both or neither. Clearing all asks by default.
    @JsonKey(name: 'delete_confirmation')
    @Default(DioLensSettings.defaultDeleteConfirmation)
    Set<DioLensDeleteConfirmation> deleteConfirmation,

    /// Where the values of [redactedHeaders], [redactedQueryParams] and
    /// [redactedVariables] are masked: any of the UI, the clipboard, console logs and external
    /// (exports and shared reports). Empty turns redaction off.
    @JsonKey(name: 'redaction_targets', readValue: _readRedactionTargets)
    @Default(DioLensSettings.allRedactionTargets)
    Set<DioLensRedactionTarget> redactionTargets,

    /// Header names masked for [redactionTargets], in requests and
    /// responses; matched case-insensitively.
    @JsonKey(name: 'redacted_headers')
    @Default(DioLensSettings.defaultRedactedHeaders)
    List<String> redactedHeaders,

    /// Query parameter names masked for [redactionTargets]; matched
    /// case-insensitively.
    @JsonKey(name: 'redacted_query_params')
    @Default(DioLensSettings.defaultRedactedQueryParams)
    List<String> redactedQueryParams,

    /// GraphQL variable names masked for [redactionTargets], at any depth of
    /// the variables (`input.password` too); matched case-insensitively.
    @JsonKey(name: 'redacted_variables')
    @Default(DioLensSettings.defaultRedactedVariables)
    List<String> redactedVariables,

    /// Response header names suggested in the simulation editor, after those
    /// tied to the rule's status.
    @JsonKey(name: 'suggested_response_headers')
    @Default(DioLensSettings.defaultSuggestedResponseHeaders)
    List<String> suggestedResponseHeaders,

    /// Request header names suggested when a simulation rule changes the
    /// request.
    @JsonKey(name: 'suggested_request_headers')
    @Default(DioLensSettings.defaultSuggestedRequestHeaders)
    List<String> suggestedRequestHeaders,

    /// Theme of the Dio Lens UI: light, dark or system (follows the device).
    @JsonKey(name: 'theme_mode') @Default(ThemeMode.system) ThemeMode themeMode,

    /// Whether a GraphQL answer with errors (partial data, or errors and no
    /// data) counts as a failed request in badges, filters and stats, even
    /// with a 2xx status. A body that is not GraphQL always counts as failed.
    @JsonKey(name: 'graphql_errors_are_failures')
    @Default(true)
    bool graphqlErrorsAreFailures,
  }) = _DioLensSettings;

  /// Reads settings stored by `toJson`.
  factory DioLensSettings.fromJson(Map<String, dynamic> json) =>
      _$DioLensSettingsFromJson(json);

  /// Every request list tab, All first; the default of [requestKinds].
  static const Set<DioLensRequestKind> defaultRequestKinds = {
    DioLensRequestKind.all,
    DioLensRequestKind.http,
    DioLensRequestKind.graphql,
  };

  /// Every redaction target; the default.
  static const Set<DioLensRedactionTarget> allRedactionTargets = {
    DioLensRedactionTarget.ui,
    DioLensRedactionTarget.clipboard,
    DioLensRedactionTarget.console,
    DioLensRedactionTarget.external,
  };

  /// Response headers suggested in the simulation editor by default.
  static const List<String> defaultSuggestedResponseHeaders = [
    'Set-Cookie',
    'Cache-Control',
    'Content-Type',
    'Content-Encoding',
    'X-Request-Id',
    'X-RateLimit-Remaining',
  ];

  /// Request headers suggested in the simulation editor by default.
  static const List<String> defaultSuggestedRequestHeaders = [
    'Authorization',
    'Accept-Language',
    'Accept',
    'User-Agent',
    'X-App-Version',
    'Cookie',
  ];

  /// Header names masked by default.
  static const List<String> defaultRedactedHeaders = [
    'authorization',
    'cookie',
    'set-cookie',
    'x-api-key',
  ];

  /// Query parameter names masked by default.
  static const List<String> defaultRedactedQueryParams = [
    'token',
    'apikey',
    'password',
  ];

  /// GraphQL variable names masked by default.
  static const List<String> defaultRedactedVariables = [
    'password',
    'token',
    'secret',
  ];

  /// Whether the GraphQL variable [name] is masked for [target] (the UI by
  /// default). Case-insensitive.
  bool isVariableRedacted(
    String name, {
    DioLensRedactionTarget target = DioLensRedactionTarget.ui,
  }) => redactionTargets.contains(target) && _matches(redactedVariables, name);

  /// Whether the header [name] is masked for [target] (the UI by default).
  /// Case-insensitive.
  bool isHeaderRedacted(
    String name, {
    DioLensRedactionTarget target = DioLensRedactionTarget.ui,
  }) => redactionTargets.contains(target) && _matches(redactedHeaders, name);

  /// Whether the query parameter [name] is masked for [target] (the UI by
  /// default). Case-insensitive.
  bool isQueryParamRedacted(
    String name, {
    DioLensRedactionTarget target = DioLensRedactionTarget.ui,
  }) =>
      redactionTargets.contains(target) && _matches(redactedQueryParams, name);

  /// Whether redaction is locked by code in this build (see
  /// [lockRedaction]).
  bool get isRedactionLocked => lockRedaction.isEnabled;

  /// Whether requests can be deleted from the UI in this build (see
  /// [allowDelete]).
  bool get isDeleteAllowed => allowDelete.isEnabled;

  /// Whether API simulation is available in this build (see
  /// [allowSimulation]).
  bool get isSimulationAllowed => allowSimulation.isEnabled;

  /// Whether a delete of [kind] asks for confirmation first.
  bool confirmsDelete(DioLensDeleteConfirmation kind) =>
      deleteConfirmation.contains(kind);

  /// Deletes that ask first by default: clearing all.
  static const Set<DioLensDeleteConfirmation> defaultDeleteConfirmation = {
    DioLensDeleteConfirmation.all,
  };

  static bool _matches(List<String> keys, String name) {
    final lower = name.toLowerCase();
    return keys.any((key) => key.toLowerCase() == lower);
  }

  /// Default largest body kept: 1 MB.
  static const int defaultMaxBodyBytes = 1024 * 1024;

  /// Lowest allowed max requests.
  static const int minRequests = 10;

  /// Highest allowed max requests.
  static const int maxRequestsLimit = 10000;

  /// Quick picks offered next to the max requests input.
  static const List<int> maxRequestsPresets = [100, 200, 500, 1000];

  /// Shortest allowed banner duration.
  static const Duration minNotificationDuration = Duration(seconds: 2);

  /// Longest allowed banner duration.
  static const Duration maxNotificationDuration = Duration(seconds: 15);
}
