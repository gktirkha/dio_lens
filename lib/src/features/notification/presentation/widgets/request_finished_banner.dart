import 'package:material_ui/material_ui.dart';

import '../../../../core/enums/request_status_class.dart';
import '../../../../core/utils/ltr_content.dart';
import '../../../../core/widgets/method_chip.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../theme/dio_lens_theme.dart';
import '../../../request_detail/domain/entities/request_detail_entity.dart';
import '../../../graphql/domain/entities/graphql_info_entity.dart';
import '../../../graphql/presentation/widgets/graphql_widgets.dart';
import '../../../simulation/presentation/widgets/simulation_widgets.dart';

/// Card announcing that a request finished: method, status, path and host, with
/// View and dismiss actions.
class RequestFinishedBanner extends StatelessWidget {
  /// Creates the banner.
  const RequestFinishedBanner({
    super.key,
    required this.request,
    this.graphqlErrorsAreFailures = true,
    this.onView,
    this.onDismiss,
  });

  /// The finished request.
  final RequestDetailEntity request;

  /// The `graphqlErrorsAreFailures` setting: whether GraphQL errors color the
  /// banner as a failure.
  final bool graphqlErrorsAreFailures;

  /// Opens the request's detail page.
  final VoidCallback? onView;

  /// Hides the banner.
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final graphqlStatus = request.graphqlResult?.status;
    final graphqlBad =
        graphqlStatus == GraphQLStatus.invalid ||
        (graphqlErrorsAreFailures && graphqlStatus == GraphQLStatus.error);
    final graphqlWarn =
        graphqlErrorsAreFailures && graphqlStatus == GraphQLStatus.partial;
    final (fg, bg, icon) = switch (request.statusClass) {
      _ when graphqlBad => (
        theme.danger,
        theme.dangerBackground,
        Icons.warning_amber_rounded,
      ),
      RequestStatusClass.clientError => (
        theme.warning,
        theme.warningBackground,
        Icons.warning_amber_rounded,
      ),
      RequestStatusClass.serverError || RequestStatusClass.error => (
        theme.danger,
        theme.dangerBackground,
        Icons.warning_amber_rounded,
      ),
      _ when graphqlWarn => (
        theme.warning,
        theme.warningBackground,
        Icons.warning_amber_rounded,
      ),
      _ => (theme.success, theme.successBackground, Icons.check_rounded),
    };

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: theme.surface2,
        border: Border.all(color: theme.borderStrong),
        borderRadius: BorderRadius.circular(theme.radiusLarge),
        boxShadow: [theme.shadow],
      ),
      // Intrinsic height so the actions can center against the text.
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 30,
              height: 30,
              margin: const EdgeInsets.only(top: 1),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 16, color: fg),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      MethodChip(method: request.method),
                      StatusBadge(
                        statusClass: request.statusClass,
                        statusCode: request.statusCode,
                      ),
                      if (request.graphql != null)
                        GraphQLTag(
                          status: graphqlStatus,
                          errorCount: request.graphqlResult?.errors.length ?? 0,
                        ),
                      if (request.simulation case final simulation?)
                        SimulationTag(
                          short: true,
                          ruleName: simulation.ruleName,
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  if (request.graphql case final graphql?)
                    GraphQLOperationText(
                      info: graphql,
                      fontSize: 13,
                      textAlign: LtrContent.align(context),
                    )
                  else
                    Text(
                      request.path,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: LtrContent.direction,
                      textAlign: LtrContent.align(context),
                      style: theme.monoTextStyle.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: theme.text,
                      ),
                    ),
                  const SizedBox(height: 1),
                  Text(
                    request.graphql == null
                        ? request.host
                        : '${request.host}${request.path}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection: LtrContent.direction,
                    textAlign: LtrContent.align(context),
                    style: theme.monoTextStyle.copyWith(
                      fontSize: 11,
                      color: theme.textFaint,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Align(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton(
                    onPressed: onView,
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.accent,
                      foregroundColor: theme.onAccent,
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      textStyle: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    child: const Text('View'),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: onDismiss,
                    tooltip: 'Dismiss notification',
                    icon: const Icon(Icons.close_rounded, size: 14),
                    color: theme.textFaint,
                    constraints: const BoxConstraints.tightFor(
                      width: 28,
                      height: 28,
                    ),
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
