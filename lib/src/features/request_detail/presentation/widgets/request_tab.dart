import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/format_utils.dart';
import '../../../../theme/dio_lens_theme.dart';
import '../../../simulation/presentation/widgets/simulation_widgets.dart';

import '../../../settings/domain/entities/dio_lens_settings.dart';
import '../../../settings/domain/enums/dio_lens_redaction_target.dart';
import '../../../settings/domain/utils/request_redactor.dart';
import '../../domain/entities/request_detail_entity.dart';
import '../../../graphql/presentation/widgets/graphql_widgets.dart';
import 'body_view.dart';
import 'collapsible_section.dart';
import 'key_value_box.dart';
import 'overview_widgets.dart';

/// Request tab: headers, query params and the request body.
class RequestTab extends StatelessWidget {
  /// Creates the tab.
  const RequestTab({
    super.key,
    required this.request,
    this.settings = const DioLensSettings(),
    this.sentView,
  });

  /// Whether the request as sent (after a simulation rule changed it) is
  /// shown instead of the original; null shows the original.
  final ValueNotifier<bool>? sentView;

  /// The request shown.
  final RequestDetailEntity request;

  /// Decides which headers, query params and GraphQL variables are masked.
  final DioLensSettings settings;

  @override
  Widget build(BuildContext context) {
    final sent = request.simulation?.sentAs;
    final view = sentView;
    if (sent == null || view == null) return _content(context, request, null);
    return ValueListenableBuilder<bool>(
      valueListenable: view,
      builder: (context, showSent, _) {
        final shown = showSent
            ? request.copyWith(
                method: sent.method,
                uri: sent.uri,
                requestHeaders: sent.headers,
                requestBody: sent.bodyReplaced
                    ? sent.body
                    : request.requestBody,
                requestContentType: sent.bodyReplaced
                    ? sent.contentType
                    : request.requestContentType,
              )
            : request;
        return _content(
          context,
          shown,
          _SentToggle(
            showSent: showSent,
            url: '${shown.method} ${shown.uri}',
            onChanged: (v) => view.value = v,
          ),
        );
      },
    );
  }

  Widget _content(
    BuildContext context,
    RequestDetailEntity request,
    Widget? leading,
  ) {
    // GraphQL variables masked on screen and, separately, for copies.
    final copied = RequestRedactor.redactVariables(
      request,
      settings,
      target: DioLensRedactionTarget.clipboard,
    );
    request = RequestRedactor.redactVariables(request, settings);
    final params = request.queryParameters;
    final copiedParams = copied.queryParameters;
    final graphql = graphqlRequestSections(request, copy: copied);
    final body = BodyView(
      body: request.requestBody,
      copyBody: copied.requestBody,
      contentType: request.requestContentType,
      emptyLabel: 'No request body.',
    );
    final sections = <Widget>[
      ?leading,
      if (request.requestHeaders.isEmpty)
        const _EmptySection(title: 'Headers')
      else
        KeyValueBox(
          title: 'Headers',
          entries: [
            for (final e in request.requestHeaders.entries)
              KeyValueEntry(
                e.key,
                e.value,
                redacted: settings.isHeaderRedacted(e.key),
                copyRedacted: settings.isHeaderRedacted(
                  e.key,
                  target: DioLensRedactionTarget.clipboard,
                ),
              ),
          ],
        ),
      ...?graphql,
      if (params.isNotEmpty)
        KeyValueBox(
          title: 'Query params',
          entries: [
            for (final (i, p) in params.indexed)
              KeyValueEntry(
                p.key,
                p.value,
                copyText: i < copiedParams.length
                    ? copiedParams[i].value
                    : null,
                redacted: settings.isQueryParamRedacted(p.key),
                copyRedacted: settings.isQueryParamRedacted(
                  p.key,
                  target: DioLensRedactionTarget.clipboard,
                ),
              ),
          ],
        ),
      if (graphql != null)
        // The GraphQL sections above show what the body says; the body as
        // sent follows, open, and can be folded away.
        CollapsibleSection(
          title: 'Raw body',
          initiallyExpanded: true,
          trailingLabel: request.requestBody == null
              ? 'none'
              : FormatUtils.shortContentType(request.requestContentType),
          child: body,
        )
      else
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const OverviewLabel('Body'),
            const SizedBox(height: 6),
            body,
          ],
        ),
    ];

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: sections.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (_, i) => sections[i],
    );
  }
}

class _SentToggle extends StatelessWidget {
  const _SentToggle({
    required this.showSent,
    required this.url,
    required this.onChanged,
  });

  final bool showSent;
  final String url;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            SizedBox(
              width: 190,
              child: SimulationSegmented<bool>(
                options: const [false, true],
                selected: showSent,
                labelOf: (sent) => sent ? 'Sent' : 'Original',
                onChanged: onChanged,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                showSent ? 'What actually went out' : 'What the app made',
                style: TextStyle(fontSize: 12, color: theme.textFaint),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SelectableText(
          url,
          textDirection: TextDirection.ltr,
          style: theme.monoTextStyle.copyWith(fontSize: 12, color: theme.text),
        ),
      ],
    );
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OverviewLabel(title),
        const SizedBox(height: 6),
        const Text('None', style: TextStyle(fontSize: 12.5)),
      ],
    );
  }
}
