import 'package:material_ui/material_ui.dart';

import '../../../../core/enums/request_state.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/utils/ltr_content.dart';
import '../../../../core/widgets/method_chip.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../theme/dio_lens_theme.dart';
import '../../../simulation/presentation/widgets/simulation_widgets.dart';
import '../../../settings/domain/entities/dio_lens_settings.dart';
import '../../../settings/domain/utils/request_redactor.dart';
import '../../../graphql/presentation/widgets/graphql_widgets.dart';
import '../../../socket/presentation/widgets/socket_widgets.dart';
import '../../domain/entities/request_list_item_entity.dart';

/// One row of the request list: method, status, path, host and timing, with
/// Delete, Share, cURL and Replay buttons (hidden without a callback).
class RequestListTile extends StatelessWidget {
  /// Creates the row.
  const RequestListTile({
    super.key,
    required this.item,
    this.settings = const DioLensSettings(),
    this.onTap,
    this.onShare,
    this.onCopyCurl,
    this.onReplay,
    this.onDelete,
  });

  /// The request shown.
  final RequestListItemEntity item;

  /// Decides which query values are masked (the UI redaction target).
  final DioLensSettings settings;

  /// Opens the request's detail page.
  final VoidCallback? onTap;

  /// Shares the request; null hides Share.
  final VoidCallback? onShare;

  /// Copies the request's cURL command; null hides the cURL button.
  final VoidCallback? onCopyCurl;

  /// Re-sends the request; null hides Replay (e.g. when it can't be replayed).
  final VoidCallback? onReplay;

  /// Deletes the request, without asking; null hides Delete.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final mono = theme.monoTextStyle;
    final query = _maskedQuery(item.query, settings);
    final ltrAlign = LtrContent.align(context);

    final simulation = item.simulation;
    return Material(
      color: theme.background,
      child: InkWell(
        onTap: onTap,
        hoverColor: theme.surface2,
        highlightColor: theme.surface2,
        splashColor: theme.surface3,
        child: Container(
          decoration: simulation == null
              ? null
              : BoxDecoration(
                  border: BorderDirectional(
                    start: BorderSide(color: theme.simulation, width: 3),
                  ),
                ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Wraps: method, status, GraphQL and simulation tags
                    // can be wider than a phone.
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          MethodChip(method: item.method),
                          if (item.isSocket)
                            SocketStateTag(end: item.socketEnd)
                          else
                            StatusBadge(
                              statusClass: item.statusClass,
                              statusCode: item.statusCode,
                            ),
                          if (item.graphql != null)
                            GraphQLTag(
                              status: item.graphqlStatus,
                              errorCount: item.graphqlErrorCount,
                            ),
                          if (simulation != null)
                            SimulationTag(
                              short: true,
                              ruleName: simulation.ruleName,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        FormatUtils.relativeTime(item.startedAt),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: theme.textFaint,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (item.graphql case final graphql?)
                  // The operation says more than `/graphql`; the path moves
                  // to the host line.
                  GraphQLOperationText(
                    info: graphql,
                    maxLines: 2,
                    textAlign: ltrAlign,
                  )
                else
                  Text.rich(
                    TextSpan(
                      text: item.path,
                      children: [
                        if (query != null)
                          TextSpan(
                            text: '?$query',
                            style: TextStyle(
                              color: theme.textFaint,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                      ],
                    ),
                    textDirection: LtrContent.direction,
                    textAlign: ltrAlign,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: mono.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  _hostLine(item),
                  textDirection: LtrContent.direction,
                  textAlign: ltrAlign,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: mono.copyWith(fontSize: 12, color: theme.textMuted),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: simulation == null
                          ? _Meta(item: item)
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _Meta(item: item),
                                const SizedBox(height: 2),
                                Text(
                                  [
                                    simulation.ruleName,
                                    if (simulation.effect.isNotEmpty &&
                                        simulation.effect !=
                                            simulation.ruleName)
                                      simulation.effect,
                                  ].join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: theme.simulation,
                                  ),
                                ),
                              ],
                            ),
                    ),
                    if (onDelete case final onDelete?)
                      _RowAction(
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'Delete request',
                        onTap: onDelete,
                        danger: true,
                      ),
                    if (onShare case final onShare?) ...[
                      if (onDelete != null) const SizedBox(width: 6),
                      _RowAction(
                        icon: Icons.ios_share_rounded,
                        tooltip: 'Share request',
                        onTap: onShare,
                      ),
                    ],
                    if (onCopyCurl case final onCopyCurl?
                        when !item.isSocket) ...[
                      const SizedBox(width: 6),
                      _RowAction(
                        icon: Icons.content_copy_rounded,
                        tooltip: 'Copy cURL',
                        onTap: onCopyCurl,
                      ),
                    ],
                    if (onReplay case final onReplay? when !item.isSocket) ...[
                      const SizedBox(width: 6),
                      _RowAction(
                        icon: Icons.replay_rounded,
                        tooltip: 'Replay request',
                        onTap: onReplay,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small bordered icon button at the end of a row's bottom line.
class _RowAction extends StatelessWidget {
  const _RowAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  /// Tints the icon with the danger color, e.g. for Delete.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: theme.surface2,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: theme.border),
          borderRadius: BorderRadius.circular(8),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: 30,
            child: Icon(
              icon,
              size: 15,
              color: danger ? theme.danger : theme.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.item});

  final RequestListItemEntity item;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final base = TextStyle(
      fontSize: 11.5,
      color: theme.textFaint,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final parts = <InlineSpan>[];
    void add(String text, [TextStyle? style]) {
      if (parts.isNotEmpty) parts.add(const TextSpan(text: '  ·  '));
      // Non-breaking inside a stat, so lines only break between stats.
      parts.add(TextSpan(text: text.replaceAll(' ', '\u00A0'), style: style));
    }

    final requestType = item.requestContentType;
    final responseType = item.responseContentType;
    String type(String? mime) => FormatUtils.shortContentType(mime);

    if (item.socketEventCount case final events?) {
      final end = item.socketEnd;
      if (end == null) {
        add(
          'Live',
          TextStyle(color: theme.success, fontWeight: FontWeight.w600),
        );
      } else {
        if (!end.isClean) {
          add(
            end.label,
            TextStyle(color: theme.danger, fontWeight: FontWeight.w600),
          );
        }
        add(FormatUtils.duration(item.duration));
      }
      add(socketEventsLabel(events));
      add(FormatUtils.bytes(item.responseSize));
      return Text.rich(
        TextSpan(children: parts),
        style: base,
        textDirection: LtrContent.direction,
        textAlign: LtrContent.align(context),
      );
    }

    switch (item.state) {
      case RequestState.pending:
        add('Waiting…');
        if (requestType != null) add('${type(requestType)} → …');
      case RequestState.failed:
        add(
          item.errorLabel ?? 'error',
          TextStyle(color: theme.danger, fontWeight: FontWeight.w600),
        );
        add(FormatUtils.duration(item.duration));
      case RequestState.completed:
        add(FormatUtils.duration(item.duration));
        add(FormatUtils.bytes(item.responseSize));
        if (requestType != null || responseType != null) {
          add('${type(requestType)} → ${type(responseType)}');
        }
    }

    return Text.rich(
      TextSpan(children: parts),
      style: base,
      textDirection: LtrContent.direction,
      textAlign: LtrContent.align(context),
    );
  }
}

/// [query] with the values of redacted parameters shown as `[REDACTED]`.
String? _maskedQuery(String? query, DioLensSettings settings) {
  if (query == null) return null;
  return query
      .split('&')
      .map((pair) {
        final i = pair.indexOf('=');
        final rawKey = i < 0 ? pair : pair.substring(0, i);
        String key;
        try {
          key = Uri.decodeQueryComponent(rawKey);
        } on FormatException {
          key = rawKey;
        }
        return settings.isQueryParamRedacted(key)
            ? '$rawKey=${RequestRedactor.mask}'
            : pair;
      })
      .join('&');
}

/// The host, plus path, upload and retry for a GraphQL request whose operation
/// took the path's line. The query is left out: for GET it is the document.
String _hostLine(RequestListItemEntity item) {
  final graphql = item.graphql;
  if (graphql == null) return item.host;
  return [
    '${item.host}${item.path}',
    if (graphql.hasUploads) 'upload',
    if (graphql.retries > 0) 'retry #${graphql.retries}',
  ].join(' · ');
}
