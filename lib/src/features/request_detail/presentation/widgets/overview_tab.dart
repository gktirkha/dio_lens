import 'package:material_ui/material_ui.dart';

import '../../../../core/enums/request_status_class.dart';
import '../../../graphql/domain/entities/graphql_info_entity.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../theme/dio_lens_theme.dart';
import '../../../settings/domain/entities/dio_lens_settings.dart';
import '../../../settings/domain/enums/dio_lens_redaction_target.dart';
import '../../../settings/domain/utils/request_redactor.dart';
import '../../domain/entities/request_detail_entity.dart';
import '../../../graphql/presentation/widgets/graphql_widgets.dart';
import 'key_value_box.dart';
import 'overview_widgets.dart';

/// Overview tab: URL parts, status, timing, sizes, query params and the cURL
/// command. Values are shown masked for the UI redaction target and copied
/// masked for the clipboard target.
class OverviewTab extends StatelessWidget {
  /// Creates the tab.
  const OverviewTab({
    super.key,
    required this.request,
    this.settings = const DioLensSettings(),
    this.leading,
  });

  /// Shown first, e.g. the Simulation box of a simulated request.
  final Widget? leading;

  /// The request shown.
  final RequestDetailEntity request;

  /// Decides which query values are masked.
  final DioLensSettings settings;

  static String _readable(Uri uri) {
    try {
      return Uri.decodeFull('$uri');
    } on ArgumentError {
      return '$uri';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final shown = RequestRedactor.redact(request, settings);
    final copied = RequestRedactor.redact(
      request,
      settings,
      target: DioLensRedactionTarget.clipboard,
    );
    final params = request.queryParameters;
    final statusClass = request.statusClass;
    final graphqlErrors = request.graphqlResult?.errors.length ?? 0;
    final graphqlFailed = request.graphqlFailed(
      errorsAreFailures: settings.graphqlErrorsAreFailures,
    );
    final baseStatusText = switch (statusClass) {
      RequestStatusClass.pending => 'PENDING',
      RequestStatusClass.error =>
        'ERR${request.errorLabel == null ? '' : ' · ${request.errorLabel}'}',
      _ => '${request.statusCode ?? 'ERR'}',
    };
    final socket = request.socket;
    final statusText = socket != null
        ? (socket.end?.label ?? 'Live')
        : graphqlErrors > 0
        ? '$baseStatusText · $graphqlErrors GraphQL error'
              '${graphqlErrors == 1 ? '' : 's'}'
        : request.graphqlResult?.status == GraphQLStatus.invalid
        ? '$baseStatusText · not a GraphQL response'
        : baseStatusText;
    final httpColor = switch (statusClass) {
      RequestStatusClass.success => theme.success,
      RequestStatusClass.clientError => theme.warning,
      RequestStatusClass.serverError ||
      RequestStatusClass.error => theme.danger,
      _ => null,
    };
    // Partial data on a 2xx is a warning; errors and no data, or a body that
    // is not GraphQL, are failures.
    final statusColor = socket != null
        ? (socket.end == null || socket.end!.isClean
              ? theme.success
              : theme.danger)
        : !graphqlFailed
        ? httpColor
        : request.graphqlResult?.status == GraphQLStatus.partial &&
              statusClass == RequestStatusClass.success
        ? theme.warning
        : theme.danger;

    final fields = <Widget>[
      ?leading,
      if (request.graphql != null) GraphQLOverviewBox(request: request),
      OverviewField(
        label: 'Full URL',
        value: _readable(shown.uri),
        copyValue: _readable(copied.uri),
      ),
      OverviewField(label: 'Host', value: request.host),
      OverviewField(label: 'Path', value: request.path),
      if (params.isNotEmpty)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const OverviewLabel('Query params'),
            const SizedBox(height: 6),
            KeyValueBox(
              title: 'Query',
              entries: [
                for (final p in params)
                  KeyValueEntry(
                    p.key,
                    p.value,
                    redacted: settings.isQueryParamRedacted(p.key),
                    copyRedacted: settings.isQueryParamRedacted(
                      p.key,
                      target: DioLensRedactionTarget.clipboard,
                    ),
                  ),
              ],
              copyAllLabel: 'Query params',
            ),
          ],
        ),
      OverviewField(label: 'Method', value: request.method),
      OverviewField(
        label: 'Status',
        value: statusText,
        copyable: false,
        valueColor: statusColor,
      ),
      OverviewField(label: 'Protocol', value: request.protocol),
      OverviewField(
        label: 'Start time',
        value: FormatUtils.clockTime(request.startedAt),
      ),
      OverviewField(
        label: 'Duration',
        value: FormatUtils.duration(request.duration),
      ),
      OverviewField(
        label: 'Request size',
        value: FormatUtils.bytes(request.requestSize),
      ),
      OverviewField(
        label: 'Response size',
        value: FormatUtils.bytes(request.responseSize),
      ),
      OverviewField(label: 'Request type', value: request.requestContentType),
      OverviewField(label: 'Response type', value: request.responseContentType),
      CurlSection(command: shown.curl, copyCommand: copied.curl),
    ];

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: fields.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (_, i) => fields[i],
    );
  }
}
