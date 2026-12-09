import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/format_utils.dart';
import '../../../../core/utils/ltr_content.dart';
import '../../../../core/widgets/dio_lens_icon_button.dart';
import '../../../../core/widgets/method_chip.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../theme/dio_lens_theme.dart';
import '../../../graphql/presentation/widgets/graphql_widgets.dart';
import '../../domain/entities/request_detail_entity.dart';
import '../../../socket/presentation/widgets/socket_widgets.dart';
import '../../../simulation/presentation/widgets/simulation_widgets.dart';

/// State of the detail page's Simulate action.
enum SimulateActionState {
  /// No rule matches: Simulate makes one.
  inactive,

  /// A rule matches and applies: it opens that rule.
  active,

  /// A rule matches but simulation is paused.
  paused,
}

/// Top of the detail page: back, method and status, path, host, Delete and the
/// theme button, quick stats and the Share, cURL and Replay actions.
class RequestDetailHeader extends StatelessWidget {
  /// Creates the header.
  const RequestDetailHeader({
    super.key,
    required this.request,
    required this.onCopyCurl,
    this.onShare,
    this.onReplay,
    this.onDelete,
    this.onOpenHome,
    this.onSimulate,
    this.simulateState = SimulateActionState.inactive,
    this.onOpenRule,
  });

  /// Makes or opens the simulation rule for this request; null hides
  /// Simulate.
  final VoidCallback? onSimulate;

  /// What Simulate shows.
  final SimulateActionState simulateState;

  /// Opens the rule that simulated this request, from its tag.
  final VoidCallback? onOpenRule;

  /// The request shown.
  final RequestDetailEntity request;

  /// Copies the cURL command.
  final VoidCallback onCopyCurl;

  /// Shares the request.
  final VoidCallback? onShare;

  /// Re-sends the request.
  final VoidCallback? onReplay;

  /// Deletes the request, without asking; null hides Delete.
  final VoidCallback? onDelete;

  /// Shown as a home button when the page was opened on its own.
  final VoidCallback? onOpenHome;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final mono = theme.monoTextStyle;
    final ltrAlign = LtrContent.align(context);
    final query = request.query;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(6, 10, 10, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DioLensIconButton(
                icon: Icons.chevron_left_rounded,
                tooltip: onOpenHome == null ? 'Back to request list' : 'Back',
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 9),
                  // Wraps: method, status, GraphQL and simulation tags don't
                  // fit one line next to the actions on a phone.
                  child: Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      MethodChip(method: request.method),
                      if (request.socket case final socket?)
                        SocketStateTag(end: socket.end)
                      else
                        StatusBadge.fromState(
                          state: request.state,
                          statusCode: request.statusCode,
                        ),
                      if (request.graphql != null)
                        GraphQLTag(
                          status: request.graphqlResult?.status,
                          errorCount: request.graphqlResult?.errors.length ?? 0,
                        ),
                      if (request.simulation case final simulation?)
                        SimulationTag(
                          ruleName: simulation.ruleName,
                          onTap: onOpenRule,
                        ),
                    ],
                  ),
                ),
              ),
              if (onOpenHome case final onOpenHome?)
                DioLensIconButton(
                  icon: Icons.home_outlined,
                  tooltip: 'Open Dio Lens home',
                  onPressed: onOpenHome,
                ),
              if (onDelete case final onDelete?)
                DioLensIconButton(
                  icon: Icons.delete_outline_rounded,
                  tooltip: 'Delete request',
                  onPressed: onDelete,
                  danger: true,
                ),
              const DioLensThemeToggleButton(),
            ],
          ),
          // The operation (or path) and URL start at the same edge as the
          // stats below, not after the back button.
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(10, 4, 0, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (request.graphql case final graphql?)
                  GraphQLOperationText(
                    info: graphql,
                    fontSize: 15,
                    maxLines: 3,
                    textAlign: ltrAlign,
                  )
                else
                  Text(
                    request.path,
                    textDirection: LtrContent.direction,
                    textAlign: ltrAlign,
                    style: mono.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                const SizedBox(height: 3),
                Text(
                  [
                    // A GraphQL operation took the path's line.
                    if (request.graphql == null)
                      request.host
                    else
                      '${request.host}${request.path}',
                    if (query != null && request.graphql == null)
                      '?${_readable(query)}',
                  ].join(),
                  textDirection: LtrContent.direction,
                  textAlign: ltrAlign,
                  style: mono.copyWith(fontSize: 12, color: theme.textMuted),
                  maxLines: 3,
                  overflow: .ellipsis,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(10, 12, 0, 12),
            child: Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                _Stat(
                  icon: Icons.schedule_rounded,
                  text: FormatUtils.duration(request.duration),
                ),
                if (request.responseSize != null)
                  _Stat(
                    icon: Icons.dns_outlined,
                    text: FormatUtils.bytes(request.responseSize),
                  ),
                if (request.protocol != null)
                  _Stat(icon: Icons.public_rounded, text: request.protocol!),
                if (request.socket case final socket?)
                  _Stat(
                    icon: Icons.swap_vert_rounded,
                    text: socketEventsLabel(socket.eventCount),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(10, 0, 0, 12),
            child: Row(
              children: [
                // Shown only when the app handles sharing.
                if (onShare case final onShare?) ...[
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.ios_share_rounded,
                      label: 'Share',
                      onPressed: onShare,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                // A recorded subscription cannot be sent again from here.
                if (request.socket == null) ...[
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.content_copy_rounded,
                      label: 'cURL',
                      onPressed: onCopyCurl,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.replay_rounded,
                      label: 'Replay',
                      onPressed: onReplay,
                    ),
                  ),
                ],
                if (onSimulate case final onSimulate?
                    when request.socket == null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionButton(
                      icon: switch (simulateState) {
                        SimulateActionState.active => Icons.circle,
                        _ => Icons.science_outlined,
                      },
                      label: switch (simulateState) {
                        SimulateActionState.inactive => 'Simulate',
                        SimulateActionState.active => 'Simulating',
                        SimulateActionState.paused => 'Paused',
                      },
                      highlighted: simulateState == SimulateActionState.active,
                      onPressed: onSimulate,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: theme.textMuted),
        const SizedBox(width: 3),
        Text(
          text,
          textDirection: LtrContent.direction,
          style: TextStyle(
            fontSize: 12,
            color: theme.textMuted,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  /// Tints the button with the simulation color.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: highlighted ? 8 : 15),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(36),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        foregroundColor: highlighted ? theme.simulation : theme.text,
        backgroundColor: highlighted
            ? theme.simulationBackground
            : theme.surface2,
        side: BorderSide(
          color: highlighted
              ? theme.simulation.withValues(alpha: 0.6)
              : theme.border,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: Theme.of(context).textTheme.labelLarge
            ?.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// [query] decoded for display; as is when it can't be decoded.
String _readable(String query) {
  try {
    return Uri.decodeFull(query);
  } on ArgumentError {
    return query;
  }
}
