// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dio_lens_settings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DioLensSettings _$DioLensSettingsFromJson(Map<String, dynamic> json) =>
    _DioLensSettings(
      maxRequests: (json['max_requests'] as num?)?.toInt() ?? 500,
      maxBodyBytes: _readMaxBodyBytes(json, 'max_body_bytes') == null
          ? DioLensSettings.defaultMaxBodyBytes
          : _maxBodyBytesFromJson(_readMaxBodyBytes(json, 'max_body_bytes')),
      retention:
          $enumDecodeNullable(_$DioLensRetentionEnumMap, json['retention']) ??
          DioLensRetention.oneDay,
      showNotification: json['show_notification'] as bool? ?? true,
      notificationPosition:
          $enumDecodeNullable(
            _$DioLensNotificationPositionEnumMap,
            json['notification_position'],
          ) ??
          DioLensNotificationPosition.top,
      notificationDuration: json['notification_duration'] == null
          ? const Duration(seconds: 4)
          : Duration(
              microseconds: (json['notification_duration'] as num).toInt(),
            ),
      showBubble: json['show_bubble'] as bool? ?? true,
      bubblePosition:
          $enumDecodeNullable(
            _$DioLensBubblePositionEnumMap,
            json['bubble_position'],
          ) ??
          DioLensBubblePosition.bottomEnd,
      deleteConfirmation:
          (json['delete_confirmation'] as List<dynamic>?)
              ?.map((e) => $enumDecode(_$DioLensDeleteConfirmationEnumMap, e))
              .toSet() ??
          DioLensSettings.defaultDeleteConfirmation,
      redactionTargets:
          (_readRedactionTargets(json, 'redaction_targets') as List<dynamic>?)
              ?.map((e) => $enumDecode(_$DioLensRedactionTargetEnumMap, e))
              .toSet() ??
          DioLensSettings.allRedactionTargets,
      redactedHeaders:
          (json['redacted_headers'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          DioLensSettings.defaultRedactedHeaders,
      redactedQueryParams:
          (json['redacted_query_params'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          DioLensSettings.defaultRedactedQueryParams,
      redactedVariables:
          (json['redacted_variables'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          DioLensSettings.defaultRedactedVariables,
      suggestedResponseHeaders:
          (json['suggested_response_headers'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          DioLensSettings.defaultSuggestedResponseHeaders,
      suggestedRequestHeaders:
          (json['suggested_request_headers'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          DioLensSettings.defaultSuggestedRequestHeaders,
      themeMode:
          $enumDecodeNullable(_$ThemeModeEnumMap, json['theme_mode']) ??
          ThemeMode.system,
      graphqlErrorsAreFailures:
          json['graphql_errors_are_failures'] as bool? ?? true,
    );

Map<String, dynamic> _$DioLensSettingsToJson(
  _DioLensSettings instance,
) => <String, dynamic>{
  'max_requests': instance.maxRequests,
  'max_body_bytes': instance.maxBodyBytes,
  'retention': _$DioLensRetentionEnumMap[instance.retention]!,
  'show_notification': instance.showNotification,
  'notification_position':
      _$DioLensNotificationPositionEnumMap[instance.notificationPosition]!,
  'notification_duration': instance.notificationDuration.inMicroseconds,
  'show_bubble': instance.showBubble,
  'bubble_position': _$DioLensBubblePositionEnumMap[instance.bubblePosition]!,
  'delete_confirmation': instance.deleteConfirmation
      .map((e) => _$DioLensDeleteConfirmationEnumMap[e]!)
      .toList(),
  'redaction_targets': instance.redactionTargets
      .map((e) => _$DioLensRedactionTargetEnumMap[e]!)
      .toList(),
  'redacted_headers': instance.redactedHeaders,
  'redacted_query_params': instance.redactedQueryParams,
  'redacted_variables': instance.redactedVariables,
  'suggested_response_headers': instance.suggestedResponseHeaders,
  'suggested_request_headers': instance.suggestedRequestHeaders,
  'theme_mode': _$ThemeModeEnumMap[instance.themeMode]!,
  'graphql_errors_are_failures': instance.graphqlErrorsAreFailures,
};

const _$DioLensRetentionEnumMap = {
  DioLensRetention.session: 'session',
  DioLensRetention.oneHour: 'one_hour',
  DioLensRetention.oneDay: 'one_day',
  DioLensRetention.sevenDays: 'seven_days',
  DioLensRetention.always: 'always',
};

const _$DioLensNotificationPositionEnumMap = {
  DioLensNotificationPosition.top: 'top',
  DioLensNotificationPosition.center: 'center',
  DioLensNotificationPosition.bottom: 'bottom',
};

const _$DioLensBubblePositionEnumMap = {
  DioLensBubblePosition.topStart: 'top_start',
  DioLensBubblePosition.topEnd: 'top_end',
  DioLensBubblePosition.bottomStart: 'bottom_start',
  DioLensBubblePosition.bottomEnd: 'bottom_end',
};

const _$DioLensDeleteConfirmationEnumMap = {
  DioLensDeleteConfirmation.single: 'single',
  DioLensDeleteConfirmation.all: 'all',
};

const _$DioLensRedactionTargetEnumMap = {
  DioLensRedactionTarget.ui: 'ui',
  DioLensRedactionTarget.clipboard: 'clipboard',
  DioLensRedactionTarget.console: 'console',
  DioLensRedactionTarget.external: 'external',
};

const _$ThemeModeEnumMap = {
  ThemeMode.system: 'system',
  ThemeMode.light: 'light',
  ThemeMode.dark: 'dark',
};
